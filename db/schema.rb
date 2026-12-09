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

ActiveRecord::Schema[8.1].define(version: 2026_12_09_000002) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "budget_entries", force: :cascade do |t|
    t.bigint "claim_id", null: false
    t.bigint "amount_cents", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["claim_id"], name: "index_budget_entries_on_claim_id", unique: true
    t.check_constraint "amount_cents > 0", name: "positive_debit"
  end

  create_table "claims", force: :cascade do |t|
    t.bigint "membership_id", null: false
    t.string "description", limit: 160, null: false
    t.bigint "amount_cents", null: false
    t.string "receipt_key", null: false
    t.string "status", default: "submitted", null: false
    t.string "rejection_reason", limit: 300
    t.bigint "reviewer_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "seed_key"
    t.index ["membership_id"], name: "index_claims_on_membership_id"
    t.index ["reviewer_id"], name: "index_claims_on_reviewer_id"
    t.index ["seed_key"], name: "index_claims_on_seed_key", unique: true
    t.check_constraint "amount_cents > 0", name: "positive_expense"
    t.check_constraint "status::text = ANY (ARRAY['submitted'::character varying, 'approved'::character varying, 'rejected'::character varying, 'revised'::character varying]::text[])", name: "valid_claim_state"
  end

  create_table "memberships", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.bigint "society_id", null: false
    t.string "role", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["society_id", "user_id"], name: "index_memberships_on_society_id_and_user_id", unique: true
    t.index ["society_id"], name: "index_memberships_on_society_id"
    t.index ["user_id"], name: "index_memberships_on_user_id"
    t.check_constraint "role::text = ANY (ARRAY['member'::character varying, 'officer'::character varying]::text[])", name: "valid_role"
  end

  create_table "societies", force: :cascade do |t|
    t.string "name", null: false
    t.bigint "balance_cents", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_societies_on_name", unique: true
    t.check_constraint "balance_cents >= 0", name: "nonnegative_balance"
  end

  create_table "users", force: :cascade do |t|
    t.string "email", null: false
    t.string "name", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
  end

  add_foreign_key "budget_entries", "claims"
  add_foreign_key "claims", "memberships"
  add_foreign_key "claims", "memberships", column: "reviewer_id"
  add_foreign_key "memberships", "societies"
  add_foreign_key "memberships", "users"
end
