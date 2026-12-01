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

ActiveRecord::Schema[8.1].define(version: 2026_12_01_140003) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "action_text_rich_texts", force: :cascade do |t|
    t.string "name", null: false
    t.text "body"
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["record_type", "record_id", "name"], name: "index_action_text_rich_texts_uniqueness", unique: true
  end

  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "campaign_locations", force: :cascade do |t|
    t.bigint "campaign_id", null: false
    t.string "place"
    t.decimal "lat", precision: 9, scale: 6, null: false
    t.decimal "lng", precision: 9, scale: 6, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["campaign_id"], name: "index_campaign_locations_on_campaign_id"
  end

  create_table "campaigns", force: :cascade do |t|
    t.string "name", null: false
    t.string "name_en"
    t.string "locality"
    t.string "province"
    t.decimal "lat", precision: 9, scale: 6
    t.decimal "lng", precision: 9, scale: 6
    t.date "date"
    t.integer "days"
    t.text "description"
    t.text "description_en"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "year_start"
    t.integer "year_end"
    t.boolean "coords_estimated", default: false, null: false
    t.index ["date"], name: "index_campaigns_on_date"
    t.index ["year_start"], name: "index_campaigns_on_year_start"
  end

  create_table "cover_photos", force: :cascade do |t|
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "members", force: :cascade do |t|
    t.string "name", null: false
    t.string "rank"
    t.string "rank_en"
    t.text "focus"
    t.text "focus_en"
    t.text "bio"
    t.text "bio_en"
    t.string "email"
    t.string "conicet_url"
    t.string "researchgate_url"
    t.integer "position", default: 0, null: false
    t.string "sede"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "bicyt_id"
    t.index ["bicyt_id"], name: "index_members_on_bicyt_id", unique: true
    t.index ["position"], name: "index_members_on_position"
  end

  create_table "outreach_items", force: :cascade do |t|
    t.string "title", null: false
    t.string "title_en"
    t.string "kind", default: "video", null: false
    t.string "url"
    t.string "youtube_id"
    t.integer "position", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "authors"
    t.index ["kind"], name: "index_outreach_items_on_kind"
    t.index ["position"], name: "index_outreach_items_on_position"
  end

  create_table "posts", force: :cascade do |t|
    t.string "title", null: false
    t.string "title_en"
    t.string "slug", null: false
    t.string "kind", default: "divulgacion", null: false
    t.datetime "published_at"
    t.text "excerpt"
    t.text "excerpt_en"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["kind"], name: "index_posts_on_kind"
    t.index ["published_at"], name: "index_posts_on_published_at"
    t.index ["slug"], name: "index_posts_on_slug", unique: true
  end

  create_table "projects", force: :cascade do |t|
    t.string "title", null: false
    t.string "title_en"
    t.string "funder", default: "otros", null: false
    t.integer "year_start"
    t.integer "year_end"
    t.text "description"
    t.text "description_en"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["funder"], name: "index_projects_on_funder"
    t.index ["year_start"], name: "index_projects_on_year_start"
  end

  create_table "publication_candidates", force: :cascade do |t|
    t.integer "bicyt_id", null: false
    t.bigint "member_id"
    t.bigint "publication_id"
    t.string "status", default: "pending", null: false
    t.string "title", null: false
    t.string "authors"
    t.integer "year"
    t.integer "month"
    t.string "journal"
    t.string "publisher"
    t.string "handle"
    t.string "doi"
    t.string "pdf_url"
    t.datetime "enriched_at"
    t.string "enrich_error"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["bicyt_id"], name: "index_publication_candidates_on_bicyt_id", unique: true
    t.index ["member_id"], name: "index_publication_candidates_on_member_id"
    t.index ["publication_id"], name: "index_publication_candidates_on_publication_id"
    t.index ["status"], name: "index_publication_candidates_on_status"
  end

  create_table "publications", force: :cascade do |t|
    t.string "title", null: false
    t.string "title_en"
    t.string "authors"
    t.integer "year"
    t.string "journal"
    t.string "doi"
    t.string "kind", default: "cientifica", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "bicyt_id"
    t.string "source", default: "manual", null: false
    t.string "pdf_url"
    t.index ["bicyt_id"], name: "index_publications_on_bicyt_id", unique: true
    t.index ["doi"], name: "index_publications_on_doi", unique: true
    t.index ["kind"], name: "index_publications_on_kind"
    t.index ["year"], name: "index_publications_on_year"
  end

  create_table "sessions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "sync_runs", force: :cascade do |t|
    t.string "status", default: "running", null: false
    t.datetime "started_at", null: false
    t.datetime "finished_at"
    t.integer "found_count", default: 0, null: false
    t.jsonb "counts", default: {}, null: false
    t.text "error"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["status", "finished_at"], name: "index_sync_runs_on_status_and_finished_at"
  end

  create_table "users", force: :cascade do |t|
    t.string "name", null: false
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "campaign_locations", "campaigns"
  add_foreign_key "publication_candidates", "members", on_delete: :nullify
  add_foreign_key "publication_candidates", "publications", on_delete: :nullify
  add_foreign_key "sessions", "users"
end
