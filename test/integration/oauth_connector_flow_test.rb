require "test_helper"

# The whole path a claude.ai connector takes: discover, register, authorize,
# exchange, call MCP and the REST API, refresh, and lose access on revocation.
class OauthConnectorFlowTest < ActionDispatch::IntegrationTest
  test "a connector registers, is authorized, calls MCP and REST, refreshes and is revoked" do
    # 1. The first MCP call is a 401 that points at the protected resource metadata.
    post "/mcp", params: mcp_request("initialize"), headers: MCP_HEADERS
    assert_response :unauthorized
    metadata_url = response.headers["WWW-Authenticate"][/resource_metadata="([^"]+)"/, 1]
    assert_equal "http://www.example.com/.well-known/oauth-protected-resource/mcp", metadata_url

    get URI.parse(metadata_url).path
    issuer = response.parsed_body["authorization_servers"].first
    get "/.well-known/oauth-authorization-server"
    assert_equal issuer, response.parsed_body["issuer"]

    # 2. Dynamic registration.
    post "/oauth/register", params: { client_name: "Claude", redirect_uris: [ OauthHelper::CLAUDE_REDIRECT_URI ] }.to_json,
      headers: { "Content-Type" => "application/json" }
    client = OauthClient.find_by!(client_id: response.parsed_body["client_id"])

    # 3. Authorization (sign in, consent) and code exchange.
    tokens = obtain_oauth_tokens(client, user: users(:writer))
    access_token = tokens.fetch("access_token")

    # 4. The access token works on MCP and the REST API, as the approving user.
    result = mcp_call("tools/call", { name: "get_site_info", arguments: {} }, token: access_token)
    assert_nil result["error"]
    get "/api/v1/posts", headers: api_auth_header(access_token)
    assert_response :success
    assert_equal users(:writer), ApiToken.find_by_raw_token(access_token).user

    # 5. Refresh rotates the pair; the old access token stops working.
    post oauth_token_path, params: { grant_type: "refresh_token", refresh_token: tokens["refresh_token"], client_id: client.client_id }
    refreshed = response.parsed_body
    post "/mcp", params: mcp_request("initialize"), headers: mcp_headers(access_token)
    assert_response :unauthorized
    mcp_call("initialize", nil, token: refreshed["access_token"])

    # 6. Revoking the grant from the admin list ends both tokens.
    grant = ApiToken.find_by_raw_token(refreshed["access_token"])
    delete admin_api_token_path(grant)
    post "/mcp", params: mcp_request("initialize"), headers: mcp_headers(refreshed["access_token"])
    assert_response :unauthorized
    assert_includes response.headers["WWW-Authenticate"], %(error="invalid_token")
    post oauth_token_path, params: { grant_type: "refresh_token", refresh_token: refreshed["refresh_token"] }
    assert_equal "invalid_grant", response.parsed_body["error"]
  end

  test "an expired access token is rejected" do
    tokens = obtain_oauth_tokens(oauth_clients(:claude))

    travel 61.minutes do
      post "/mcp", params: mcp_request("initialize"), headers: mcp_headers(tokens["access_token"])
      assert_response :unauthorized
    end
  end

  test "the REST API's 401 points at the site root's resource metadata" do
    get "/api/v1/posts"

    assert_response :unauthorized
    assert_equal %(Bearer resource_metadata="http://www.example.com/.well-known/oauth-protected-resource"),
      response.headers["WWW-Authenticate"]
  end

  test "personal API tokens keep working" do
    mcp_call("initialize")
    get "/api/v1/posts", headers: api_auth_header
    assert_response :success
  end
end
