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

ActiveRecord::Schema[8.1].define(version: 2026_12_25_000000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "delayed_jobs", id: :serial, force: :cascade do |t|
    t.integer "priority", default: 0
    t.integer "attempts", default: 0
    t.text "handler"
    t.text "last_error"
    t.datetime "run_at", precision: nil
    t.datetime "locked_at", precision: nil
    t.datetime "failed_at", precision: nil
    t.string "locked_by"
    t.string "queue"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.index ["priority", "run_at"], name: "delayed_jobs_priority"
  end

  create_table "domains", id: :serial, force: :cascade do |t|
    t.string "domain"
    t.boolean "ssl"
    t.boolean "http"
  end

  create_table "feeds", id: :serial, force: :cascade do |t|
    t.string "name"
    t.text "url"
    t.datetime "last_fetched", precision: nil
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.integer "status"
    t.integer "group_id"
    t.boolean "pause"
    t.integer "frequency"
    t.boolean "dedupe_permalink", default: true, null: false
    t.boolean "dedupe_entryid", default: true, null: false
    t.datetime "last_attempted_at", precision: nil
    t.index ["url"], name: "index_feeds_on_url", unique: true
  end

  create_table "groups", id: :serial, force: :cascade do |t|
    t.string "name", null: false
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
  end

  create_table "sidenotes", id: :serial, force: :cascade do |t|
    t.integer "story_ids", array: true
    t.string "entry"
    t.timestamptz "created_at", default: -> { "CURRENT_TIMESTAMP" }, null: false
    t.boolean "hidden"
    t.string "entry_hash"
  end

  create_table "stories", id: :serial, force: :cascade do |t|
    t.text "title"
    t.text "permalink"
    t.text "body"
    t.integer "feed_id"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.datetime "published", precision: nil
    t.boolean "is_read"
    t.boolean "keep_unread", default: false
    t.boolean "is_starred", default: false
    t.text "entry_id"
    t.string "notes"
    t.string "tags", array: true
    t.string "categories", array: true
    t.boolean "bulk_read"
    t.integer "crosspost_feed_ids", array: true
    t.string "titlehash"
    t.boolean "reading_list"
    t.string "crosspost_links", array: true
    t.integer "crosspost_domain_ids", array: true
    t.integer "permalink_domain_id"
    t.integer "entry_id_domain_id"
    t.index ["entry_id", "feed_id"], name: "index_stories_on_entry_id_and_feed_id", unique: true
    t.index ["titlehash"], name: "index_stories_on_titlehash"
  end

  create_table "users", id: :serial, force: :cascade do |t|
    t.string "password_digest"
    t.datetime "created_at", precision: nil, null: false
    t.datetime "updated_at", precision: nil, null: false
    t.boolean "setup_complete"
    t.string "api_key"
  end
end
