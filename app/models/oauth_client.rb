# A client allowed to start the OAuth flow. Either one that registered itself
# (RFC 7591 dynamic registration, `client_id` is random) or one identified by
# the https URL of its Client ID Metadata Document, cached here after a fetch.
# Every client is public: there are no client secrets, so PKCE is what binds
# the authorization code to the client that asked for it.
class OauthClient < ApplicationRecord
  include RedirectUris

  NAME_MAX_LENGTH = 255
  # Clients that haven't been used for this long and hold no grants are deleted.
  UNUSED_TTL = 30.days
  USAGE_TOUCH_INTERVAL = 1.hour

  enum :registration_type, { dynamic: 0, metadata_document: 1 }

  has_many :api_tokens, dependent: :delete_all
  has_many :oauth_authorization_codes, dependent: :delete_all

  validates :client_id, presence: true, uniqueness: true
  validates :name, presence: true, length: { maximum: NAME_MAX_LENGTH }

  scope :stale, -> {
    where.missing(:api_tokens).where("COALESCE(oauth_clients.last_used_at, oauth_clients.created_at) < ?", UNUSED_TTL.ago)
  }

  def self.register!(name:, redirect_uris:)
    create!(client_id: SecureRandom.urlsafe_base64(24), name: name, redirect_uris: redirect_uris, registration_type: :dynamic)
  end

  def touch_usage!
    return if last_used_at&.after?(USAGE_TOUCH_INTERVAL.ago)

    update_columns(last_used_at: Time.current)
  end
end
