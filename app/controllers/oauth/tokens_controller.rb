module Oauth
  # The OAuth token endpoint: exchanges an authorization code (with its PKCE
  # verifier) or a refresh token for a new access and refresh token.
  class TokensController < ActionController::API
    rate_limit to: 60, within: 1.minute

    before_action { response.set_header("Cache-Control", "no-store") }

    def create
      credentials = TokenExchange.call(params, resources: Resources.all(request.base_url))

      render json: {
        access_token: credentials.access_token,
        token_type: "Bearer",
        expires_in: credentials.expires_in,
        refresh_token: credentials.refresh_token
      }
    rescue Error => e
      render json: e.to_h, status: e.code == "invalid_client" ? :unauthorized : :bad_request
    end
  end
end
