module Oauth
  # Proof Key for Code Exchange (RFC 7636), S256 only: OAuth 2.1 and the MCP
  # authorization spec forbid `plain`.
  module Pkce
    METHOD = "S256"
    # base64url(SHA-256) without padding is always 43 characters.
    CHALLENGE_FORMAT = /\A[A-Za-z0-9_-]{43}\z/
    VERIFIER_FORMAT = /\A[A-Za-z0-9\-._~]{43,128}\z/

    module_function

    def valid_challenge?(challenge, method)
      method == METHOD && challenge.is_a?(String) && challenge.match?(CHALLENGE_FORMAT)
    end

    def verify(verifier, challenge)
      return false unless verifier.is_a?(String) && verifier.match?(VERIFIER_FORMAT)

      ActiveSupport::SecurityUtils.secure_compare(challenge_for(verifier), challenge)
    end

    def challenge_for(verifier)
      Base64.urlsafe_encode64(Digest::SHA256.digest(verifier), padding: false)
    end
  end
end
