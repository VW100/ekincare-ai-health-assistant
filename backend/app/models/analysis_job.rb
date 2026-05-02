class AnalysisJob < ApplicationRecord
  belongs_to :user
  belongs_to :report
  belongs_to :analysis_cache, optional: true

  STATUSES = %w[pending running completed failed].freeze
  validates :status, inclusion: { in: STATUSES }

  scope :recent, -> { order(created_at: :desc) }
  scope :unfinished, -> { where(status: %w[pending running]) }

  def finished?
    %w[completed failed].include?(status)
  end
end
