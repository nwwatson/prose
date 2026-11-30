require "test_helper"

class Oauth::PkceTest < ActiveSupport::TestCase
  # RFC 7636 Appendix B.
  VERIFIER = "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk"
  CHALLENGE = "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM"

  test "computes the RFC 7636 example challenge" do
    assert_equal CHALLENGE, Oauth::Pkce.challenge_for(VERIFIER)
  end

  test "verify accepts the matching verifier only" do
    assert Oauth::Pkce.verify(VERIFIER, CHALLENGE)
    assert_not Oauth::Pkce.verify(VERIFIER.reverse, CHALLENGE)
    assert_not Oauth::Pkce.verify("short", CHALLENGE)
    assert_not Oauth::Pkce.verify(nil, CHALLENGE)
  end

  test "valid_challenge? requires S256 and a well-formed challenge" do
    assert Oauth::Pkce.valid_challenge?(CHALLENGE, "S256")
    assert_not Oauth::Pkce.valid_challenge?(CHALLENGE, "plain")
    assert_not Oauth::Pkce.valid_challenge?(CHALLENGE, nil)
    assert_not Oauth::Pkce.valid_challenge?("too-short", "S256")
    assert_not Oauth::Pkce.valid_challenge?(nil, "S256")
  end
end
