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

ActiveRecord::Schema[8.1].define(version: 2026_12_06_000000) do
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

  create_table "expense_claims", force: :cascade do |t|
    t.integer "society_id", null: false
    t.integer "submitter_id", null: false
    t.integer "reviewer_id"
    t.integer "original_claim_id"
    t.text "description", null: false
    t.integer "amount_cents", null: false
    t.string "status", default: "submitted", null: false
    t.text "review_note"
    t.datetime "reviewed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "lock_version", default: 0, null: false
    t.index ["original_claim_id"], name: "index_expense_claims_on_original_claim_id"
    t.index ["reviewer_id"], name: "index_expense_claims_on_reviewer_id"
    t.index ["society_id", "status"], name: "index_expense_claims_on_society_id_and_status"
    t.index ["society_id"], name: "index_expense_claims_on_society_id"
    t.index ["submitter_id"], name: "index_expense_claims_on_submitter_id"
    t.check_constraint "amount_cents > 0", name: "expense_claims_positive_amount"
    t.check_constraint "status IN ('submitted', 'revision_requested', 'rejected', 'approved')", name: "expense_claims_valid_status"
  end

  create_table "memberships", force: :cascade do |t|
    t.integer "user_id", null: false
    t.integer "society_id", null: false
    t.string "role", default: "member", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "lock_version", default: 0, null: false
    t.index ["society_id"], name: "index_memberships_on_society_id"
    t.index ["user_id", "society_id"], name: "index_memberships_on_user_id_and_society_id", unique: true
    t.index ["user_id"], name: "index_memberships_on_user_id"
    t.check_constraint "role IN ('member', 'officer')", name: "memberships_valid_role"
  end

  create_table "sessions", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["created_at"], name: "index_sessions_on_created_at"
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "societies", force: :cascade do |t|
    t.string "name", null: false
    t.integer "remaining_budget_cents", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "lock_version", default: 0, null: false
    t.check_constraint "remaining_budget_cents >= 0", name: "societies_nonnegative_budget"
  end

  create_table "users", force: :cascade do |t|
    t.string "name", null: false
    t.string "email", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "password_digest"
    t.index ["email"], name: "index_users_on_email", unique: true
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "expense_claims", "expense_claims", column: "original_claim_id"
  add_foreign_key "expense_claims", "memberships", column: "reviewer_id"
  add_foreign_key "expense_claims", "memberships", column: "submitter_id"
  add_foreign_key "expense_claims", "societies"
  add_foreign_key "memberships", "societies"
  add_foreign_key "memberships", "users"
  add_foreign_key "sessions", "users"
end
