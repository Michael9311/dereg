class CreateTopicSectionMappings < ActiveRecord::Migration[8.0]
  def change
    create_table :topic_section_mappings do |t|
      t.references :topic, null: false, foreign_key: true
      t.references :cfr_section, null: false, foreign_key: true

      t.timestamps
    end
    add_index :topic_section_mappings, [ :topic_id, :cfr_section_id ], unique: true, name: "index_topic_section_mappings_on_topic_and_section"
  end
end
