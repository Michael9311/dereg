class RecreateCfrSectionSubjectsFtsWithRails8Api < ActiveRecord::Migration[8.0]
  def up
    # Drop old broken FTS table (created with execute)
    execute "DROP TABLE IF EXISTS cfr_section_subjects_fts"

    # Create using Rails 8's native virtual table support
    # Use only 'subject' column - we'll store section_id in rowid
    # UNINDEXED columns don't work in FTS5, so we remove them
    create_virtual_table :cfr_section_subjects_fts, :fts5,
      ["subject", "tokenize='porter unicode61'"]
  end

  def down
    drop_virtual_table :cfr_section_subjects_fts
  end
end
