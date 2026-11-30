require "test_helper"

class OauthCleanupJobTest < ActiveJob::TestCase
  test "removes dead codes, grants and clients and keeps live ones" do
    client = oauth_clients(:claude)
    live_grant, = ApiToken.issue_oauth_grant!(user: users(:admin), client: client, resource: nil)
    dead_grant, = ApiToken.issue_oauth_grant!(user: users(:admin), client: client, resource: nil)
    dead_grant.update_columns(refresh_token_expires_at: 1.day.ago)

    old_code, = OauthAuthorizationCode.issue!(client: client, user: users(:admin), redirect_uri: client.redirect_uris.first,
      code_challenge: Oauth::Pkce.challenge_for("v" * 43), resource: nil)
    old_code.update_columns(expires_at: 2.days.ago, api_token_id: dead_grant.id)
    fresh_code, = OauthAuthorizationCode.issue!(client: client, user: users(:admin), redirect_uri: client.redirect_uris.first,
      code_challenge: Oauth::Pkce.challenge_for("v" * 43), resource: nil)

    abandoned = oauth_clients(:local_cli)
    abandoned.update_columns(created_at: 31.days.ago)

    OauthCleanupJob.perform_now

    assert ApiToken.exists?(live_grant.id)
    assert_not ApiToken.exists?(dead_grant.id)
    assert_not OauthAuthorizationCode.exists?(old_code.id)
    assert OauthAuthorizationCode.exists?(fresh_code.id)
    assert OauthClient.exists?(client.id)
    assert_not OauthClient.exists?(abandoned.id)
    assert ApiToken.exists?(api_tokens(:revoked_token).id), "personal tokens are left alone"
  end
end
