module Subscriber::Authenticatable
  extend ActiveSupport::Concern

  TOKEN_EXPIRY = 15.minutes

  included do
    # Emailed sign-in links are signed. The `auth_token` column only holds the
    # value that makes a link single-use, so reading it isn't enough to sign in.
    generates_token_for(:sign_in, expires_in: TOKEN_EXPIRY) { auth_token }
  end

  class_methods do
    def find_by_sign_in_token(token)
      find_by_token_for(:sign_in, token)
    end
  end

  # Starts a new sign-in without saving, so a new subscriber is written once.
  def assign_auth_token
    assign_attributes(
      auth_token: SecureRandom.urlsafe_base64(32),
      auth_token_sent_at: Time.current
    )
  end

  def generate_auth_token!
    assign_auth_token
    save!
    sign_in_token
  end

  def sign_in_token
    generate_token_for(:sign_in)
  end

  # Signs the subscriber in with an emailed +token+, which then stops working.
  def consume_sign_in_token!(token)
    return false unless self.class.find_by_sign_in_token(token) == self
    return false if auth_token_expired?

    update!(auth_token: nil, auth_token_sent_at: nil)
    confirm!
    true
  end

  def auth_token_expired?
    auth_token_sent_at.blank? || auth_token_sent_at < TOKEN_EXPIRY.ago
  end
end
