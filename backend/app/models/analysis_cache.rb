class AnalysisCache < ApplicationRecord
  belongs_to :report

  validates :payload, presence: true
end
