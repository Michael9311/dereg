class CreateAgencySnapshots < ActiveRecord::Migration[8.0]
  def change
    create_table :agency_snapshots do |t|
      t.references :agency, null: false, foreign_key: true
      t.date :snapshot_date, null: false
      t.integer :word_count, default: 0, null: false
      t.integer :character_count, default: 0, null: false
      t.integer :word_count_delta_from_previous, default: 0
      t.integer :word_count_delta_from_first, default: 0
      t.integer :character_count_delta_from_previous, default: 0
      t.integer :character_count_delta_from_first, default: 0

      t.timestamps
    end

    add_index :agency_snapshots, [:agency_id, :snapshot_date], unique: true
    add_index :agency_snapshots, :snapshot_date
    add_index :agency_snapshots, :word_count
  end
end
