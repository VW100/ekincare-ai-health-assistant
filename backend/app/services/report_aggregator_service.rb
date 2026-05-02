# Pulls the current report + history from MCP and normalizes into a flat shape
# the LLM and trend services can both consume.
class ReportAggregatorService
  def initialize(user:, report_id:)
    @client = McpClient.new(user: user)
    @report = @client.fetch_report(report_id)
    @history = @client.fetch_history(up_to_report: @report)
  end

  attr_reader :report, :history

  def aggregate
    {
      current: serialize_report(@report),
      history: @history.map { |r| serialize_report(r) },
      has_trend_data: @history.size > 1
    }
  end

  # { "hba1c" => [{date, value, unit, status, ref_low, ref_high}, ...], ... }
  def marker_series
    series = Hash.new { |h, k| h[k] = [] }
    @history.reverse_each do |r|
      r.observations.each do |o|
        series[o.marker] << {
          date: r.taken_on.iso8601,
          value: o.value.to_f,
          unit: o.unit,
          status: o.status,
          display_name: o.display_name,
          ref_low: o.reference_low&.to_f,
          ref_high: o.reference_high&.to_f
        }
      end
    end
    series
  end

  private

  def serialize_report(r)
    {
      id: r.id,
      name: r.name,
      taken_on: r.taken_on.iso8601,
      lab_name: r.lab_name,
      observations: r.observations.map do |o|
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
    }
  end
end
