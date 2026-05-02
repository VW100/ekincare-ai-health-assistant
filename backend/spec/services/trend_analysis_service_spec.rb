require "rails_helper"

RSpec.describe TrendAnalysisService do
  let(:series) do
    {
      "hba1c" => [
        { date: "2025-09-15", value: 6.8, unit: "%", status: "high", display_name: "HbA1c", ref_low: 4.0, ref_high: 5.6 },
        { date: "2025-12-20", value: 6.5, unit: "%", status: "high", display_name: "HbA1c", ref_low: 4.0, ref_high: 5.6 },
        { date: "2026-04-10", value: 6.2, unit: "%", status: "high", display_name: "HbA1c", ref_low: 4.0, ref_high: 5.6 }
      ]
    }
  end

  it "computes a downward trend with negative pct_change" do
    desc = described_class.new(marker_series: series).descriptors.first
    expect(desc[:direction]).to eq("down")
    expect(desc[:pct_change]).to be < 0
  end

  it "skips markers with fewer than two points" do
    one_point = { "ldl" => [series["hba1c"].first] }
    expect(described_class.new(marker_series: one_point).descriptors).to be_empty
  end

  it "returns at most 4 chart series" do
    big = (1..10).each_with_object({}) { |i, h| h["m#{i}"] = series["hba1c"] }
    expect(described_class.new(marker_series: big).chart_series.size).to eq(4)
  end
end
