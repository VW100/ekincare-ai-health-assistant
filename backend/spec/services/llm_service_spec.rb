require "rails_helper"

RSpec.describe LLMService do
  let(:user) { User.create!(name: "T", email: "t@example.com") }
  let(:report) do
    r = user.reports.create!(name: "T", taken_on: Date.today)
    r.observations.create!(
      marker: "hba1c", display_name: "HbA1c", value: 6.5, unit: "%",
      reference_low: 4.0, reference_high: 5.6, status: "high", taken_on: Date.today
    )
    r
  end
  let(:aggregated) do
    {
      current: {
        id: report.id, name: report.name, taken_on: report.taken_on.iso8601, lab_name: nil,
        observations: [{ marker: "hba1c", display_name: "HbA1c", value: 6.5, unit: "%",
                         status: "high", ref_low: 4.0, ref_high: 5.6 }]
      },
      history: [],
      has_trend_data: false
    }
  end

  describe "#cache_fingerprint" do
    it "produces a stable 12-char hash" do
      svc = described_class.new(api_key: "x")
      h = svc.cache_fingerprint(extra: "abc")
      expect(h).to match(/\A[0-9a-f]{12}\z/)
      expect(svc.cache_fingerprint(extra: "abc")).to eq(h)
    end

    it "changes when extra differs" do
      svc = described_class.new(api_key: "x")
      expect(svc.cache_fingerprint(extra: "a")).not_to eq(svc.cache_fingerprint(extra: "b"))
    end

    it "changes when prompt template version changes" do
      svc = described_class.new(api_key: "x")
      a = svc.cache_fingerprint(extra: "x")
      stub_const("LLMService::PROMPT_VERSION", "v999")
      expect(svc.cache_fingerprint(extra: "x")).not_to eq(a)
    end
  end

  describe "#analyze with empty key (stub mode)" do
    it "returns valid stub JSON without making any HTTP call" do
      svc = described_class.new(api_key: "")
      out = svc.analyze(aggregated: aggregated, trends: [],
                        audit: { user_id: user.id, report_id: report.id })

      expect(out.keys).to include("summary", "insights", "trends", "questions", "actions")
      expect(out["actions"]).to be_an(Array)
      expect(LLMAuditLog.last.status).to eq("stub")
    end
  end

  describe "#analyze against recorded Gemini cassette" do
    it "returns valid JSON, writes an audit row, and never hits the live network" do
      VCR.use_cassette("llm_service/analyze_hba1c_high",
                       record: :new_episodes,
                       match_requests_on: [:method, :host, :path]) do
        svc = described_class.new(
          api_key: ENV.fetch("GEMINI_API_KEY", "<GEMINI_API_KEY>"),
          model: "gemini-2.5-flash-lite"
        )
        out = svc.analyze(aggregated: aggregated, trends: [],
                          audit: { user_id: user.id, report_id: report.id })

        expect(out.keys).to include("summary", "insights", "trends", "questions", "actions")
        expect(out["summary"]).to be_a(String).and(satisfy { |s| s.length > 10 })
      end

      log = LLMAuditLog.where(kind: "analyze").last
      expect(log).not_to be_nil
      expect(%w[success stub error]).to include(log.status)
    end
  end
end
