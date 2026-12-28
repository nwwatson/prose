# Helpers for driving the OAuth flow in integration tests.
module OauthHelper
  CLAUDE_REDIRECT_URI = "https://claude.ai/api/mcp/auth_callback"
  PKCE_VERIFIER = "dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk"

  def pkce_challenge(verifier = PKCE_VERIFIER)
    Oauth::Pkce.challenge_for(verifier)
  end

  def authorization_params(client, **overrides)
    {
      response_type: "code", client_id: client.client_id, redirect_uri: client.redirect_uris.first,
      code_challenge: pkce_challenge, code_challenge_method: "S256", state: "xyz",
      resource: "http://www.example.com/mcp"
    }.merge(overrides)
  end

  # Signs in as `user`, allows `client`, and returns the raw authorization code.
  def obtain_authorization_code(client, user: users(:admin), **overrides)
    sign_in(user)
    post oauth_authorization_path, params: authorization_params(client, **overrides).merge(decision: "allow")
    Rack::Utils.parse_query(URI.parse(response.location).query).fetch("code")
  end

  # Runs the whole flow and returns the token response as a Hash.
  def obtain_oauth_tokens(client, user: users(:admin))
    code = obtain_authorization_code(client, user: user)
    post oauth_token_path, params: {
      grant_type: "authorization_code", code: code, client_id: client.client_id,
      redirect_uri: client.redirect_uris.first, code_verifier: PKCE_VERIFIER
    }
    JSON.parse(response.body)
  end
end
