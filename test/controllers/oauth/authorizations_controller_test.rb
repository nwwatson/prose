require "test_helper"

class Oauth::AuthorizationsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @client = oauth_clients(:claude)
  end

  def redirect_params
    assert_response :see_other
    location = URI.parse(response.location)
    assert_equal "https://claude.ai/api/mcp/auth_callback", "#{location.scheme}://#{location.host}#{location.path}"
    Rack::Utils.parse_query(location.query)
  end

  test "sends a signed-out user to sign in and back to the consent screen" do
    get oauth_authorization_path(authorization_params(@client))
    assert_redirected_to new_admin_session_path

    sign_in(users(:writer))

    assert_response :success
    assert_equal oauth_authorization_path, path
    assert_select "h2", text: /Claude/
    assert_select "input[type=hidden][name=code_challenge][value=?]", pkce_challenge
  end

  test "allowing redirects to the client with a code, state and iss" do
    sign_in(users(:admin))

    assert_difference -> { OauthAuthorizationCode.count }, 1 do
      post oauth_authorization_path, params: authorization_params(@client).merge(decision: "allow")
    end

    params = redirect_params
    assert params["code"].present?
    assert_equal "xyz", params["state"]
    assert_equal "http://www.example.com", params["iss"]

    code = OauthAuthorizationCode.find_by_raw_code(params["code"])
    assert_equal users(:admin), code.user
    assert_equal "http://www.example.com/mcp", code.resource
  end

  test "denying redirects with access_denied" do
    sign_in(users(:admin))

    assert_no_difference -> { OauthAuthorizationCode.count } do
      post oauth_authorization_path, params: authorization_params(@client).merge(decision: "deny")
    end
    assert_equal "access_denied", redirect_params["error"]
  end

  test "an unknown client is shown an error page, not redirected" do
    sign_in(users(:admin))
    get oauth_authorization_path(authorization_params(@client, client_id: "unknown"))

    assert_response :bad_request
    assert_select "h2", text: I18n.t("oauth.authorizations.error.title")
  end

  test "an unregistered redirect_uri is shown an error page, not redirected" do
    sign_in(users(:admin))
    get oauth_authorization_path(authorization_params(@client, redirect_uri: "https://evil.example/cb"))

    assert_response :bad_request
    assert_select "p", text: I18n.t("oauth.authorizations.error.invalid_redirect_uri")
  end

  test "a missing or plain PKCE challenge is sent back as invalid_request" do
    sign_in(users(:admin))

    get oauth_authorization_path(authorization_params(@client, code_challenge: nil))
    assert_equal "invalid_request", redirect_params["error"]

    get oauth_authorization_path(authorization_params(@client, code_challenge_method: "plain"))
    assert_equal "invalid_request", redirect_params["error"]
  end

  test "other response types and foreign resources are refused" do
    sign_in(users(:admin))

    get oauth_authorization_path(authorization_params(@client, response_type: "token"))
    assert_equal "unsupported_response_type", redirect_params["error"]

    get oauth_authorization_path(authorization_params(@client, resource: "https://other.example/mcp"))
    assert_equal "invalid_target", redirect_params["error"]
  end

  test "a loopback-only client gets a warning on the consent screen" do
    sign_in(users(:admin))
    get oauth_authorization_path(authorization_params(oauth_clients(:local_cli), redirect_uri: "http://127.0.0.1:5000/callback"))

    assert_response :success
    assert_select "p", text: I18n.t("oauth.authorizations.new.loopback_warning")
  end

  test "a POST is validated like the GET" do
    sign_in(users(:admin))
    post oauth_authorization_path, params: authorization_params(@client, redirect_uri: "https://evil.example/cb").merge(decision: "allow")

    assert_response :bad_request
    assert_equal 0, OauthAuthorizationCode.count
  end
end
