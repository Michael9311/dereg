class CreateTitleDownloadErrors < ActiveRecord::Migration[8.0]
  def change
    create_table :title_download_errors do |t|
      t.string :title
      t.date :snapshot_date
      t.string :error_type
      t.text :error_message
      t.datetime :attempted_at

      t.timestamps
    end

    add_index :title_download_errors, [:title, :snapshot_date]
    add_index :title_download_errors, :error_type
    add_index :title_download_errors, :attempted_at
  end
end
