module Oauth
  # The token endpoint's grants: `authorization_code` (with PKCE) and
  # `refresh_token` (rotated on every use). Returns ApiToken::OauthGrant::Credentials
  # or raises Oauth::Error.
  class TokenExchange
    def self.call(params, resources:)
      new(params, resources:).call
    end

    def initialize(params, resources:)
      @params = params
      @resources = resources
    end

    def call
      case param(:grant_type)
      when "authorization_code" then exchange_code
      when "refresh_token" then refresh
      when nil then raise Error.new("invalid_request", "grant_type is required")
      else raise Error.new("unsupported_grant_type")
      end
    end

    private

    def exchange_code
      code, verifier = require_params(:code, :code_verifier)
      # OAuth 2.1 drops the token request's redirect_uri (PKCE binds the code to
      # the client); when a client still sends it, it has to match.
      redirect_uri = param(:redirect_uri)
      client = find_client(require_params(:client_id).first)
      record = OauthAuthorizationCode.find_by_raw_code(code)
      raise invalid_grant("unknown authorization code") unless record && record.oauth_client_id == client.id

      revoke_replayed(record) if record.used?
      raise invalid_grant("authorization code has expired") if record.expired?
      raise invalid_grant("redirect_uri does not match the authorization request") if redirect_uri && redirect_uri != record.redirect_uri
      raise invalid_grant("code_verifier does not match the code_challenge") unless Pkce.verify(verifier, record.code_challenge)

      resource = resolve_resource(record.resource)
      revoke_replayed(record) unless record.claim!

      issue_grant(record, client, resource)
    end

    def issue_grant(record, client, resource)
      ApiToken.transaction do
        token, credentials = ApiToken.issue_oauth_grant!(user: record.user, client: client, resource: resource)
        record.update_columns(api_token_id: token.id)
        client.touch_usage!
        credentials
      end
    end

    def refresh
      raw_token = require_params(:refresh_token).first
      token = ApiToken.find_by_refresh_token(raw_token)
      raise invalid_grant("refresh token is invalid or expired") unless token

      client_id = param(:client_id)
      raise invalid_grant("refresh token was issued to another client") if client_id && client_id != token.oauth_client.client_id

      credentials = token.rotate_oauth_tokens!(raw_token)
      raise invalid_grant("refresh token is invalid or expired") unless credentials

      token.oauth_client.touch_usage!
      credentials
    end

    # A redeemed code presented again means it leaked: end the grant it produced.
    def revoke_replayed(record)
      record.reload.api_token&.revoke!
      raise invalid_grant("authorization code has already been used")
    end

    def find_client(client_id)
      OauthClient.find_by(client_id: client_id) || raise(Error.new("invalid_client", "unknown client_id"))
    end

    # RFC 8707: the token's resource is the one named at authorization; a
    # different one here is an error, and none at all falls back to it.
    def resolve_resource(authorized)
      requested = param(:resource)
      return authorized if requested.nil?

      requested = Resources.normalize(requested)
      raise Error.new("invalid_target", "unknown resource") unless @resources.include?(requested)
      raise Error.new("invalid_target", "resource does not match the authorization request") if authorized && requested != authorized

      requested
    end

    def require_params(*names)
      names.map { |name| param(name) || raise(Error.new("invalid_request", "#{name} is required")) }
    end

    def param(name)
      value = @params[name]
      value.is_a?(String) && value.present? ? value : nil
    end

    def invalid_grant(description)
      Error.new("invalid_grant", description)
    end
  end
end
