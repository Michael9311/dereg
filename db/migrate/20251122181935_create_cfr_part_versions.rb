class CreateCfrPartVersions < ActiveRecord::Migration[8.0]
  def change
    create_table :cfr_part_versions do |t|
      t.references :cfr_part, null: false, foreign_key: true
      t.references :snapshot, null: false, foreign_key: true
      t.string :name
      t.date :valid_from, null: false
      t.date :valid_to

      t.timestamps
    end

    add_index :cfr_part_versions, [:cfr_part_id, :valid_from, :valid_to]
    add_index :cfr_part_versions, :valid_from
    add_index :cfr_part_versions, :valid_to
  end
end
