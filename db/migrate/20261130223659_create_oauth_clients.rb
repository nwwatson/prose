class CreateOauthClients < ActiveRecord::Migration[8.1]
  def change
    create_table :oauth_clients do |t|
      # A random id for dynamically registered clients, or the https URL of a
      # Client ID Metadata Document.
      t.string :client_id, null: false
      t.string :name, null: false
      t.json :redirect_uris, null: false, default: []
      t.integer :registration_type, null: false, default: 0
      t.datetime :metadata_fetched_at
      t.datetime :last_used_at
      t.timestamps
    end
    add_index :oauth_clients, :client_id, unique: true
  end
end
