require "test_helper"

class ApiToken::OauthGrantTest < ActiveSupport::TestCase
  setup do
    @client = oauth_clients(:claude)
    @user = users(:writer)
  end

  test "issue_oauth_grant! creates one token row named after the client" do
    token, credentials = ApiToken.issue_oauth_grant!(user: @user, client: @client, resource: "https://blog.example/mcp")

    assert token.oauth?
    assert_equal "Claude", token.name
    assert_equal "https://blog.example/mcp", token.resource
    assert_equal 3600, credentials.expires_in
    assert credentials.access_token.start_with?("prose_")
    assert credentials.refresh_token.start_with?("prose_rt_")
    assert_equal token, ApiToken.find_by_raw_token(credentials.access_token)
    assert_equal token, ApiToken.find_by_refresh_token(credentials.refresh_token)
  end

  test "an expired access token no longer authenticates" do
    token, credentials = ApiToken.issue_oauth_grant!(user: @user, client: @client, resource: nil)
    token.update_columns(expires_at: 1.second.ago)

    assert_nil ApiToken.find_by_raw_token(credentials.access_token)
  end

  test "personal tokens never expire" do
    assert_equal api_tokens(:admin_token), ApiToken.find_by_raw_token(ApiHelper::ADMIN_API_TOKEN)
    assert_not api_tokens(:admin_token).expired?
  end

  test "rotate_oauth_tokens! replaces both tokens in place" do
    token, credentials = ApiToken.issue_oauth_grant!(user: @user, client: @client, resource: nil)

    rotated = token.rotate_oauth_tokens!(credentials.refresh_token)

    assert_not_nil rotated
    assert_nil ApiToken.find_by_raw_token(credentials.access_token)
    assert_nil ApiToken.find_by_refresh_token(credentials.refresh_token)
    assert_equal token, ApiToken.find_by_raw_token(rotated.access_token)
    assert_equal token, ApiToken.find_by_refresh_token(rotated.refresh_token)
    assert_equal 1, ApiToken.oauth.count
  end

  test "rotate_oauth_tokens! refuses a refresh token that was already rotated" do
    token, credentials = ApiToken.issue_oauth_grant!(user: @user, client: @client, resource: nil)
    token.rotate_oauth_tokens!(credentials.refresh_token)

    assert_nil token.rotate_oauth_tokens!(credentials.refresh_token)
  end

  test "revoking the grant ends the refresh token too" do
    token, credentials = ApiToken.issue_oauth_grant!(user: @user, client: @client, resource: nil)
    token.revoke!

    assert_nil ApiToken.find_by_refresh_token(credentials.refresh_token)
    assert_nil token.rotate_oauth_tokens!(credentials.refresh_token)
  end

  test "expired? is true once the refresh token has run out" do
    token, credentials = ApiToken.issue_oauth_grant!(user: @user, client: @client, resource: nil)
    token.update_columns(refresh_token_expires_at: 1.second.ago)

    assert token.expired?
    assert_nil ApiToken.find_by_refresh_token(credentials.refresh_token)
  end

  test "dead_oauth_grants covers expired and long-revoked grants only" do
    live, = ApiToken.issue_oauth_grant!(user: @user, client: @client, resource: nil)
    expired, = ApiToken.issue_oauth_grant!(user: @user, client: @client, resource: nil)
    expired.update_columns(refresh_token_expires_at: 1.day.ago)
    revoked, = ApiToken.issue_oauth_grant!(user: @user, client: @client, resource: nil)
    revoked.update_columns(revoked_at: 8.days.ago)

    dead = ApiToken.dead_oauth_grants(revoked_before: 7.days.ago)
    assert_equal [ expired, revoked ].sort_by(&:id), dead.order(:id).to_a
    assert_not_includes dead, live
    assert_not_includes dead, api_tokens(:revoked_token)
  end
end
