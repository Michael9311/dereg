class CreateCfrChapterVersions < ActiveRecord::Migration[8.0]
  def change
    create_table :cfr_chapter_versions do |t|
      t.references :cfr_chapter, null: false, foreign_key: true
      t.references :snapshot, null: false, foreign_key: true
      t.string :name
      t.date :valid_from, null: false
      t.date :valid_to

      t.timestamps
    end

    add_index :cfr_chapter_versions, [:cfr_chapter_id, :valid_from, :valid_to]
    add_index :cfr_chapter_versions, :valid_from
    add_index :cfr_chapter_versions, :valid_to
  end
end
