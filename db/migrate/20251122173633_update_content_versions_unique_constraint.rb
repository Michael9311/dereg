class UpdateContentVersionsUniqueConstraint < ActiveRecord::Migration[8.0]
  def change
    # Remove the old unique constraint
    remove_index :content_versions, name: "index_content_versions_uniqueness"

    # Add new unique constraint including issue_date
    add_index :content_versions, [ :title, :part, :identifier, :date, :issue_date ],
              unique: true,
              name: "index_content_versions_uniqueness"
  end
end
