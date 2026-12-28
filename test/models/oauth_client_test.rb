require "test_helper"

class OauthClientTest < ActiveSupport::TestCase
  test "register! creates a dynamic client with a random client_id" do
    client = OauthClient.register!(name: "Claude", redirect_uris: [ "https://claude.ai/api/mcp/auth_callback" ])

    assert client.dynamic?
    assert_operator client.client_id.length, :>=, 32
  end

  test "requires at least one redirect URI" do
    client = OauthClient.new(client_id: "x", name: "x", redirect_uris: [])

    assert_not client.valid?
    assert client.errors.added?(:redirect_uris, :invalid)
  end

  test "accepts https and loopback http redirect URIs only" do
    assert OauthClient.valid_redirect_uri?("https://claude.ai/api/mcp/auth_callback")
    assert OauthClient.valid_redirect_uri?("http://localhost:33418/callback")
    assert OauthClient.valid_redirect_uri?("http://127.0.0.1/callback")
    assert OauthClient.valid_redirect_uri?("http://[::1]:8080/callback")

    assert_not OauthClient.valid_redirect_uri?("http://example.com/callback")
    assert_not OauthClient.valid_redirect_uri?("https://example.com/callback#frag")
    assert_not OauthClient.valid_redirect_uri?("https://user:pass@example.com/callback")
    assert_not OauthClient.valid_redirect_uri?("javascript:alert(1)")
    assert_not OauthClient.valid_redirect_uri?("/relative")
    assert_not OauthClient.valid_redirect_uri?("https://example.com/#{"a" * 2100}")
    assert_not OauthClient.valid_redirect_uri?([ "https://example.com" ])
  end

  test "an https redirect URI must match exactly" do
    client = oauth_clients(:claude)

    assert client.redirect_uri_allowed?("https://claude.ai/api/mcp/auth_callback")
    assert_not client.redirect_uri_allowed?("https://claude.ai/api/mcp/auth_callback/")
    assert_not client.redirect_uri_allowed?("https://claude.ai:8443/api/mcp/auth_callback")
    assert_not client.redirect_uri_allowed?("https://evil.example/api/mcp/auth_callback")
  end

  test "a loopback redirect URI matches on any port but not another host or path" do
    client = oauth_clients(:local_cli)

    assert client.redirect_uri_allowed?("http://127.0.0.1:51234/callback")
    assert client.redirect_uri_allowed?("http://127.0.0.1/callback")
    assert_not client.redirect_uri_allowed?("http://localhost:51234/callback")
    assert_not client.redirect_uri_allowed?("http://127.0.0.1:51234/other")
    assert_not client.redirect_uri_allowed?("https://127.0.0.1:51234/callback")
  end

  test "loopback_only?" do
    assert oauth_clients(:local_cli).loopback_only?
    assert_not oauth_clients(:claude).loopback_only?
  end

  test "stale finds old clients without grants" do
    old = OauthClient.register!(name: "Old", redirect_uris: [ "https://a.example/cb" ])
    old.update_columns(created_at: 31.days.ago)
    used = OauthClient.register!(name: "Used", redirect_uris: [ "https://b.example/cb" ])
    used.update_columns(created_at: 40.days.ago, last_used_at: 1.day.ago)
    granted = OauthClient.register!(name: "Granted", redirect_uris: [ "https://c.example/cb" ])
    granted.update_columns(created_at: 40.days.ago)
    ApiToken.issue_oauth_grant!(user: users(:admin), client: granted, resource: nil)

    assert_includes OauthClient.stale, old
    assert_not_includes OauthClient.stale, used
    assert_not_includes OauthClient.stale, granted
  end
end
