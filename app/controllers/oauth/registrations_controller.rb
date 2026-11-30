module Oauth
  # Dynamic Client Registration (RFC 7591) for public clients. Registration is
  # open, as MCP clients expect, so it's rate limited and clients that never
  # obtain a grant are deleted by OauthCleanupJob. A registered client can do
  # nothing until a signed-in user allows it on the consent screen.
  class RegistrationsController < ActionController::API
    rate_limit to: 10, within: 1.minute

    SUPPORTED_GRANT_TYPES = %w[authorization_code refresh_token].freeze
    DEFAULT_CLIENT_NAME = "MCP client"

    def create
      metadata = parse_metadata
      validate!(metadata)
      client = OauthClient.register!(name: client_name(metadata), redirect_uris: metadata["redirect_uris"])

      response.set_header("Cache-Control", "no-store")
      render status: :created, json: {
        client_id: client.client_id,
        client_id_issued_at: client.created_at.to_i,
        client_name: client.name,
        redirect_uris: client.redirect_uris,
        grant_types: SUPPORTED_GRANT_TYPES,
        response_types: [ "code" ],
        token_endpoint_auth_method: "none"
      }
    rescue Error => e
      render json: e.to_h, status: :bad_request
    end

    private

    def parse_metadata
      metadata = JSON.parse(request.raw_post)
      raise invalid_metadata("request body must be a JSON object") unless metadata.is_a?(Hash)

      metadata
    rescue JSON::ParserError
      raise invalid_metadata("request body must be a JSON object")
    end

    def validate!(metadata)
      uris = metadata["redirect_uris"]
      valid_uris = uris.is_a?(Array) && uris.size.between?(1, OauthClient::MAX_REDIRECT_URIS) &&
        uris.all? { |uri| OauthClient.valid_redirect_uri?(uri) }
      raise Error.new("invalid_redirect_uri", "redirect_uris must be https URLs, or http on a loopback host") unless valid_uris

      unless metadata["token_endpoint_auth_method"].in?([ nil, "none" ])
        raise invalid_metadata("only token_endpoint_auth_method \"none\" is supported")
      end
      raise invalid_metadata("unsupported grant_types") unless subset?(metadata["grant_types"], SUPPORTED_GRANT_TYPES)
      raise invalid_metadata("unsupported response_types") unless subset?(metadata["response_types"], [ "code" ])
      raise invalid_metadata("client_name must be a string") unless metadata["client_name"].nil? || metadata["client_name"].is_a?(String)
    end

    def subset?(values, supported)
      values.nil? || (values.is_a?(Array) && values.all? { |value| supported.include?(value) })
    end

    def client_name(metadata)
      metadata["client_name"].to_s.strip.presence&.first(OauthClient::NAME_MAX_LENGTH) || DEFAULT_CLIENT_NAME
    end

    def invalid_metadata(description)
      Error.new("invalid_client_metadata", description)
    end
  end
end
