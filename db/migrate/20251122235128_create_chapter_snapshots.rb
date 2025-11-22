class CreateChapterSnapshots < ActiveRecord::Migration[8.0]
  def change
    create_table :chapter_snapshots do |t|
      t.string :title
      t.date :snapshot_date
      t.string :chapter
      t.text :xml_content
      t.integer :size_bytes
      t.string :source_url
      t.datetime :fetched_at

      t.timestamps
    end

    add_index :chapter_snapshots, [:title, :snapshot_date, :chapter], unique: true, name: "index_chapter_snapshots_on_title_date_chapter"
    add_index :chapter_snapshots, :title
    add_index :chapter_snapshots, :snapshot_date
  end
end
