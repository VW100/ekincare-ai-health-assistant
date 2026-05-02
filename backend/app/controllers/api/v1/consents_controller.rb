module Api
  module V1
    class ConsentsController < ApplicationController
      # GET /api/v1/consents
      def index
        granted = Consent.granted?(user: current_user)
        latest = current_user.consents.active.order(granted_at: :desc).first
        render json: {
          ai_analysis: {
            granted: granted,
            granted_at: latest&.granted_at&.iso8601,
            version: latest&.version
          }
        }
      end

      # POST /api/v1/consents  body: { kind: "ai_analysis" }
      def create
        kind = params[:kind] || "ai_analysis"
        Consent.grant!(user: current_user, kind: kind)
        render json: { granted: true, kind: kind }, status: :created
      end

      # DELETE /api/v1/consents
      def destroy
        kind = params[:kind] || "ai_analysis"
        current_user.consents.active.for_kind(kind).update_all(revoked_at: Time.current)
        render json: { granted: false, kind: kind }
      end
    end
  end
end
