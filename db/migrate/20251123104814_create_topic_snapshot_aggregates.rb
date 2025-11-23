class CreateTopicSnapshotAggregates < ActiveRecord::Migration[8.0]
  def change
    create_table :topic_snapshot_aggregates do |t|
      t.references :topic, null: false, foreign_key: true, index: { unique: true }
      t.json :sampled_snapshots

      t.timestamps
    end
  end
end
