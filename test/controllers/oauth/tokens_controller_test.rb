require "test_helper"

class Oauth::TokensControllerTest < ActionDispatch::IntegrationTest
  setup do
    @client = oauth_clients(:claude)
  end

  def exchange(code, **overrides)
    post oauth_token_path, params: {
      grant_type: "authorization_code", code: code, client_id: @client.client_id,
      redirect_uri: @client.redirect_uris.first, code_verifier: OauthHelper::PKCE_VERIFIER
    }.merge(overrides).compact
  end

  test "exchanges a code for an access and refresh token" do
    exchange(obtain_authorization_code(@client))

    assert_response :success
    body = response.parsed_body
    assert_equal "Bearer", body["token_type"]
    assert_equal 3600, body["expires_in"]
    assert_equal "no-store", response.headers["Cache-Control"]

    token = ApiToken.find_by_raw_token(body["access_token"])
    assert_equal users(:admin), token.user
    assert_equal @client, token.oauth_client
    assert_equal "http://www.example.com/mcp", token.resource
  end

  test "redirect_uri may be omitted but must match when sent" do
    exchange(obtain_authorization_code(@client), redirect_uri: nil)
    assert_response :success

    exchange(obtain_authorization_code(@client), redirect_uri: "https://claude.ai/other")
    assert_equal "invalid_grant", response.parsed_body["error"]
  end

  test "rejects a wrong code_verifier" do
    exchange(obtain_authorization_code(@client), code_verifier: "x" * 43)

    assert_response :bad_request
    assert_equal "invalid_grant", response.parsed_body["error"]
  end

  test "rejects an expired code" do
    code = obtain_authorization_code(@client)

    travel 11.minutes do
      exchange(code)
    end
    assert_equal "invalid_grant", response.parsed_body["error"]
  end

  test "rejects a code issued to another client" do
    code = obtain_authorization_code(@client)
    exchange(code, client_id: oauth_clients(:local_cli).client_id)

    assert_equal "invalid_grant", response.parsed_body["error"]
  end

  test "an unknown client is invalid_client with 401" do
    exchange("whatever", client_id: "nope")

    assert_response :unauthorized
    assert_equal "invalid_client", response.parsed_body["error"]
  end

  test "replaying a code fails and revokes the grant it produced" do
    code = obtain_authorization_code(@client)
    exchange(code)
    access_token = response.parsed_body["access_token"]

    exchange(code)

    assert_equal "invalid_grant", response.parsed_body["error"]
    assert_nil ApiToken.find_by_raw_token(access_token)
  end

  test "rejects a resource other than the one authorized" do
    exchange(obtain_authorization_code(@client), resource: "http://www.example.com")
    assert_equal "invalid_target", response.parsed_body["error"]

    exchange(obtain_authorization_code(@client), resource: "https://other.example/mcp")
    assert_equal "invalid_target", response.parsed_body["error"]
  end

  test "refresh rotates both tokens" do
    tokens = obtain_oauth_tokens(@client)

    post oauth_token_path, params: { grant_type: "refresh_token", refresh_token: tokens["refresh_token"], client_id: @client.client_id }

    assert_response :success
    refreshed = response.parsed_body
    assert_not_equal tokens["access_token"], refreshed["access_token"]
    assert_nil ApiToken.find_by_raw_token(tokens["access_token"])
    assert ApiToken.find_by_raw_token(refreshed["access_token"])

    post oauth_token_path, params: { grant_type: "refresh_token", refresh_token: tokens["refresh_token"] }
    assert_equal "invalid_grant", response.parsed_body["error"]
  end

  test "refresh refuses another client's token" do
    tokens = obtain_oauth_tokens(@client)
    post oauth_token_path, params: { grant_type: "refresh_token", refresh_token: tokens["refresh_token"], client_id: "other" }

    assert_equal "invalid_grant", response.parsed_body["error"]
  end

  test "missing and unsupported grant types" do
    post oauth_token_path, params: {}
    assert_equal "invalid_request", response.parsed_body["error"]

    post oauth_token_path, params: { grant_type: "client_credentials" }
    assert_equal "unsupported_grant_type", response.parsed_body["error"]

    post oauth_token_path, params: { grant_type: "authorization_code", client_id: @client.client_id }
    assert_equal "invalid_request", response.parsed_body["error"]
  end
end
