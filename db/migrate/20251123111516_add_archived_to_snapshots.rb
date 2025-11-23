class AddArchivedToSnapshots < ActiveRecord::Migration[8.0]
  def change
    add_column :snapshots, :archived, :boolean, default: false, null: false
    add_index :snapshots, :archived
  end
end
