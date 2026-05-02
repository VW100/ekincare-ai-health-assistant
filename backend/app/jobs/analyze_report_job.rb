# Runs the LLM analysis off the request thread so the API responds instantly
# with a job_id. Idempotent: if a fresh AnalysisCache already exists for the
# fingerprint, the job records that and exits immediately.
class AnalyzeReportJob < ApplicationJob
  queue_as :default

  def perform(job_id)
    job = AnalysisJob.find(job_id)
    job.update!(status: "running", started_at: Time.current)

    user   = job.user
    report = job.report

    aggregator    = ReportAggregatorService.new(user: user, report_id: report.id)
    aggregated    = aggregator.aggregate
    marker_series = aggregator.marker_series

    trend_service = TrendAnalysisService.new(marker_series: marker_series)
    trends        = trend_service.descriptors
    chart_series  = trend_service.chart_series
    forecasts     = trend_service.forecasts

    abnormal = aggregated[:current][:observations].select { |o| %w[high low].include?(o[:status]) }
    guidelines = GuidelinesRetriever.retrieve(
      marker_keys: aggregated[:current][:observations].map { |o| o[:marker] },
      focus_status: abnormal,
      query_text: nil
    )

    llm = LLMService.new
    fingerprint = llm.cache_fingerprint(extra: aggregated[:current][:observations].map { |o| o[:marker] }.sort.join(","))
    analysis_key = "analysis:report:#{report.id}:#{fingerprint}"

    cached = AnalysisCache.find_by(analysis_key: analysis_key)
    if cached
      job.update!(status: "completed", finished_at: Time.current, analysis_cache_id: cached.id)
      return
    end

    analysis = llm.analyze(
      aggregated: aggregated, trends: trends, guidelines: guidelines,
      audit: { user_id: user.id, report_id: report.id }
    )

    if analysis["actions"].nil? || analysis["actions"].empty?
      analysis["actions"] = ActionRecommendationService.new(
        observations: aggregated[:current][:observations], trends: trends
      ).recommend
    end

    analysis["chart_series"]   = chart_series
    analysis["has_trend_data"] = aggregated[:has_trend_data]
    analysis["forecasts"]      = forecasts
    analysis["guidelines_used"] = guidelines.map { |g| g[:source] }

    record = AnalysisCache.create_or_find_by!(analysis_key: analysis_key) do |ac|
      ac.report_id     = report.id
      ac.payload       = analysis
      ac.model_version = ENV.fetch("GEMINI_MODEL", "gemini-2.5-flash-lite")
    end

    job.update!(status: "completed", finished_at: Time.current, analysis_cache_id: record.id)
  rescue => e
    job&.update(status: "failed", finished_at: Time.current,
                error_class: e.class.name, error_message: e.message[0, 500])
    raise
  end
end
