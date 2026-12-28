require "test_helper"

class Oauth::ClientMetadataFetcherTest < ActiveSupport::TestCase
  CLIENT_ID = "https://app.example/oauth/client-metadata.json"

  FakeResponse = Struct.new(:code, :body) do
    def read_body
      yield body
    end
  end

  def document(**overrides)
    { client_id: CLIENT_ID, client_name: "Example App", redirect_uris: [ "https://app.example/callback" ] }.merge(overrides)
  end

  def fetch_with(response, client_id: CLIENT_ID, **options, &block)
    with_fake_http(response, **options) do |http|
      result = Oauth::ClientMetadataFetcher.call(client_id)
      block ? block.call(result, http) : result
    end
  end

  test "returns the client attributes from a valid document" do
    fetch_with(FakeResponse.new("200", document.to_json)) do |attributes, http|
      assert_equal "Example App", attributes[:name]
      assert_equal [ "https://app.example/callback" ], attributes[:redirect_uris]
      assert_equal :metadata_document, attributes[:registration_type]
      assert http.use_ssl
      assert_equal "/oauth/client-metadata.json", http.last_request.path
    end
  end

  test "falls back to the host when the document has no client_name" do
    attributes = fetch_with(FakeResponse.new("200", document(client_name: nil).to_json))

    assert_equal "app.example", attributes[:name]
  end

  test "rejects a document whose client_id isn't its own URL" do
    error = assert_raises(Oauth::Error) do
      fetch_with(FakeResponse.new("200", document(client_id: "https://evil.example/doc.json").to_json))
    end
    assert_equal "invalid_client", error.code
  end

  test "rejects a confidential client" do
    assert_raises(Oauth::Error) do
      fetch_with(FakeResponse.new("200", document(token_endpoint_auth_method: "client_secret_basic").to_json))
    end
  end

  test "rejects non-200 responses, bad JSON and oversized documents" do
    assert_raises(Oauth::Error) { fetch_with(FakeResponse.new("302", "")) }
    assert_raises(Oauth::Error) { fetch_with(FakeResponse.new("200", "<html>")) }
    assert_raises(Oauth::Error) { fetch_with(FakeResponse.new("200", "[]")) }
    assert_raises(Oauth::Error) { fetch_with(FakeResponse.new("200", " " * 20.kilobytes)) }
  end

  test "refuses to fetch from a private address" do
    error = assert_raises(Oauth::Error) do
      fetch_with(FakeResponse.new("200", document.to_json), resolved_ip: "169.254.169.254")
    end
    assert_equal "invalid_client", error.code
  end

  test "rejects client_id values that aren't https URLs with a path" do
    [ "http://app.example/doc.json", "https://app.example", "https://app.example/", "https://app.example/doc#x",
      "https://u:p@app.example/doc", "https://app.example/a/../doc", "not a url" ].each do |client_id|
      assert_not Oauth::ClientMetadataFetcher.metadata_document_url?(client_id), client_id
      assert_raises(Oauth::Error) { Oauth::ClientMetadataFetcher.call(client_id) }
    end
  end
end
