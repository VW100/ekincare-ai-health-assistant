class Consent < ApplicationRecord
  belongs_to :user

  KINDS = %w[ai_analysis].freeze
  CURRENT_VERSION = "v1".freeze

  validates :kind, inclusion: { in: KINDS }
  validates :granted_at, presence: true

  scope :active, -> { where(revoked_at: nil) }
  scope :for_kind, ->(kind) { where(kind: kind) }

  def self.granted?(user:, kind: "ai_analysis")
    return false if user.nil?
    user.consents.active.for_kind(kind).exists?
  end

  def self.grant!(user:, kind: "ai_analysis", version: CURRENT_VERSION)
    create!(user: user, kind: kind, granted_at: Time.current, version: version)
  end
end
