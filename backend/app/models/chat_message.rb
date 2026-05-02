class ChatMessage < ApplicationRecord
  belongs_to :user
  belongs_to :report

  ROLES = %w[user assistant].freeze
  validates :role,    inclusion: { in: ROLES }
  validates :content, presence: true

  scope :thread_for, ->(user, report) { where(user: user, report: report).order(:created_at) }
end
