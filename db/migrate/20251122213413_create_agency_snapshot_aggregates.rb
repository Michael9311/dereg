class CreateAgencySnapshotAggregates < ActiveRecord::Migration[8.0]
  def change
    create_table :agency_snapshot_aggregates do |t|
      t.references :agency, null: false, foreign_key: true, index: { unique: true }
      t.json :sampled_snapshots

      t.timestamps
    end
  end
end
