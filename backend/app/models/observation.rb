class Observation < ApplicationRecord
  belongs_to :report

  STATUSES = %w[normal low high critical].freeze

  validates :marker, :display_name, :value, :unit, presence: true
  validates :status, inclusion: { in: STATUSES }, allow_nil: true

  scope :for_marker, ->(marker) { where(marker: marker) }
  scope :abnormal, -> { where.not(status: ["normal", nil]) }
end
