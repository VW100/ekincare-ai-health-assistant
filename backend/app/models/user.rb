class User < ApplicationRecord
  has_many :reports,        dependent: :destroy
  has_many :consents,       dependent: :destroy
  has_many :chat_messages,  dependent: :destroy
  has_many :llm_audit_logs, class_name: "LLMAuditLog", dependent: :nullify
  has_many :analysis_jobs,  dependent: :destroy

  validates :email, presence: true, uniqueness: true
  validates :name, presence: true
end
