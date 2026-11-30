# A single-use authorization code, handed to the client's redirect URI after the
# user allows access and exchanged at the token endpoint. Only the digest is
# stored. The row is kept after use so a replayed code can revoke the grant it
# produced, as OAuth 2.1 asks.
class OauthAuthorizationCode < ApplicationRecord
  LIFETIME = 10.minutes
  # How long used and expired codes are kept to recognize a replay.
  RETENTION = 1.day

  belongs_to :oauth_client
  belongs_to :user
  belongs_to :api_token, optional: true

  validates :code_digest, presence: true, uniqueness: true
  validates :redirect_uri, :code_challenge, :expires_at, presence: true

  scope :purgeable, -> { where(expires_at: ...RETENTION.ago) }

  # Returns [record, raw_code].
  def self.issue!(client:, user:, redirect_uri:, code_challenge:, resource:)
    raw_code = SecureRandom.urlsafe_base64(32)
    record = create!(
      oauth_client: client, user: user, redirect_uri: redirect_uri, code_challenge: code_challenge,
      resource: resource, code_digest: ApiToken.digest(raw_code), expires_at: LIFETIME.from_now
    )
    [ record, raw_code ]
  end

  def self.find_by_raw_code(raw_code)
    return nil unless raw_code.is_a?(String) && raw_code.present?

    find_by(code_digest: ApiToken.digest(raw_code))
  end

  def expired?
    expires_at.past?
  end

  def used?
    used_at.present?
  end

  # Marks the code used. Of two concurrent redemptions only one gets true.
  def claim!
    self.class.where(id: id, used_at: nil).update_all(used_at: Time.current) == 1
  end
end
