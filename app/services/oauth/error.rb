module Oauth
  # An OAuth error response (RFC 6749 §4.1.2.1 and §5.2): `code` is the
  # registered error code sent to the client, `description` a human-readable hint.
  class Error < StandardError
    attr_reader :code, :description

    def initialize(code, description = nil)
      @code = code
      @description = description
      super(description || code)
    end

    def to_h
      { error: code, error_description: description }.compact
    end
  end
end
