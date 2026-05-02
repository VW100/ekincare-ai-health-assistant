module Api
  module V1
    class ReportsController < ApplicationController
      include ActionController::Live

      before_action :require_ai_consent, only: [:analyze, :chat, :chat_stream, :chat_image]

      # In-process per-key locks: prevents duplicate work when concurrent
      # requests come in for the same report. Use Redis for cross-process.
      ANALYSIS_LOCKS = {}
      ANALYSIS_LOCKS_GUARD = Mutex.new

      def index
        reports = current_user.reports.ordered
        render json: {
          reports: reports.map do |r|
            {
              id: r.id,
              name: r.name,
              taken_on: r.taken_on.iso8601,
              lab_name: r.lab_name,
              observation_count: r.observations.size,
              abnormal_count: r.observations.abnormal.size
            }
          end
        }
      end

      def show
        report = current_user.reports.find(params[:id])
        render json: {
          report: {
            id: report.id,
            name: report.name,
            taken_on: report.taken_on.iso8601,
            lab_name: report.lab_name,
            observations: report.observations.map { |o| serialize_obs(o) }
          }
        }
      end

      # POST /api/v1/reports/:id/analyze
      # If a cache exists for the current fingerprint -> returns inline.
      # Otherwise enqueues AnalyzeReportJob and returns { job_id, status: "pending" }.
      def analyze
        report = current_user.reports.find(params[:id])
        fingerprint = analysis_fingerprint(report)
        analysis_key = "analysis:report:#{report.id}:#{fingerprint}"

        cached = AnalysisCache.find_by(analysis_key: analysis_key)
        if cached
          render json: { analysis: cached.payload, cached: true, status: "completed" }
          return
        end

        # Reuse a pending job for the same (user, report) if one is already in flight.
        existing = current_user.analysis_jobs
                    .where(report_id: report.id, status: %w[pending running])
                    .order(created_at: :desc).first

        job = existing || current_user.analysis_jobs.create!(report_id: report.id, status: "pending")
        AnalyzeReportJob.perform_later(job.id) unless existing

        render json: { job_id: job.id, status: job.status, cached: false }, status: :accepted
      end

      # GET /api/v1/reports/:id/chat   -> persisted history
      def chat_history
        report = current_user.reports.find(params[:id])
        msgs = ChatMessage.thread_for(current_user, report).map { |m| serialize_message(m) }
        render json: { messages: msgs }
      end

      # POST /api/v1/reports/:id/chat   -> non-streaming reply (kept for compat)
      def chat
        report = current_user.reports.find(params[:id])
        user_message = params.require(:user_message).to_s
        history_msgs = persisted_history(report)

        ChatMessage.create!(user: current_user, report: report, role: "user", content: user_message)

        cached_summary = AnalysisCache.where(report_id: report.id).order(created_at: :desc).first&.payload&.dig("summary").to_s
        observations   = report.observations.map { |o| serialize_obs(o) }
        guidelines     = GuidelinesRetriever.retrieve(
          marker_keys: observations.map { |o| o[:marker] },
          query_text: user_message,
          focus_status: observations
        )

        reply = LLMService.new.chat(
          history: history_msgs,
          user_message: user_message,
          context_summary: cached_summary,
          observations: observations,
          guidelines: guidelines,
          audit: { user_id: current_user.id, report_id: report.id }
        )

        ChatMessage.create!(
          user: current_user, report: report, role: "assistant",
          content: reply["reply"], suggested_actions: reply["suggested_actions"] || []
        )

        render json: {
          reply: reply["reply"],
          follow_up_count: reply["follow_up_count"],
          suggested_actions: reply["suggested_actions"] || [],
          guidelines_used: guidelines.map { |g| g[:source] }
        }
      end

      # POST /api/v1/reports/:id/chat/stream   -> Server-Sent Events
      def chat_stream
        report = current_user.reports.find(params[:id])
        user_message = params.require(:user_message).to_s
        history_msgs = persisted_history(report)

        ChatMessage.create!(user: current_user, report: report, role: "user", content: user_message)

        response.headers["Content-Type"] = "text/event-stream"
        response.headers["Cache-Control"] = "no-cache"
        response.headers["X-Accel-Buffering"] = "no"
        sse = response.stream

        cached_summary = AnalysisCache.where(report_id: report.id).order(created_at: :desc).first&.payload&.dig("summary").to_s
        observations   = report.observations.map { |o| serialize_obs(o) }
        guidelines     = GuidelinesRetriever.retrieve(
          marker_keys: observations.map { |o| o[:marker] },
          query_text: user_message,
          focus_status: observations
        )

        final_payload = nil

        LLMService.new.stream_chat(
          history: history_msgs,
          user_message: user_message,
          context_summary: cached_summary,
          observations: observations,
          guidelines: guidelines,
          audit: { user_id: current_user.id, report_id: report.id }
        ) do |event_type, data|
          case event_type
          when :token
            sse.write("event: token\ndata: #{data.to_json}\n\n")
          when :error
            sse.write("event: error\ndata: #{data.to_json}\n\n")
          when :done
            final_payload = data
            payload = data.merge("guidelines_used" => guidelines.map { |g| g[:source] })
            sse.write("event: done\ndata: #{payload.to_json}\n\n")
          end
        end

        if final_payload
          ChatMessage.create!(
            user: current_user, report: report, role: "assistant",
            content: final_payload["reply"].to_s,
            suggested_actions: final_payload["suggested_actions"] || []
          )
        end
      rescue ActionController::Live::ClientDisconnected
        Rails.logger.info("chat_stream client disconnected")
      ensure
        sse&.close
      end

      # POST /api/v1/reports/:id/chat/image   multipart: image=<file>, user_message=<text>
      def chat_image
        report = current_user.reports.find(params[:id])
        upload = params[:image]
        return render(json: { error: "missing_image" }, status: :bad_request) unless upload.respond_to?(:read)

        user_message = params[:user_message].to_s
        bytes = upload.read
        mime  = upload.content_type.presence || "image/jpeg"

        # Tiny content note for the chat row (we don't store the image itself).
        ChatMessage.create!(user: current_user, report: report, role: "user",
                            content: user_message.empty? ? "[shared a photo]" : user_message)

        cached_summary = AnalysisCache.where(report_id: report.id).order(created_at: :desc).first&.payload&.dig("summary").to_s

        result = LLMService.new.analyze_image(
          image_data: bytes, mime: mime,
          user_message: user_message, context_summary: cached_summary,
          audit: { user_id: current_user.id, report_id: report.id }
        )

        ChatMessage.create!(
          user: current_user, report: report, role: "assistant",
          content: result["reply"].to_s,
          suggested_actions: result["suggested_actions"] || []
        )

        render json: {
          reply: result["reply"],
          kind: result["kind"],
          observations: result["observations"] || [],
          suggested_actions: result["suggested_actions"] || []
        }
      end

      private

      def analysis_fingerprint(report)
        markers = report.observations.pluck(:marker).sort.join(",")
        latest_obs_id = report.observations.maximum(:id).to_s
        LLMService.new.cache_fingerprint(extra: "#{markers}|#{latest_obs_id}")
      end

      def persisted_history(report)
        ChatMessage.thread_for(current_user, report).map do |m|
          { "role" => m.role, "content" => m.content }
        end
      end

      def serialize_message(m)
        {
          role: m.role,
          content: m.content,
          suggested_actions: m.suggested_actions || [],
          created_at: m.created_at.iso8601
        }
      end

      def serialize_obs(o)
        {
          marker: o.marker,
          display_name: o.display_name,
          value: o.value.to_f,
          unit: o.unit,
          status: o.status,
          ref_low: o.reference_low&.to_f,
          ref_high: o.reference_high&.to_f
        }
      end
    end
  end
end
