# An ApiToken issued through OAuth (a claude.ai connector, for example) rather
# than created by hand. One row is one grant: it holds a short-lived access
# token and a refresh token, and a refresh rotates both digests in place, so the
# admin token list shows one row per connected client and revoking that row
# ends the grant.
module ApiToken::OauthGrant
  extend ActiveSupport::Concern

  ACCESS_TOKEN_LIFETIME = 1.hour
  REFRESH_TOKEN_LIFETIME = 30.days
  REFRESH_TOKEN_PREFIX = "prose_rt_"

  Credentials = Data.define(:access_token, :refresh_token, :expires_in)

  included do
    belongs_to :oauth_client, optional: true

    scope :oauth, -> { where.not(oauth_client_id: nil) }
    # Grants nothing can use again: refresh token expired, or revoked a while ago.
    scope :dead_oauth_grants, ->(revoked_before:) {
      oauth.where(refresh_token_expires_at: ...Time.current).or(oauth.where(revoked_at: ...revoked_before))
    }
  end

  class_methods do
    # Creates the grant and returns [record, Credentials].
    def issue_oauth_grant!(user:, client:, resource:)
      access_token, refresh_token = generate_raw_token, generate_refresh_token
      record = create!(
        user: user,
        oauth_client: client,
        name: client.name,
        resource: resource,
        **oauth_token_columns(access_token, refresh_token)
      )
      [ record, oauth_credentials(access_token, refresh_token) ]
    end

    def find_by_refresh_token(raw_token)
      return nil unless raw_token.present?

      oauth.active.where(refresh_token_expires_at: Time.current..).find_by(refresh_token_digest: digest(raw_token))
    end

    def generate_refresh_token
      REFRESH_TOKEN_PREFIX + SecureRandom.hex(32)
    end

    def oauth_token_columns(access_token, refresh_token)
      {
        token_digest: digest(access_token),
        token_prefix: access_token.first(12),
        expires_at: ACCESS_TOKEN_LIFETIME.from_now,
        refresh_token_digest: digest(refresh_token),
        refresh_token_expires_at: REFRESH_TOKEN_LIFETIME.from_now
      }
    end

    def oauth_credentials(access_token, refresh_token)
      Credentials.new(access_token:, refresh_token:, expires_in: ACCESS_TOKEN_LIFETIME.to_i)
    end
  end

  def oauth?
    oauth_client_id.present?
  end

  # An OAuth grant whose refresh token has run out; personal tokens never expire.
  def expired?
    oauth? && refresh_token_expires_at.present? && refresh_token_expires_at.past?
  end

  # Swaps in a new access and refresh token, but only while `refresh_token` is
  # still the current one: of two concurrent refreshes, one wins and the other
  # gets nil. Returns Credentials or nil.
  def rotate_oauth_tokens!(refresh_token)
    access_token, new_refresh_token = self.class.generate_raw_token, self.class.generate_refresh_token
    columns = self.class.oauth_token_columns(access_token, new_refresh_token).merge(updated_at: Time.current)
    claimed = self.class.active.where(id: id, refresh_token_digest: self.class.digest(refresh_token)).update_all(columns)
    return nil unless claimed == 1

    self.class.oauth_credentials(access_token, new_refresh_token)
  end
end
