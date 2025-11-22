class CreateCfrSectionVersions < ActiveRecord::Migration[8.0]
  def change
    create_table :cfr_section_versions do |t|
      t.references :cfr_section, null: false, foreign_key: true
      t.references :snapshot, null: false, foreign_key: true
      t.string :subject
      t.text :content
      t.date :valid_from, null: false
      t.date :valid_to
      t.boolean :removed, default: false

      t.timestamps
    end

    add_index :cfr_section_versions, [:cfr_section_id, :valid_from, :valid_to]
    add_index :cfr_section_versions, :valid_from
    add_index :cfr_section_versions, :valid_to
    add_index :cfr_section_versions, :removed
  end
end
