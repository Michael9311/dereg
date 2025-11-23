# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.0].define(version: 2025_11_23_143326) do
  create_table "agencies", force: :cascade do |t|
    t.string "slug", null: false
    t.string "name", null: false
    t.string "short_name"
    t.string "display_name"
    t.string "sortable_name"
    t.integer "parent_agency_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "latest_word_count", default: 0
    t.decimal "word_count_growth_1_year", precision: 5, scale: 2
    t.decimal "word_count_growth_5_year", precision: 5, scale: 2
    t.index ["latest_word_count"], name: "index_agencies_on_latest_word_count"
    t.index ["parent_agency_id"], name: "index_agencies_on_parent_agency_id"
    t.index ["slug"], name: "index_agencies_on_slug", unique: true
    t.index ["word_count_growth_1_year"], name: "index_agencies_on_word_count_growth_1_year"
    t.index ["word_count_growth_5_year"], name: "index_agencies_on_word_count_growth_5_year"
  end

  create_table "agency_chapter_mappings", force: :cascade do |t|
    t.integer "agency_id", null: false
    t.integer "cfr_chapter_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["agency_id", "cfr_chapter_id"], name: "index_agency_chapter_mappings_on_agency_and_chapter", unique: true
    t.index ["agency_id"], name: "index_agency_chapter_mappings_on_agency_id"
    t.index ["cfr_chapter_id"], name: "index_agency_chapter_mappings_on_cfr_chapter_id"
  end

  create_table "agency_snapshot_aggregates", force: :cascade do |t|
    t.integer "agency_id", null: false
    t.json "sampled_snapshots"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["agency_id"], name: "index_agency_snapshot_aggregates_on_agency_id", unique: true
  end

  create_table "agency_snapshots", force: :cascade do |t|
    t.integer "agency_id", null: false
    t.date "snapshot_date", null: false
    t.integer "word_count", default: 0, null: false
    t.integer "character_count", default: 0, null: false
    t.integer "word_count_delta_from_previous", default: 0
    t.integer "word_count_delta_from_first", default: 0
    t.integer "character_count_delta_from_previous", default: 0
    t.integer "character_count_delta_from_first", default: 0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "content_hash"
    t.index ["agency_id", "snapshot_date"], name: "index_agency_snapshots_on_agency_id_and_snapshot_date", unique: true
    t.index ["agency_id"], name: "index_agency_snapshots_on_agency_id"
    t.index ["content_hash"], name: "index_agency_snapshots_on_content_hash"
    t.index ["snapshot_date"], name: "index_agency_snapshots_on_snapshot_date"
    t.index ["word_count"], name: "index_agency_snapshots_on_word_count"
  end

  create_table "cfr_appendix_versions", force: :cascade do |t|
    t.integer "cfr_appendix_id", null: false
    t.integer "snapshot_id", null: false
    t.string "name"
    t.text "content"
    t.date "valid_from", null: false
    t.date "valid_to"
    t.boolean "removed", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["cfr_appendix_id", "valid_from", "valid_to"], name: "idx_on_cfr_appendix_id_valid_from_valid_to_ade4309d12"
    t.index ["cfr_appendix_id"], name: "index_cfr_appendix_versions_on_cfr_appendix_id"
    t.index ["removed"], name: "index_cfr_appendix_versions_on_removed"
    t.index ["snapshot_id"], name: "index_cfr_appendix_versions_on_snapshot_id"
    t.index ["valid_from"], name: "index_cfr_appendix_versions_on_valid_from"
    t.index ["valid_to"], name: "index_cfr_appendix_versions_on_valid_to"
  end

  create_table "cfr_appendixes", force: :cascade do |t|
    t.integer "cfr_part_id", null: false
    t.string "letter", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["cfr_part_id", "letter"], name: "index_cfr_appendixes_on_cfr_part_id_and_letter", unique: true
    t.index ["cfr_part_id"], name: "index_cfr_appendixes_on_cfr_part_id"
  end

  create_table "cfr_chapter_versions", force: :cascade do |t|
    t.integer "cfr_chapter_id", null: false
    t.integer "snapshot_id", null: false
    t.string "name"
    t.date "valid_from", null: false
    t.date "valid_to"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["cfr_chapter_id", "valid_from", "valid_to"], name: "idx_on_cfr_chapter_id_valid_from_valid_to_a244d2d327"
    t.index ["cfr_chapter_id"], name: "index_cfr_chapter_versions_on_cfr_chapter_id"
    t.index ["snapshot_id"], name: "index_cfr_chapter_versions_on_snapshot_id"
    t.index ["valid_from"], name: "index_cfr_chapter_versions_on_valid_from"
    t.index ["valid_to"], name: "index_cfr_chapter_versions_on_valid_to"
  end

  create_table "cfr_chapters", force: :cascade do |t|
    t.integer "cfr_title_id", null: false
    t.string "number", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["cfr_title_id", "number"], name: "index_cfr_chapters_on_cfr_title_id_and_number", unique: true
    t.index ["cfr_title_id"], name: "index_cfr_chapters_on_cfr_title_id"
  end

  create_table "cfr_part_versions", force: :cascade do |t|
    t.integer "cfr_part_id", null: false
    t.integer "snapshot_id", null: false
    t.string "name"
    t.date "valid_from", null: false
    t.date "valid_to"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["cfr_part_id", "valid_from", "valid_to"], name: "idx_on_cfr_part_id_valid_from_valid_to_27fd4c1ee5"
    t.index ["cfr_part_id"], name: "index_cfr_part_versions_on_cfr_part_id"
    t.index ["snapshot_id"], name: "index_cfr_part_versions_on_snapshot_id"
    t.index ["valid_from"], name: "index_cfr_part_versions_on_valid_from"
    t.index ["valid_to"], name: "index_cfr_part_versions_on_valid_to"
  end

  create_table "cfr_parts", force: :cascade do |t|
    t.integer "cfr_chapter_id", null: false
    t.string "number", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["cfr_chapter_id", "number"], name: "index_cfr_parts_on_cfr_chapter_id_and_number", unique: true
    t.index ["cfr_chapter_id"], name: "index_cfr_parts_on_cfr_chapter_id"
  end

  create_table "cfr_section_versions", force: :cascade do |t|
    t.integer "cfr_section_id", null: false
    t.integer "snapshot_id", null: false
    t.string "subject"
    t.text "content"
    t.date "valid_from", null: false
    t.date "valid_to"
    t.boolean "removed", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "word_count", default: 0, null: false
    t.integer "character_count", default: 0, null: false
    t.index ["cfr_section_id", "valid_from", "valid_to"], name: "idx_on_cfr_section_id_valid_from_valid_to_5427a1f55b"
    t.index ["cfr_section_id"], name: "index_cfr_section_versions_on_cfr_section_id"
    t.index ["removed"], name: "index_cfr_section_versions_on_removed"
    t.index ["snapshot_id"], name: "index_cfr_section_versions_on_snapshot_id"
    t.index ["valid_from"], name: "index_cfr_section_versions_on_valid_from"
    t.index ["valid_to"], name: "index_cfr_section_versions_on_valid_to"
    t.index ["word_count"], name: "index_cfr_section_versions_on_word_count"
  end

  create_table "cfr_sections", force: :cascade do |t|
    t.integer "cfr_part_id", null: false
    t.string "number", null: false
    t.string "identifier", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["cfr_part_id", "number"], name: "index_cfr_sections_on_cfr_part_id_and_number", unique: true
    t.index ["cfr_part_id"], name: "index_cfr_sections_on_cfr_part_id"
    t.index ["identifier"], name: "index_cfr_sections_on_identifier"
  end

  create_table "cfr_title_versions", force: :cascade do |t|
    t.integer "cfr_title_id", null: false
    t.integer "snapshot_id", null: false
    t.string "name"
    t.date "valid_from", null: false
    t.date "valid_to"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["cfr_title_id", "valid_from", "valid_to"], name: "idx_on_cfr_title_id_valid_from_valid_to_74c9725ee0"
    t.index ["cfr_title_id"], name: "index_cfr_title_versions_on_cfr_title_id"
    t.index ["snapshot_id"], name: "index_cfr_title_versions_on_snapshot_id"
    t.index ["valid_from"], name: "index_cfr_title_versions_on_valid_from"
    t.index ["valid_to"], name: "index_cfr_title_versions_on_valid_to"
  end

  create_table "cfr_titles", force: :cascade do |t|
    t.string "number", null: false
    t.string "name"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["number"], name: "index_cfr_titles_on_number", unique: true
  end

  create_table "chapter_snapshots", force: :cascade do |t|
    t.string "title"
    t.date "snapshot_date"
    t.string "chapter"
    t.text "xml_content"
    t.integer "size_bytes"
    t.string "source_url"
    t.datetime "fetched_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["snapshot_date"], name: "index_chapter_snapshots_on_snapshot_date"
    t.index ["title", "snapshot_date", "chapter"], name: "index_chapter_snapshots_on_title_date_chapter", unique: true
    t.index ["title"], name: "index_chapter_snapshots_on_title"
  end

  create_table "content_versions", force: :cascade do |t|
    t.date "date"
    t.date "amendment_date"
    t.date "issue_date"
    t.string "identifier"
    t.string "name"
    t.string "part"
    t.string "subpart"
    t.string "title"
    t.string "version_type"
    t.boolean "substantive"
    t.boolean "removed"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["date"], name: "index_content_versions_on_date"
    t.index ["part"], name: "index_content_versions_on_part"
    t.index ["title", "part", "identifier", "date", "issue_date"], name: "index_content_versions_uniqueness", unique: true
    t.index ["title", "part", "identifier"], name: "index_content_versions_on_title_part_identifier"
    t.index ["title"], name: "index_content_versions_on_title"
  end

  create_table "snapshots", force: :cascade do |t|
    t.string "title", null: false
    t.date "snapshot_date", null: false
    t.string "part"
    t.text "xml_content"
    t.string "content_hash"
    t.integer "size_bytes"
    t.string "source_url"
    t.datetime "fetched_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "word_count", default: 0, null: false
    t.integer "character_count", default: 0, null: false
    t.integer "word_count_delta_from_previous", default: 0
    t.integer "word_count_delta_from_first", default: 0
    t.integer "character_count_delta_from_previous", default: 0
    t.integer "character_count_delta_from_first", default: 0
    t.boolean "archived", default: false, null: false
    t.index ["archived"], name: "index_snapshots_on_archived"
    t.index ["content_hash"], name: "index_snapshots_on_content_hash"
    t.index ["snapshot_date"], name: "index_snapshots_on_snapshot_date"
    t.index ["title", "snapshot_date", "part"], name: "index_snapshots_uniqueness", unique: true
    t.index ["title"], name: "index_snapshots_on_title"
    t.index ["word_count"], name: "index_snapshots_on_word_count"
    t.index ["word_count_delta_from_first"], name: "index_snapshots_on_word_count_delta_from_first"
    t.index ["word_count_delta_from_previous"], name: "index_snapshots_on_word_count_delta_from_previous"
  end

  create_table "title_download_errors", force: :cascade do |t|
    t.string "title"
    t.date "snapshot_date"
    t.string "error_type"
    t.text "error_message"
    t.datetime "attempted_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["attempted_at"], name: "index_title_download_errors_on_attempted_at"
    t.index ["error_type"], name: "index_title_download_errors_on_error_type"
    t.index ["title", "snapshot_date"], name: "index_title_download_errors_on_title_and_snapshot_date"
  end

  create_table "titles", force: :cascade do |t|
    t.integer "number", null: false
    t.string "name"
    t.date "latest_amended_on"
    t.date "latest_issue_date"
    t.date "up_to_date_as_of"
    t.boolean "reserved", default: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["number"], name: "index_titles_on_number", unique: true
  end

  create_table "topic_section_mappings", force: :cascade do |t|
    t.integer "topic_id", null: false
    t.integer "cfr_section_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["cfr_section_id"], name: "index_topic_section_mappings_on_cfr_section_id"
    t.index ["topic_id", "cfr_section_id"], name: "index_topic_section_mappings_on_topic_and_section", unique: true
    t.index ["topic_id"], name: "index_topic_section_mappings_on_topic_id"
  end

  create_table "topic_snapshot_aggregates", force: :cascade do |t|
    t.integer "topic_id", null: false
    t.json "sampled_snapshots"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["topic_id"], name: "index_topic_snapshot_aggregates_on_topic_id", unique: true
  end

  create_table "topic_snapshots", force: :cascade do |t|
    t.integer "topic_id", null: false
    t.date "snapshot_date"
    t.integer "word_count", default: 0
    t.integer "character_count", default: 0
    t.integer "word_count_delta_from_previous"
    t.integer "word_count_delta_from_first"
    t.integer "character_count_delta_from_previous"
    t.integer "character_count_delta_from_first"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["snapshot_date"], name: "index_topic_snapshots_on_snapshot_date"
    t.index ["topic_id", "snapshot_date"], name: "index_topic_snapshots_on_topic_id_and_snapshot_date", unique: true
    t.index ["topic_id"], name: "index_topic_snapshots_on_topic_id"
    t.index ["word_count"], name: "index_topic_snapshots_on_word_count"
  end

  create_table "topics", force: :cascade do |t|
    t.string "name"
    t.string "slug"
    t.text "description"
    t.text "keyword_pattern"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["slug"], name: "index_topics_on_slug", unique: true
  end

  add_foreign_key "agencies", "agencies", column: "parent_agency_id"
  add_foreign_key "agency_chapter_mappings", "agencies"
  add_foreign_key "agency_chapter_mappings", "cfr_chapters"
  add_foreign_key "agency_snapshot_aggregates", "agencies"
  add_foreign_key "agency_snapshots", "agencies"
  add_foreign_key "cfr_appendix_versions", "cfr_appendixes"
  add_foreign_key "cfr_appendix_versions", "snapshots"
  add_foreign_key "cfr_appendixes", "cfr_parts"
  add_foreign_key "cfr_chapter_versions", "cfr_chapters"
  add_foreign_key "cfr_chapter_versions", "snapshots"
  add_foreign_key "cfr_chapters", "cfr_titles"
  add_foreign_key "cfr_part_versions", "cfr_parts"
  add_foreign_key "cfr_part_versions", "snapshots"
  add_foreign_key "cfr_parts", "cfr_chapters"
  add_foreign_key "cfr_section_versions", "cfr_sections"
  add_foreign_key "cfr_section_versions", "snapshots"
  add_foreign_key "cfr_sections", "cfr_parts"
  add_foreign_key "cfr_title_versions", "cfr_titles"
  add_foreign_key "cfr_title_versions", "snapshots"
  add_foreign_key "topic_section_mappings", "cfr_sections"
  add_foreign_key "topic_section_mappings", "topics"
  add_foreign_key "topic_snapshot_aggregates", "topics"
  add_foreign_key "topic_snapshots", "topics"

  # Virtual tables defined in this database.
  # Note that virtual tables may not work with other database engines. Be careful if changing database.
  create_virtual_table "cfr_section_subjects_fts", "fts5", ["subject", "tokenize='porter unicode61'"]
end
