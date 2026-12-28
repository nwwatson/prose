require "test_helper"

class OauthAuthorizationCodeTest < ActiveSupport::TestCase
  setup do
    @code, @raw = OauthAuthorizationCode.issue!(
      client: oauth_clients(:claude), user: users(:admin), redirect_uri: "https://claude.ai/api/mcp/auth_callback",
      code_challenge: Oauth::Pkce.challenge_for("v" * 43), resource: nil
    )
  end

  test "stores only a digest and finds the code by its raw value" do
    assert_not_equal @raw, @code.code_digest
    assert_equal @code, OauthAuthorizationCode.find_by_raw_code(@raw)
    assert_nil OauthAuthorizationCode.find_by_raw_code("nope")
    assert_nil OauthAuthorizationCode.find_by_raw_code(nil)
  end

  test "expires after ten minutes" do
    assert_not @code.expired?
    travel 11.minutes do
      assert @code.expired?
    end
  end

  test "claim! succeeds once" do
    assert @code.claim!
    assert_not @code.claim!
    assert @code.reload.used?
  end

  test "purgeable covers codes a day past expiry" do
    assert_not_includes OauthAuthorizationCode.purgeable, @code
    @code.update_columns(expires_at: 2.days.ago)
    assert_includes OauthAuthorizationCode.purgeable, @code
  end
end
