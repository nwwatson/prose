module Oauth
  # OAuth discovery documents. MCP clients start from a 401 on /mcp, read the
  # protected resource metadata (RFC 9728) it points to, then the authorization
  # server metadata (RFC 8414) it names. Prose is its own authorization server,
  # and the issuer is the site's base URL.
  class MetadataController < ActionController::API
    before_action { expires_in 1.hour, public: true }

    def authorization_server
      render json: {
        issuer: request.base_url,
        authorization_endpoint: oauth_authorization_url,
        token_endpoint: oauth_token_url,
        registration_endpoint: oauth_registration_url,
        response_types_supported: [ "code" ],
        response_modes_supported: [ "query" ],
        grant_types_supported: %w[authorization_code refresh_token],
        code_challenge_methods_supported: [ Pkce::METHOD ],
        token_endpoint_auth_methods_supported: [ "none" ],
        client_id_metadata_document_supported: true,
        authorization_response_iss_parameter_supported: true
      }
    end

    # `/.well-known/oauth-protected-resource/mcp` describes the MCP endpoint (the
    # URL a connector is configured with); the bare path describes the REST API.
    def protected_resource
      resource = case params[:resource_path]
      when nil then request.base_url
      when "mcp" then Resources.mcp(request.base_url)
      end
      return head :not_found unless resource

      render json: { resource: resource, authorization_servers: [ request.base_url ], bearer_methods_supported: [ "header" ] }
    end
  end
end
