class AddContentHashToAgencySnapshots < ActiveRecord::Migration[8.0]
  def change
    add_column :agency_snapshots, :content_hash, :string
    add_index :agency_snapshots, :content_hash
  end
end
