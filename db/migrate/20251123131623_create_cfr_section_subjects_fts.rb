class CreateCfrSectionSubjectsFts < ActiveRecord::Migration[8.0]
  def up
    # Create FTS5 virtual table for full-text search on section subjects
    # UNINDEXED columns are stored but not indexed (faster, used for display/joins)
    execute <<-SQL
      CREATE VIRTUAL TABLE cfr_section_subjects_fts USING fts5(
        section_id UNINDEXED,
        identifier UNINDEXED,
        subject,
        tokenize = 'porter unicode61'
      )
    SQL
  end

  def down
    execute "DROP TABLE IF EXISTS cfr_section_subjects_fts"
  end
end
