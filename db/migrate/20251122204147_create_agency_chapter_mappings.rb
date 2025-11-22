class CreateAgencyChapterMappings < ActiveRecord::Migration[8.0]
  def change
    create_table :agency_chapter_mappings do |t|
      t.references :agency, null: false, foreign_key: true
      t.references :cfr_chapter, null: false, foreign_key: true

      t.timestamps
    end

    add_index :agency_chapter_mappings, [:agency_id, :cfr_chapter_id], unique: true, name: "index_agency_chapter_mappings_on_agency_and_chapter"
  end
end
