# Interface for fetching lab reports from the MCP server.
#
# Real MCP endpoint will be wired in later — for now this reads from the
# local Postgres seed (data was originally produced by an MCP-shaped pipeline).
# Keep the public API stable; only the body of `fetch_*` should change once
# the real endpoint lands.
class McpClient
  class NotFound < StandardError; end

  def initialize(user:)
    @user = user
  end

  def fetch_report(report_id)
    report = @user.reports.find_by(id: report_id)
    raise NotFound, "report #{report_id} not found" unless report
    report
  end

  def fetch_history(up_to_report:)
    up_to_report.history_including_self
  end

  def fetch_all
    @user.reports.ordered
  end
end
