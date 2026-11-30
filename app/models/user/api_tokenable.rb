module User::ApiTokenable
  extend ActiveSupport::Concern

  included do
    # Codes go first: they reference the user, and a redeemed one its grant.
    has_many :oauth_authorization_codes, dependent: :delete_all
    has_many :api_tokens, dependent: :destroy
  end

  def generate_api_token!(name:)
    ApiToken.generate_for(self, name: name)
  end
end
