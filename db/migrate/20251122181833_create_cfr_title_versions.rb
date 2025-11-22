class CreateCfrTitleVersions < ActiveRecord::Migration[8.0]
  def change
    create_table :cfr_title_versions do |t|
      t.references :cfr_title, null: false, foreign_key: true
      t.references :snapshot, null: false, foreign_key: true
      t.string :name
      t.date :valid_from, null: false
      t.date :valid_to

      t.timestamps
    end

    add_index :cfr_title_versions, [:cfr_title_id, :valid_from, :valid_to]
    add_index :cfr_title_versions, :valid_from
    add_index :cfr_title_versions, :valid_to
  end
end
