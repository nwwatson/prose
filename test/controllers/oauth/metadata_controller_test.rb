require "test_helper"

class Oauth::MetadataControllerTest < ActionDispatch::IntegrationTest
  test "authorization server metadata" do
    get "/.well-known/oauth-authorization-server"

    assert_response :success
    body = response.parsed_body
    assert_equal "http://www.example.com", body["issuer"]
    assert_equal "http://www.example.com/oauth/authorize", body["authorization_endpoint"]
    assert_equal "http://www.example.com/oauth/token", body["token_endpoint"]
    assert_equal "http://www.example.com/oauth/register", body["registration_endpoint"]
    assert_equal [ "S256" ], body["code_challenge_methods_supported"]
    assert_equal [ "none" ], body["token_endpoint_auth_methods_supported"]
    assert_equal true, body["client_id_metadata_document_supported"]
    assert_equal true, body["authorization_response_iss_parameter_supported"]
  end

  test "protected resource metadata for the MCP endpoint" do
    get "/.well-known/oauth-protected-resource/mcp"

    assert_response :success
    assert_equal "http://www.example.com/mcp", response.parsed_body["resource"]
    assert_equal [ "http://www.example.com" ], response.parsed_body["authorization_servers"]
  end

  test "protected resource metadata for the site root" do
    get "/.well-known/oauth-protected-resource"

    assert_equal "http://www.example.com", response.parsed_body["resource"]
  end

  test "unknown protected resource paths are not found" do
    get "/.well-known/oauth-protected-resource/posts"

    assert_response :not_found
  end
end
