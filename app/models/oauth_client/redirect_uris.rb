# Which redirect URIs a client may register and how a requested one is matched.
# Only https URIs, or http on a loopback host for clients running on the
# user's own machine (Claude Code, for example). A loopback URI matches on any
# port, as RFC 8252 asks, since native clients pick a free port per run.
module OauthClient::RedirectUris
  extend ActiveSupport::Concern

  MAX_REDIRECT_URIS = 10
  MAX_URI_LENGTH = 2048
  LOOPBACK_HOSTS = %w[localhost 127.0.0.1 ::1].freeze

  included do
    validate :redirect_uris_must_be_valid
  end

  class_methods do
    def valid_redirect_uri?(value)
      uri = parse_uri(value)
      return false unless uri&.absolute? && uri.host.present?
      return false if uri.fragment || uri.userinfo

      uri.scheme == "https" || (uri.scheme == "http" && loopback?(uri))
    end

    def loopback?(uri)
      LOOPBACK_HOSTS.include?(uri.hostname)
    end

    def parse_uri(value)
      return nil unless value.is_a?(String) && value.length <= MAX_URI_LENGTH

      URI.parse(value)
    rescue URI::InvalidURIError
      nil
    end
  end

  def redirect_uri_allowed?(requested)
    return false unless self.class.valid_redirect_uri?(requested)

    redirect_uris.any? { |registered| redirect_uri_matches?(registered, requested) }
  end

  # True when every redirect URI points back at the user's own machine, which the
  # consent screen warns about: anyone can publish a document naming such URIs.
  def loopback_only?
    redirect_uris.all? { |uri| (parsed = self.class.parse_uri(uri)) && self.class.loopback?(parsed) }
  end

  private

  def redirect_uri_matches?(registered, requested)
    return true if registered == requested

    a, b = self.class.parse_uri(registered), self.class.parse_uri(requested)
    return false unless a && b && a.scheme == "http" && self.class.loopback?(a)

    # Port-agnostic, but the host has to match exactly: localhost ≠ 127.0.0.1.
    [ a.scheme, a.hostname, a.path, a.query ] == [ b.scheme, b.hostname, b.path, b.query ]
  end

  def redirect_uris_must_be_valid
    uris = redirect_uris
    valid = uris.is_a?(Array) && uris.size.between?(1, MAX_REDIRECT_URIS) &&
      uris.all? { |uri| self.class.valid_redirect_uri?(uri) }
    errors.add(:redirect_uris, :invalid) unless valid
  end
end
