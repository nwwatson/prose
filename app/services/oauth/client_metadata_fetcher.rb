module Oauth
  # Fetches and validates a Client ID Metadata Document: a client whose
  # `client_id` is an https URL publishes its name and redirect URIs there. The
  # URL comes from whoever starts an authorization request, so the fetch goes
  # through Outbound::Connection (SSRF guard, no redirects, size cap).
  # Returns the attributes for an OauthClient or raises Oauth::Error.
  class ClientMetadataFetcher
    MAX_BYTES = 16.kilobytes
    NETWORK_ERRORS = [
      Outbound::UrlGuard::UnsafeUrlError, Outbound::Connection::Error, SocketError, Timeout::Error,
      SystemCallError, OpenSSL::SSL::SSLError, Net::HTTPBadResponse, EOFError, IOError
    ].freeze

    def self.metadata_document_url?(client_id)
      uri = OauthClient.parse_uri(client_id)
      uri.is_a?(URI::HTTPS) && uri.host.present? && uri.path.present? && uri.path != "/" &&
        uri.fragment.nil? && uri.userinfo.nil? && !uri.path.split("/").intersect?(%w[. ..])
    end

    def self.call(client_id)
      new(client_id).call
    end

    def initialize(client_id)
      @client_id = client_id
    end

    def call
      raise invalid("client_id is not a valid metadata document URL") unless self.class.metadata_document_url?(@client_id)

      attributes_from(parse(fetch))
    end

    private

    def fetch
      uri = URI.parse(@client_id)
      request = Net::HTTP::Get.new(uri)
      request["Accept"] = "application/json"
      response = Outbound::Connection.request(uri, request, max_bytes: MAX_BYTES)
      raise invalid("client metadata document returned HTTP #{response.code}") unless response.code == 200

      response.body
    rescue *NETWORK_ERRORS => e
      Rails.logger.info("[OAuth] client metadata fetch failed for #{@client_id}: #{e.class}: #{e.message}")
      raise invalid("client metadata document could not be fetched")
    end

    def parse(body)
      document = JSON.parse(body)
      raise invalid("client metadata document must be a JSON object") unless document.is_a?(Hash)

      document
    rescue JSON::ParserError
      raise invalid("client metadata document is not valid JSON")
    end

    def attributes_from(document)
      raise invalid("client metadata document client_id does not match its URL") unless document["client_id"] == @client_id
      # Prose only supports public clients; a document claiming a secret-based
      # method describes a client this server can't authenticate.
      unless document["token_endpoint_auth_method"].in?([ nil, "none" ])
        raise invalid("only token_endpoint_auth_method \"none\" is supported")
      end

      {
        name: client_name(document["client_name"]),
        redirect_uris: document["redirect_uris"],
        registration_type: :metadata_document
      }
    end

    def client_name(value)
      name = value.is_a?(String) ? value.strip : ""
      name = URI.parse(@client_id).host if name.empty?
      name.first(OauthClient::NAME_MAX_LENGTH)
    end

    def invalid(description)
      Error.new("invalid_client", description)
    end
  end
end
