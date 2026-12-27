require "test_helper"

class XPostTest < ActiveSupport::TestCase
  test "normalizes twitter.com to x.com and strips query params" do
    assert_equal "https://x.com/jane/status/123", XPost.normalize_url("https://twitter.com/jane/status/123?s=20")
  end

  test "find_or_create_from_url creates a post and applies oembed data" do
    data = { "html" => "<blockquote>hi</blockquote>", "author_name" => "Jane", "author_url" => "https://x.com/jane" }

    x_post = stub_oembed_fetch(data) do
      XPost.find_or_create_from_url("https://twitter.com/jane/status/123?s=20")
    end

    assert x_post.persisted?
    assert_equal "https://x.com/jane/status/123", x_post.url
    assert_equal data["html"], x_post.embed_html
    assert_equal "Jane", x_post.author_name
    assert_equal "jane", x_post.author_username
  end

  test "find_or_create_from_url returns the existing record for a duplicate url" do
    existing = XPost.create!(url: "https://x.com/jane/status/123")

    found = XPost.find_or_create_from_url("https://twitter.com/jane/status/123")

    assert_equal existing, found
    assert_equal 1, XPost.count
  end

  test "find_or_create_from_url only accepts x.com post urls" do
    rejected = [ "", "   ", "hello", "x.com/jane/status/1", "ftp://x.com/jane/status/1", "https://x.com/jane",
                 "https://example.com/x.com/jane/status/1", "https://x.com.example.com/jane/status/1",
                 "https://example.com/\nhttps://x.com/jane/status/1" ]

    with_singleton_stub(OembedFetcher, :fetch, ->(*) { flunk "should not fetch" }) do
      rejected.each { |url| assert_nil XPost.find_or_create_from_url(url), url.inspect }
    end

    assert_equal 0, XPost.count
  end

  test "accepts the url shapes the editor recognizes" do
    [ "https://x.com/jane/status/1", "http://twitter.com/jane_d/status/1?s=20", "https://x.com/jane/status/1/photo/1",
      " https://x.com/jane/status/1 " ].each do |url|
      assert XPost.valid_oembed_url?(XPost.normalize_url(url)), url.inspect
    end
  end

  test "validates the url format" do
    x_post = XPost.new(url: "https://example.com/jane/status/1")

    assert_not x_post.valid?
    assert x_post.errors.of_kind?(:url, :invalid)
  end

  test "oembed_endpoint builds the publish.twitter.com oembed url" do
    x_post = XPost.new(url: "https://x.com/jane/status/123")

    assert_equal "https://publish.twitter.com/oembed?url=https%3A%2F%2Fx.com%2Fjane%2Fstatus%2F123&omit_script=true", x_post.oembed_endpoint
  end

  test "the embed links only to an x.com post" do
    x_post = XPost.create!(url: "https://x.com/jane/status/1")
    assert_includes render_embed(x_post), %(href="https://x.com/jane/status/1")

    x_post.update_column(:url, "https://example.com/1")
    assert_not_includes render_embed(x_post), "example.com"
  end

  test "attachable partial paths" do
    x_post = XPost.new

    assert_equal "x_posts/x_post", x_post.to_attachable_partial_path
    assert_equal "x_posts/x_post", x_post.to_trix_content_attachment_partial_path
  end

  private

  def render_embed(x_post)
    ApplicationController.render(partial: "x_posts/x_post", locals: { x_post: x_post })
  end
end
