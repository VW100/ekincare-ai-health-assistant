module Api
  module V1
    class AnalysisJobsController < ApplicationController
      # GET /api/v1/jobs/:id
      def show
        job = current_user.analysis_jobs.find(params[:id])
        body = {
          job: {
            id: job.id,
            status: job.status,
            report_id: job.report_id,
            error_class: job.error_class,
            error_message: job.error_message,
            started_at: job.started_at&.iso8601,
            finished_at: job.finished_at&.iso8601
          }
        }
        if job.status == "completed" && job.analysis_cache
          body[:analysis] = job.analysis_cache.payload
        end
        render json: body
      end
    end
  end
end
