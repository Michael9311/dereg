class AddWordCountToCfrSectionVersions < ActiveRecord::Migration[8.0]
  def change
    add_column :cfr_section_versions, :word_count, :integer, default: 0, null: false
    add_column :cfr_section_versions, :character_count, :integer, default: 0, null: false

    add_index :cfr_section_versions, :word_count
  end
end
