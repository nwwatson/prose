require "test_helper"

# Writers change only their own posts, and site-wide settings, categories,
# memberships and revenue are for admins. The same rule covers the REST API and MCP.
class WriterPermissionsTest < ActionDispatch::IntegrationTest
  setup do
    @own = posts(:draft_post)
    @other = posts(:published_post)
    @own_version = @own.create_version!(user: users(:writer))
    @other_version = @other.create_version!(user: users(:admin))
  end

  # --- Admin: posts ---

  test "editable_by is every post for an admin and a writer's own for a writer" do
    assert_equal Post.count, Post.editable_by(users(:admin)).count
    assert_equal users(:writer).posts.order(:id), Post.editable_by(users(:writer)).order(:id)
  end

  test "a writer's post index lists only their own posts, filtered or searched" do
    sign_in_as(:writer)

    get admin_posts_path
    assert_includes response.body, @own.title
    assert_not_includes response.body, @other.title

    get admin_posts_path(status: "published")
    assert_includes response.body, posts(:related_rails_post).title
    assert_not_includes response.body, @other.title

    get admin_posts_path(search: "published")
    assert_not_includes response.body, @other.title
  end

  test "an admin's post index lists every author's posts" do
    sign_in_as(:admin)
    get admin_posts_path

    assert_includes response.body, @own.title
    assert_includes response.body, @other.title
  end

  test "pages under a post open for its writer and are not found for another" do
    sign_in_as(:writer)

    post_pages(@own, @own_version).each do |path|
      get path
      assert_response :success, path
    end

    post_pages(@other, @other_version).each do |path|
      get path
      assert_response :not_found, path
    end
  end

  test "a writer changes their own post but not another author's" do
    sign_in_as(:writer)

    patch admin_post_path(@own), params: { post: { title: "Mine" } }, as: :json
    assert_response :success
    assert_equal "Mine", @own.reload.title

    assert_no_changes -> { @other.reload.attributes } do
      assert_no_difference [ "Post.count", "PostVersion.count" ] do
        patch admin_post_path(@other), params: { post: { title: "Changed" } }
        assert_response :not_found
        patch admin_post_path(@other), params: { post: { title: "Changed" } }, as: :json
        assert_response :not_found
        delete admin_post_path(@other)
        assert_response :not_found
        post admin_post_post_versions_path(@other)
        assert_response :not_found
        post restore_admin_post_post_version_path(@other, @other_version)
        assert_response :not_found
      end
    end

    assert_difference "Post.count", -1 do
      delete admin_post_path(@own)
    end
  end

  test "AI pages are not found on another author's post" do
    SiteSetting.current.update!(claude_api_key: "test-key", gemini_api_key: "test-key")
    sign_in_as(:writer)

    get admin_post_ai_conversation_path(@own)
    assert_response :success

    assert_no_difference [ "Chat.count", "Message.count" ] do
      assert_no_enqueued_jobs do
        get admin_post_ai_conversation_path(@other)
        assert_response :not_found
        post admin_post_ai_conversation_path(@other)
        assert_response :not_found
        post admin_post_ai_messages_path(@other), params: { content: "Hello" }
        assert_response :not_found
        post admin_post_ai_featured_image_path(@other), params: { prompt: "A hill" }
        assert_response :not_found
        post suggest_prompt_admin_post_ai_featured_image_path(@other)
        assert_response :not_found
      end
    end
  end

  test "an admin edits a writer's post, which keeps its author" do
    sign_in_as(:admin)
    patch admin_post_path(@own), params: { post: { title: "Edited" } }, as: :json

    assert_response :success
    assert_equal "Edited", @own.reload.title
    assert_equal users(:writer), @own.user
  end

  test "a writer cannot choose a post's author" do
    sign_in_as(:writer)
    post admin_posts_path, params: { post: { title: "Authored", user_id: users(:admin).id } }

    assert_equal users(:writer), Post.find_by!(title: "Authored").user
  end

  test "dashboard and growth post lists link a writer only to their own posts" do
    @own.update!(status: :published, published_at: 1.hour.ago)
    [ @own, @other ].each do |record|
      record.post_views.create!(ip_hash: "visitor", source: "direct", created_at: 1.hour.ago)
      subscribers(:confirmed).dup.tap { |s| s.update!(email: "#{record.id}@example.com", identity: nil, source_post: record) }
    end

    sign_in_as(:writer)
    { admin_root_path => 3, admin_growth_path => 1 }.each do |path, links|
      get path
      assert_response :success
      assert_select "main a[href^='/admin/posts/#{@own.slug}/']", links, path
      assert_select "main a[href^='/admin/posts/#{@other.slug}/']", 0, path
    end

    delete admin_session_path
    sign_in_as(:admin)
    get admin_growth_path
    assert_select "main a[href^='/admin/posts/#{@other.slug}/']"
  end

  # --- Admin: admin-only pages ---

  test "admin-only pages send a writer back to the dashboard" do
    configure_stripe!
    sign_in_as(:writer)

    admin_only_pages.each do |path|
      get path
      assert_redirected_to admin_root_path, path
      assert_equal I18n.t("flash.authorization.not_authorized"), flash[:alert]
    end
  end

  test "admin-only pages open for an admin" do
    configure_stripe!
    sign_in_as(:admin)

    admin_only_pages.each do |path|
      get path
      assert_response :success, path
    end
  end

  test "a writer's changes to admin-only records are refused" do
    configure_stripe!
    sign_in_as(:writer)
    category = categories(:technology)
    tier = membership_tiers(:monthly)
    membership = Membership.grant_complimentary!(subscriber: subscribers(:confirmed), membership_tier: tier)
    counts = [ "Category.count", "MembershipTier.count", "Membership.count" ]

    records = -> { [ SiteSetting.first, category, tier, membership ].map { |record| record.reload.attributes } }
    assert_no_changes records do
      assert_no_difference counts do
        [
          -> { patch admin_settings_path, params: { site_setting: { site_name: "Changed", stripe_secret_key: "x" } } },
          -> { patch admin_newsletter_settings_path, params: { site_setting: { email_footer_text: "Changed" } } },
          -> { post admin_categories_path, params: { category: { name: "New" } } },
          -> { patch admin_category_path(category), params: { category: { name: "Changed" } } },
          -> { delete admin_category_path(category) },
          -> { post admin_membership_tiers_path, params: { membership_tier: { name: "New", price_cents: 100, currency: "usd", interval: "month" } } },
          -> { patch admin_membership_tier_path(tier), params: { membership_tier: { name: "Changed" } } },
          -> { delete admin_membership_tier_path(tier) },
          -> { delete admin_membership_path(membership) },
          -> { post admin_subscriber_comp_membership_path(subscribers(:with_token)), params: { tier_id: tier.id } }
        ].each do |change|
          change.call
          assert_redirected_to admin_root_path
        end
      end
    end
  end

  test "links to admin-only pages show for admins only" do
    configure_stripe!
    paths = [ edit_admin_settings_path, edit_admin_newsletter_settings_path, admin_membership_tiers_path,
              admin_memberships_path, admin_revenue_path ]

    sign_in_as(:writer)
    get admin_subscriber_path(subscribers(:confirmed))
    assert_response :success
    paths.each { |path| assert_select "a[href='#{path}']", 0 }
    assert_select "form[action='#{admin_subscriber_comp_membership_path(subscribers(:confirmed))}']", 0

    delete admin_session_path
    sign_in_as(:admin)
    get admin_subscriber_path(subscribers(:confirmed))
    paths.each { |path| assert_select "a[href='#{path}']" }
    assert_select "form[action='#{admin_subscriber_comp_membership_path(subscribers(:confirmed))}']"
  end

  test "a writer is told AI is not configured on the dashboard, not the settings page" do
    SiteSetting.current.update!(claude_api_key: nil)
    sign_in_as(:writer)
    get admin_post_ai_conversation_path(@own)

    assert_redirected_to admin_root_path
    assert_equal I18n.t("flash.ai.configurable.add_api_keys"), flash[:alert]
  end

  # --- REST API ---

  test "a writer's API token lists and counts only their own posts" do
    own_count = users(:writer).posts.count

    get "/api/v1/posts", headers: writer_headers
    assert_equal users(:writer).posts.pluck(:slug).sort, response.parsed_body["posts"].pluck("slug").sort
    assert_equal own_count.to_s, response.headers["X-Total-Count"]

    get "/api/v1/site", headers: writer_headers
    assert_equal own_count, response.parsed_body.dig("post_counts", "total")

    get "/api/v1/categories", headers: writer_headers
    counts = response.parsed_body["categories"].to_h { |c| [ c["slug"], c["post_count"] ] }
    assert_equal users(:writer).posts.where(category: categories(:technology)).count, counts["technology"]

    PostTag.create!(post: @own, tag: Tag.create!(name: "Mine"))
    PostTag.create!(post: @other, tag: Tag.create!(name: "Theirs"))
    get "/api/v1/tags", headers: writer_headers
    counts = response.parsed_body["tags"].to_h { |t| [ t["name"], t["post_count"] ] }
    assert_equal [ 1, 0 ], counts.values_at("Mine", "Theirs")
  end

  test "a writer's API token changes only their own posts" do
    patch "/api/v1/posts/#{@own.slug}", params: { title: "Mine" }, headers: writer_headers
    assert_response :success

    assert_no_changes -> { @other.reload.attributes } do
      [ @other.slug, @other.id ].each do |identifier|
        path = "/api/v1/posts/#{identifier}"
        [
          -> { get path, headers: writer_headers },
          -> { patch path, params: { title: "Changed" }, headers: writer_headers },
          -> { delete path, headers: writer_headers },
          -> { post "#{path}/publish", headers: writer_headers },
          -> { post "#{path}/schedule", params: { published_at: 1.day.from_now.iso8601 }, headers: writer_headers },
          -> { post "#{path}/unpublish", headers: writer_headers }
        ].each do |request|
          request.call
          assert_response :not_found
        end
      end
    end
  end

  # --- MCP ---

  test "a writer's MCP token lists and counts only their own posts" do
    own_count = users(:writer).posts.count

    assert_equal own_count, writer_tool("list_posts")["total"]
    assert_equal own_count, writer_tool("get_site_info").dig("post_counts", "total")
    technology = writer_tool("list_categories")["categories"].find { |c| c["slug"] == "technology" }
    assert_equal users(:writer).posts.where(category: categories(:technology)).count, technology["post_count"]
    PostTag.create!(post: @other, tag: Tag.create!(name: "Theirs"))
    assert_equal 0, writer_tool("list_tags")["tags"].find { |t| t["name"] == "Theirs" }["post_count"]
  end

  test "a writer's MCP token changes only their own posts" do
    assert_equal "Mine", writer_tool("update_post", identifier: @own.slug, title: "Mine")["title"]

    assert_no_changes -> { [ @other.reload.attributes, @other.featured_image.attached? ] } do
      {
        "get_post" => {}, "update_post" => { title: "Changed" }, "delete_post" => {}, "publish_post" => {},
        "schedule_post" => { published_at: 1.day.from_now.iso8601 }, "unpublish_post" => {},
        "set_featured_image" => { filename: "a.png", data: Base64.strict_encode64("image") }
      }.each do |tool, arguments|
        result = writer_tool(tool, identifier: @other.slug, **arguments)
        assert_equal "Post not found: #{@other.slug}", result["error"], tool
      end
    end
  end

  private

  def post_pages(record, version)
    [ edit_admin_post_path(record), preview_admin_post_path(record), admin_post_dashboard_path(record),
      admin_post_post_versions_path(record), admin_post_post_version_path(record, version) ]
  end

  def admin_only_pages
    [ edit_admin_settings_path, edit_admin_newsletter_settings_path,
      admin_categories_path, new_admin_category_path, edit_admin_category_path(categories(:technology)),
      admin_membership_tiers_path, new_admin_membership_tier_path, edit_admin_membership_tier_path(membership_tiers(:monthly)),
      admin_memberships_path, admin_revenue_path,
      admin_navigation_items_path, admin_webhooks_path, admin_exports_path ]
  end

  def writer_headers
    api_auth_header(WRITER_API_TOKEN)
  end

  def writer_tool(name, **arguments)
    parse_tool_result(mcp_call("tools/call", { name: name, arguments: arguments }, token: WRITER_API_TOKEN))
  end
end
