class ApplicationController < ActionController::API
  before_action :set_current_user

  rescue_from ActiveRecord::RecordNotFound do |e|
    render json: { error: "not_found", message: e.message }, status: :not_found
  end

  rescue_from McpClient::NotFound do |e|
    render json: { error: "not_found", message: e.message }, status: :not_found
  end

  rescue_from ActionController::ParameterMissing do |e|
    render json: { error: "bad_request", message: e.message }, status: :bad_request
  end

  attr_reader :current_user

  private

  # Auth shim. In production this would validate a JWT / session token.
  # For the demo we resolve the user via header or fall back to the seeded user.
  def set_current_user
    email = request.headers["X-User-Email"].presence || "vaibhav@ekincare.com"
    @current_user = User.find_by(email: email)
    render json: { error: "unauthorized" }, status: :unauthorized unless @current_user
  end

  # Halts the action with 403 if the user hasn't granted AI-analysis consent.
  # Use as before_action :require_ai_consent on actions that send health data
  # to an external LLM.
  def require_ai_consent
    return if Consent.granted?(user: current_user, kind: "ai_analysis")
    render json: {
      error: "consent_required",
      message: "AI analysis consent required. POST /api/v1/consents to grant.",
      kind: "ai_analysis"
    }, status: :forbidden
  end
end
