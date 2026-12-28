module Api
  module TokenAuthenticatable
    extend ActiveSupport::Concern

    # Requests per minute for one token (or one IP without a token).
    RATE_LIMIT_PER_TOKEN = 60
    # Requests per minute from one IP across all tokens. Looser than the per-token
    # limit because claude.ai connectors all call from Anthropic's IPs.
    RATE_LIMIT_PER_IP = 300

    included do
      before_action :authenticate_api_token!
    end

    private

    def authenticate_api_token!
      token_string = extract_bearer_token
      return reject_api_request("Missing or invalid Authorization header", token_presented: false) unless token_string

      api_token = ApiToken.find_by_raw_token(token_string)
      return reject_api_request("Invalid API token", token_presented: true) unless api_token

      api_token.touch_usage!(ip_address: request.remote_ip)
      Current.user = api_token.user
    end

    # Every 401 names the OAuth protected resource metadata (RFC 9728), which is
    # how an MCP client discovers it can sign in instead of failing outright.
    def reject_api_request(message, token_presented:)
      challenge = %(Bearer resource_metadata="#{protected_resource_metadata_url}")
      challenge += %(, error="invalid_token") if token_presented
      response.set_header("WWW-Authenticate", challenge)
      render_unauthorized(message)
    end

    # The REST API's resource is the site root; Mcp::SessionsController overrides this.
    def protected_resource_metadata_url
      oauth_protected_resource_metadata_url
    end

    # The per-token rate-limit bucket. Without a token it falls back to the IP;
    # a separate per-IP limit stops fake tokens from buying fresh buckets.
    def api_rate_limit_key
      token_string = extract_bearer_token
      token_string ? "token:#{ApiToken.digest(token_string)}" : "ip:#{request.remote_ip}"
    end

    def extract_bearer_token
      header = request.headers["Authorization"]
      return nil unless header&.start_with?("Bearer ")

      header.delete_prefix("Bearer ").presence
    end

    def render_unauthorized(message)
      render json: { error: message }, status: :unauthorized
    end
  end
end
