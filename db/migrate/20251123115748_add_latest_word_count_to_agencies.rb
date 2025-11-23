class AddLatestWordCountToAgencies < ActiveRecord::Migration[8.0]
  def change
    add_column :agencies, :latest_word_count, :integer, default: 0
    add_index :agencies, :latest_word_count
  end
end
