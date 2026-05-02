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

ActiveRecord::Schema[7.1].define(version: 2026_05_01_000001) do
  create_table "analysis_caches", force: :cascade do |t|
    t.integer "report_id", null: false
    t.json "payload", null: false
    t.string "model_version"
    t.string "analysis_key"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["analysis_key"], name: "index_analysis_caches_on_analysis_key", unique: true
    t.index ["report_id"], name: "index_analysis_caches_on_report_id"
  end

  create_table "analysis_jobs", force: :cascade do |t|
    t.integer "user_id", null: false
    t.integer "report_id", null: false
    t.string "status", default: "pending", null: false
    t.integer "analysis_cache_id"
    t.string "error_class"
    t.text "error_message"
    t.datetime "started_at"
    t.datetime "finished_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["analysis_cache_id"], name: "index_analysis_jobs_on_analysis_cache_id"
    t.index ["report_id"], name: "index_analysis_jobs_on_report_id"
    t.index ["user_id", "report_id", "created_at"], name: "idx_analysis_jobs_thread"
    t.index ["user_id"], name: "index_analysis_jobs_on_user_id"
  end

  create_table "chat_messages", force: :cascade do |t|
    t.integer "user_id", null: false
    t.integer "report_id", null: false
    t.string "role", null: false
    t.text "content", null: false
    t.json "suggested_actions"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["report_id"], name: "index_chat_messages_on_report_id"
    t.index ["user_id", "report_id", "created_at"], name: "idx_chat_msgs_thread"
    t.index ["user_id"], name: "index_chat_messages_on_user_id"
  end

  create_table "consents", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "kind", null: false
    t.datetime "granted_at", null: false
    t.datetime "revoked_at"
    t.string "version"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "kind"], name: "index_consents_on_user_id_and_kind"
    t.index ["user_id"], name: "index_consents_on_user_id"
  end

  create_table "llm_audit_logs", force: :cascade do |t|
    t.integer "user_id"
    t.integer "report_id"
    t.string "kind", null: false
    t.string "model"
    t.string "prompt_hash", limit: 64
    t.string "status", null: false
    t.integer "latency_ms"
    t.integer "prompt_tokens"
    t.integer "candidate_tokens"
    t.integer "total_tokens"
    t.string "error_class"
    t.text "error_message"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["created_at"], name: "index_llm_audit_logs_on_created_at"
    t.index ["kind"], name: "index_llm_audit_logs_on_kind"
    t.index ["report_id"], name: "index_llm_audit_logs_on_report_id"
    t.index ["user_id"], name: "index_llm_audit_logs_on_user_id"
  end

  create_table "observations", force: :cascade do |t|
    t.integer "report_id", null: false
    t.string "marker", null: false
    t.string "display_name", null: false
    t.string "loinc"
    t.decimal "value", precision: 12, scale: 4, null: false
    t.string "unit", null: false
    t.decimal "reference_low", precision: 12, scale: 4
    t.decimal "reference_high", precision: 12, scale: 4
    t.string "status"
    t.date "taken_on"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["marker"], name: "index_observations_on_marker"
    t.index ["report_id", "marker"], name: "index_observations_on_report_id_and_marker"
    t.index ["report_id"], name: "index_observations_on_report_id"
  end

  create_table "reports", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "name", null: false
    t.date "taken_on", null: false
    t.string "source", default: "mcp"
    t.string "lab_name"
    t.json "raw_payload"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "taken_on"], name: "index_reports_on_user_id_and_taken_on"
    t.index ["user_id"], name: "index_reports_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "name", null: false
    t.string "email", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
  end

  add_foreign_key "analysis_caches", "reports"
  add_foreign_key "analysis_jobs", "analysis_caches", column: "analysis_cache_id"
  add_foreign_key "analysis_jobs", "reports"
  add_foreign_key "analysis_jobs", "users"
  add_foreign_key "chat_messages", "reports"
  add_foreign_key "chat_messages", "users"
  add_foreign_key "consents", "users"
  add_foreign_key "llm_audit_logs", "reports"
  add_foreign_key "llm_audit_logs", "users"
  add_foreign_key "observations", "reports"
  add_foreign_key "reports", "users"
end
