# Given the marker_series from ReportAggregatorService, compute simple
# trend descriptors the LLM can reason about and the frontend can chart.
class TrendAnalysisService
  CHART_PRIORITY = %w[hba1c ldl total_cholesterol vitamin_d hdl triglycerides vitamin_b12].freeze

  def initialize(marker_series:)
    @series = marker_series
    @forecasts = ForecastService.new(marker_series: marker_series).forecasts
  end

  attr_reader :forecasts

  # Per-marker trend summary used in the LLM prompt.
  def descriptors
    @series.map do |marker, points|
      next if points.size < 2
      first = points.first
      last  = points.last
      delta = (last[:value] - first[:value]).round(2)
      pct   = first[:value].zero? ? 0 : ((delta / first[:value]) * 100).round(1)
      direction = delta.positive? ? "up" : delta.negative? ? "down" : "flat"
      forecast = @forecasts[marker] || {}
      {
        marker: marker,
        display_name: last[:display_name],
        from: { date: first[:date], value: first[:value] },
        to:   { date: last[:date],  value: last[:value]  },
        delta: delta,
        pct_change: pct,
        direction: direction,
        unit: last[:unit],
        latest_status: last[:status],
        forecast: forecast.slice(:flag, :eta_in_range, :eta_target, :r_squared)
      }
    end.compact
  end

  # Time-series data for the frontend graphs. Includes embedded forecast hint.
  def chart_series
    abnormal_first = @series.sort_by do |marker, points|
      latest = points.last
      priority = CHART_PRIORITY.index(marker) || 99
      severity = latest[:status] == "high" || latest[:status] == "low" ? 0 : 1
      [severity, priority]
    end

    abnormal_first.first(4).map do |marker, points|
      {
        marker: marker,
        display_name: points.last[:display_name],
        unit: points.last[:unit],
        ref_low: points.last[:ref_low],
        ref_high: points.last[:ref_high],
        points: points.map { |p| { date: p[:date], value: p[:value], status: p[:status] } },
        forecast: @forecasts[marker]&.slice(:flag, :eta_in_range, :eta_target, :direction, :r_squared)
      }
    end
  end
end
