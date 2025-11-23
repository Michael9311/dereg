class CreateTopicSnapshots < ActiveRecord::Migration[8.0]
  def change
    create_table :topic_snapshots do |t|
      t.references :topic, null: false, foreign_key: true
      t.date :snapshot_date
      t.integer :word_count, default: 0
      t.integer :character_count, default: 0
      t.integer :word_count_delta_from_previous
      t.integer :word_count_delta_from_first
      t.integer :character_count_delta_from_previous
      t.integer :character_count_delta_from_first

      t.timestamps
    end
    add_index :topic_snapshots, [ :topic_id, :snapshot_date ], unique: true
    add_index :topic_snapshots, :snapshot_date
    add_index :topic_snapshots, :word_count
  end
end
