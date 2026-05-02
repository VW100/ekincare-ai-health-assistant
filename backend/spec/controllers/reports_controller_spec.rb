require "rails_helper"

RSpec.describe Api::V1::ReportsController, type: :request do
  let!(:user) { User.create!(name: "Test User", email: "test@ekincare.com") }
  let!(:report) do
    r = user.reports.create!(name: "Test", taken_on: Date.today, lab_name: "Lab", source: "mcp")
    r.observations.create!(
      marker: "hba1c", display_name: "HbA1c", value: 6.5, unit: "%",
      reference_low: 4.0, reference_high: 5.6, status: "high", taken_on: Date.today
    )
    r
  end
  let(:headers) { { "X-User-Email" => user.email } }
  before { Consent.grant!(user: user) }

  describe "GET /api/v1/reports" do
    it "returns the user's reports" do
      get "/api/v1/reports", headers: headers
      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)["reports"].first["id"]).to eq(report.id)
    end
  end

  describe "POST /api/v1/reports/:id/analyze" do
    it "enqueues a job and returns 202 with job_id" do
      post "/api/v1/reports/#{report.id}/analyze", headers: headers
      expect(response).to have_http_status(:accepted)
      body = JSON.parse(response.body)
      expect(body["job_id"]).to be_a(Integer)
      expect(body["status"]).to eq("pending")
    end

    it "returns 403 when consent has been revoked" do
      user.consents.update_all(revoked_at: Time.current)
      post "/api/v1/reports/#{report.id}/analyze", headers: headers
      expect(response).to have_http_status(:forbidden)
      expect(JSON.parse(response.body)["error"]).to eq("consent_required")
    end
  end

  describe "GET /api/v1/reports/:id/chat" do
    it "returns persisted message history" do
      ChatMessage.create!(user: user, report: report, role: "user", content: "hi")
      ChatMessage.create!(user: user, report: report, role: "assistant", content: "Hello!")

      get "/api/v1/reports/#{report.id}/chat", headers: headers
      expect(response).to have_http_status(:ok)
      msgs = JSON.parse(response.body)["messages"]
      expect(msgs.map { |m| m["role"] }).to eq(%w[user assistant])
    end
  end

  describe "POST /api/v1/reports/:id/chat (non-streaming)" do
    it "persists user + assistant messages and returns the reply" do
      post "/api/v1/reports/#{report.id}/chat",
           params: { user_message: "hi" }.to_json,
           headers: headers.merge("Content-Type" => "application/json")
      expect(response).to have_http_status(:ok)
      body = JSON.parse(response.body)
      expect(body["reply"]).to be_a(String)
      expect(ChatMessage.where(report_id: report.id).count).to eq(2)
    end
  end
end
