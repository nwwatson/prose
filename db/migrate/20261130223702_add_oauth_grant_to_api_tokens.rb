class AddOauthGrantToApiTokens < ActiveRecord::Migration[8.1]
  def change
    add_reference :api_tokens, :oauth_client, foreign_key: true
    add_column :api_tokens, :expires_at, :datetime
    add_column :api_tokens, :refresh_token_digest, :string
    add_column :api_tokens, :refresh_token_expires_at, :datetime
    add_column :api_tokens, :resource, :string
    add_index :api_tokens, :refresh_token_digest, unique: true
  end
end
