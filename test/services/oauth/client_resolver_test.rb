require "test_helper"

class Oauth::ClientResolverTest < ActiveSupport::TestCase
  CLIENT_ID = "https://app.example/oauth/client-metadata.json"
  ATTRIBUTES = { name: "Example App", redirect_uris: [ "https://app.example/callback" ], registration_type: :metadata_document }.freeze

  test "finds a dynamically registered client" do
    assert_equal oauth_clients(:claude), Oauth::ClientResolver.call("dcr_claude_client_id")
  end

  test "raises invalid_client for an unknown or missing client_id" do
    assert_equal "invalid_client", assert_raises(Oauth::Error) { Oauth::ClientResolver.call("nope") }.code
    assert_raises(Oauth::Error) { Oauth::ClientResolver.call(nil) }
  end

  test "fetches and caches a metadata document client" do
    calls = 0
    fetch = ->(_client_id) { calls += 1; ATTRIBUTES }

    with_singleton_stub(Oauth::ClientMetadataFetcher, :call, fetch) do
      client = Oauth::ClientResolver.call(CLIENT_ID)
      assert client.metadata_document?
      assert_equal "Example App", client.name

      assert_equal client, Oauth::ClientResolver.call(CLIENT_ID)
      assert_equal 1, calls

      travel 25.hours do
        Oauth::ClientResolver.call(CLIENT_ID)
        assert_equal 2, calls
      end
    end
  end

  test "rejects a metadata document with unusable redirect URIs" do
    bad = ATTRIBUTES.merge(redirect_uris: [ "http://evil.example/cb" ])

    with_singleton_stub(Oauth::ClientMetadataFetcher, :call, ->(_) { bad }) do
      assert_raises(Oauth::Error) { Oauth::ClientResolver.call(CLIENT_ID) }
    end
    assert_nil OauthClient.find_by(client_id: CLIENT_ID)
  end
end
