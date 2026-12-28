class CreateOauthAuthorizationCodes < ActiveRecord::Migration[8.1]
  def change
    create_table :oauth_authorization_codes do |t|
      t.references :oauth_client, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.string :code_digest, null: false
      t.string :redirect_uri, null: false
      t.string :code_challenge, null: false
      t.string :resource
      t.datetime :expires_at, null: false
      t.datetime :used_at
      # The grant issued when the code was redeemed, revoked if the code is replayed.
      t.references :api_token, foreign_key: { on_delete: :nullify }
      t.timestamps
    end
    add_index :oauth_authorization_codes, :code_digest, unique: true
    add_index :oauth_authorization_codes, :expires_at
  end
end
