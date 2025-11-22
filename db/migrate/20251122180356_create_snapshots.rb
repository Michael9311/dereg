class CreateSnapshots < ActiveRecord::Migration[8.0]
  def change
    create_table :snapshots do |t|
      t.string :title, null: false
      t.date :snapshot_date, null: false
      t.string :part
      t.text :xml_content
      t.string :content_hash
      t.integer :size_bytes
      t.string :source_url
      t.datetime :fetched_at

      t.timestamps
    end

    add_index :snapshots, [:title, :snapshot_date, :part],
              unique: true,
              name: "index_snapshots_uniqueness"
    add_index :snapshots, :snapshot_date
    add_index :snapshots, :content_hash
    add_index :snapshots, :title
  end
end
