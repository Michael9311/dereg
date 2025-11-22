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

ActiveRecord::Schema[8.0].define(version: 2025_11_22_180356) do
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
    t.index ["content_hash"], name: "index_snapshots_on_content_hash"
    t.index ["snapshot_date"], name: "index_snapshots_on_snapshot_date"
    t.index ["title", "snapshot_date", "part"], name: "index_snapshots_uniqueness", unique: true
    t.index ["title"], name: "index_snapshots_on_title"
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
end
