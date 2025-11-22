class CreateCfrParts < ActiveRecord::Migration[8.0]
  def change
    create_table :cfr_parts do |t|
      t.references :cfr_chapter, null: false, foreign_key: true
      t.string :number, null: false

      t.timestamps
    end

    add_index :cfr_parts, [:cfr_chapter_id, :number], unique: true
  end
end
