class CreateCfrChapters < ActiveRecord::Migration[8.0]
  def change
    create_table :cfr_chapters do |t|
      t.references :cfr_title, null: false, foreign_key: true
      t.string :number, null: false

      t.timestamps
    end

    add_index :cfr_chapters, [:cfr_title_id, :number], unique: true
  end
end
