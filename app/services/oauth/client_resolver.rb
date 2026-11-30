module Oauth
  # Finds the client an authorization request names. A dynamically registered
  # client is a lookup; a Client ID Metadata Document URL is fetched, or served
  # from the copy cached in oauth_clients while it is fresh.
  module ClientResolver
    METADATA_CACHE_TTL = 24.hours

    module_function

    # Returns an OauthClient, or raises Oauth::Error (invalid_client).
    def call(client_id)
      raise Error.new("invalid_client", "client_id is required") unless client_id.is_a?(String) && client_id.present?
      return metadata_document_client(client_id) if ClientMetadataFetcher.metadata_document_url?(client_id)

      OauthClient.dynamic.find_by(client_id: client_id) || raise(Error.new("invalid_client", "unknown client_id"))
    end

    def metadata_document_client(client_id)
      client = OauthClient.metadata_document.find_or_initialize_by(client_id: client_id)
      return client if client.persisted? && client.metadata_fetched_at&.after?(METADATA_CACHE_TTL.ago)

      # Fetched before any write, so no transaction is open during the HTTP call.
      client.assign_attributes(ClientMetadataFetcher.call(client_id).merge(metadata_fetched_at: Time.current))
      raise Error.new("invalid_client", "client metadata document has invalid redirect_uris") unless client.save

      client
    rescue ActiveRecord::RecordNotUnique
      # A concurrent request cached the same document first.
      OauthClient.metadata_document.find_by!(client_id: client_id)
    end
  end
end
