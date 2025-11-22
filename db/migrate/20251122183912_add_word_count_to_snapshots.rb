class AddWordCountToSnapshots < ActiveRecord::Migration[8.0]
  def change
    add_column :snapshots, :word_count, :integer, default: 0, null: false
    add_column :snapshots, :character_count, :integer, default: 0, null: false

    add_index :snapshots, :word_count
  end
end
