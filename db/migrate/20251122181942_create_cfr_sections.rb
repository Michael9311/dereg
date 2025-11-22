class CreateCfrSections < ActiveRecord::Migration[8.0]
  def change
    create_table :cfr_sections do |t|
      t.references :cfr_part, null: false, foreign_key: true
      t.string :number, null: false
      t.string :identifier, null: false

      t.timestamps
    end

    add_index :cfr_sections, [:cfr_part_id, :number], unique: true
    add_index :cfr_sections, :identifier
  end
end
