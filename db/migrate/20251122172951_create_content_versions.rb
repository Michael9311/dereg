class CreateContentVersions < ActiveRecord::Migration[8.0]
  def change
    create_table :content_versions do |t|
      t.date :date
      t.date :amendment_date
      t.date :issue_date
      t.string :identifier
      t.string :name
      t.string :part
      t.string :subpart
      t.string :title
      t.string :version_type
      t.boolean :substantive
      t.boolean :removed

      t.timestamps
    end

    add_index :content_versions, :title
    add_index :content_versions, :part
    add_index :content_versions, :date
    add_index :content_versions, [ :title, :part, :identifier ], name: "index_content_versions_on_title_part_identifier"
  end
end
