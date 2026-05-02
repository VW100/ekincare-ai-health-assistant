class AddConsentsAuditChatJobs < ActiveRecord::Migration[7.1]
  def change
    create_table :consents do |t|
      t.references :user, null: false, foreign_key: true
      t.string  :kind, null: false      # e.g. "ai_analysis"
      t.datetime :granted_at, null: false
      t.datetime :revoked_at
      t.string  :version
      t.timestamps
    end
    add_index :consents, [:user_id, :kind]

    create_table :llm_audit_logs do |t|
      t.references :user, null: true, foreign_key: true
      t.references :report, null: true, foreign_key: true
      t.string  :kind, null: false           # analyze | chat | image
      t.string  :model
      t.string  :prompt_hash, limit: 64
      t.string  :status, null: false         # success | stub | error | timeout
      t.integer :latency_ms
      t.integer :prompt_tokens
      t.integer :candidate_tokens
      t.integer :total_tokens
      t.string  :error_class
      t.text    :error_message
      t.timestamps
    end
    add_index :llm_audit_logs, :kind
    add_index :llm_audit_logs, :created_at

    create_table :chat_messages do |t|
      t.references :user, null: false, foreign_key: true
      t.references :report, null: false, foreign_key: true
      t.string :role, null: false             # user | assistant
      t.text   :content, null: false
      t.json   :suggested_actions
      t.timestamps
    end
    add_index :chat_messages, [:user_id, :report_id, :created_at], name: "idx_chat_msgs_thread"

    create_table :analysis_jobs do |t|
      t.references :user, null: false, foreign_key: true
      t.references :report, null: false, foreign_key: true
      t.string :status, null: false, default: "pending"   # pending | running | completed | failed
      t.references :analysis_cache, foreign_key: true
      t.string :error_class
      t.text   :error_message
      t.datetime :started_at
      t.datetime :finished_at
      t.timestamps
    end
    add_index :analysis_jobs, [:user_id, :report_id, :created_at], name: "idx_analysis_jobs_thread"
  end
end
