require "test_helper"

class Oauth::RegistrationsControllerTest < ActionDispatch::IntegrationTest
  def register(body)
    post "/oauth/register", params: body.is_a?(String) ? body : body.to_json, headers: { "Content-Type" => "application/json" }
  end

  test "registers a public client" do
    assert_difference -> { OauthClient.count }, 1 do
      register(client_name: "Claude", redirect_uris: [ OauthHelper::CLAUDE_REDIRECT_URI ],
        grant_types: %w[authorization_code refresh_token], response_types: [ "code" ], token_endpoint_auth_method: "none")
    end

    assert_response :created
    body = response.parsed_body
    client = OauthClient.find_by!(client_id: body["client_id"])
    assert client.dynamic?
    assert_equal "Claude", body["client_name"]
    assert_equal [ OauthHelper::CLAUDE_REDIRECT_URI ], body["redirect_uris"]
    assert_equal "none", body["token_endpoint_auth_method"]
    assert_equal "no-store", response.headers["Cache-Control"]
  end

  test "defaults the client name" do
    register(redirect_uris: [ "http://localhost:4000/callback" ])

    assert_response :created
    assert_equal "MCP client", response.parsed_body["client_name"]
  end

  test "rejects unusable redirect URIs" do
    [ [], [ "http://evil.example/cb" ], "https://x.example/cb", Array.new(11) { |i| "https://x.example/#{i}" } ].each do |uris|
      assert_no_difference -> { OauthClient.count } do
        register(redirect_uris: uris)
      end
      assert_response :bad_request
      assert_equal "invalid_redirect_uri", response.parsed_body["error"]
    end
  end

  test "rejects confidential clients and unsupported grants" do
    register(redirect_uris: [ OauthHelper::CLAUDE_REDIRECT_URI ], token_endpoint_auth_method: "client_secret_basic")
    assert_equal "invalid_client_metadata", response.parsed_body["error"]

    register(redirect_uris: [ OauthHelper::CLAUDE_REDIRECT_URI ], grant_types: [ "client_credentials" ])
    assert_equal "invalid_client_metadata", response.parsed_body["error"]

    register(redirect_uris: [ OauthHelper::CLAUDE_REDIRECT_URI ], response_types: [ "token" ])
    assert_equal "invalid_client_metadata", response.parsed_body["error"]
  end

  test "rejects a body that isn't a JSON object" do
    register("not json")
    assert_response :bad_request
    assert_equal "invalid_client_metadata", response.parsed_body["error"]
  end
end
