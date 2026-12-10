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

ActiveRecord::Schema[8.1].define(version: 2026_12_10_112127) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "book_copies", force: :cascade do |t|
    t.bigint "owner_id", null: false
    t.string "title", null: false
    t.string "author", null: false
    t.text "description"
    t.string "isbn"
    t.string "category"
    t.string "cover_url"
    t.string "status", default: "available", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["owner_id"], name: "index_book_copies_on_owner_id"
    t.index ["status"], name: "index_book_copies_on_status"
  end

  create_table "borrows", force: :cascade do |t|
    t.bigint "book_copy_id", null: false
    t.bigint "borrower_id", null: false
    t.date "start_date", null: false
    t.date "end_date", null: false
    t.text "message"
    t.string "status", default: "pending", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "return_reminder_sent_at"
    t.index ["book_copy_id"], name: "index_borrows_on_book_copy_id"
    t.index ["book_copy_id"], name: "index_borrows_one_accepted_per_book_copy", unique: true, where: "((status)::text = 'accepted'::text)"
    t.index ["borrower_id"], name: "index_borrows_on_borrower_id"
    t.index ["status"], name: "index_borrows_on_status"
  end

  create_table "sessions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.string "first_name", null: false
    t.string "last_name", null: false
    t.string "city"
    t.string "zip_code"
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
  end

  add_foreign_key "book_copies", "users", column: "owner_id"
  add_foreign_key "borrows", "book_copies"
  add_foreign_key "borrows", "users", column: "borrower_id"
  add_foreign_key "sessions", "users"
end
