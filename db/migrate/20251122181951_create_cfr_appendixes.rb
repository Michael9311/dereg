class CreateCfrAppendixes < ActiveRecord::Migration[8.0]
  def change
    create_table :cfr_appendixes do |t|
      t.references :cfr_part, null: false, foreign_key: true
      t.string :letter, null: false

      t.timestamps
    end

    add_index :cfr_appendixes, [:cfr_part_id, :letter], unique: true
  end
end
