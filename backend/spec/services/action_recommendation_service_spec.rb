require "rails_helper"

RSpec.describe ActionRecommendationService do
  it "recommends diet+exercise when glucose is high" do
    obs = [{ marker: "hba1c", value: 6.8, status: "high", display_name: "HbA1c", unit: "%" }]
    actions = described_class.new(observations: obs).recommend
    types = actions.map { |a| a["type"] }
    expect(types).to include("diet", "exercise")
  end

  it "always returns at least one action" do
    obs = [{ marker: "hba1c", value: 5.2, status: "normal", display_name: "HbA1c", unit: "%" }]
    expect(described_class.new(observations: obs).recommend).not_to be_empty
  end

  it "caps at 4 actions" do
    obs = %w[hba1c ldl vitamin_d hemoglobin].map do |m|
      { marker: m, value: 999, status: "high", display_name: m, unit: "x" }
    end
    expect(described_class.new(observations: obs).recommend.size).to be <= 4
  end
end
