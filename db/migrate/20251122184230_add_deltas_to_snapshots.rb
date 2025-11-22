class AddDeltasToSnapshots < ActiveRecord::Migration[8.0]
  def change
    add_column :snapshots, :word_count_delta_from_previous, :integer, default: 0
    add_column :snapshots, :word_count_delta_from_first, :integer, default: 0
    add_column :snapshots, :character_count_delta_from_previous, :integer, default: 0
    add_column :snapshots, :character_count_delta_from_first, :integer, default: 0

    add_index :snapshots, :word_count_delta_from_previous
    add_index :snapshots, :word_count_delta_from_first
  end
end
