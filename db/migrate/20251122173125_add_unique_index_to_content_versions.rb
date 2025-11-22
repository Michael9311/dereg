class AddUniqueIndexToContentVersions < ActiveRecord::Migration[8.0]
  def change
    add_index :content_versions, [ :title, :part, :identifier, :date ],
              unique: true,
              name: "index_content_versions_uniqueness"
  end
end
