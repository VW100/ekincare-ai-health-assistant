class Report < ApplicationRecord
  belongs_to :user
  has_many :observations,    dependent: :destroy
  has_many :analysis_caches, dependent: :destroy
  has_many :chat_messages,   dependent: :destroy
  has_many :analysis_jobs,   dependent: :destroy
  has_many :llm_audit_logs,  class_name: "LLMAuditLog", dependent: :nullify

  validates :name, :taken_on, presence: true

  scope :ordered, -> { order(taken_on: :desc) }

  def previous_for_user
    user.reports.where("taken_on < ?", taken_on).ordered.first
  end

  def history_including_self
    user.reports.where("taken_on <= ?", taken_on).ordered
  end
end
