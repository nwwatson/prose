require "test_helper"

class SignInReturnTest < ActionDispatch::IntegrationTest
  test "password sign-in returns to the saved OAuth consent screen" do
    get oauth_authorization_path(authorization_params(oauth_clients(:claude)))
    post admin_session_path, params: { email: users(:admin).email, password: "P@ssw0rd!Strong1" }

    assert_match %r{\Ahttp://www.example.com/oauth/authorize\?}, response.location
  end

  test "sign-in without a saved path goes to the dashboard" do
    post admin_session_path, params: { email: users(:admin).email, password: "P@ssw0rd!Strong1" }

    assert_redirected_to admin_root_path
  end

  test "passkey sign-in returns to the saved OAuth consent screen" do
    get oauth_authorization_path(authorization_params(oauth_clients(:claude)))
    passkey = passkeys(:admin_passkey)
    post admin_passkey_authentication_options_path

    fake_credential = Object.new
    fake_credential.define_singleton_method(:id) { passkey.credential_id }
    fake_credential.define_singleton_method(:sign_count) { 6 }
    fake_credential.define_singleton_method(:verify) { |*_args, **_kwargs| true }

    with_singleton_stub(WebAuthn::Credential, :from_get, ->(*_args, **_kwargs) { fake_credential }) do
      post admin_passkey_authentication_verify_path, params: { credential: { id: passkey.credential_id } }, as: :json
    end

    assert_response :success
    assert_match %r{\A/oauth/authorize\?}, response.parsed_body["redirect_url"]
  end
end
