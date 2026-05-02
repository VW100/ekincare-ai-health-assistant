# Lightweight trend forecasting over per-marker time series. Computes a
# simple linear regression so the bot can say things like "at this rate,
# your HbA1c reaches the normal range by Sept 2026".
#
# Signal is conservative: needs ≥ 3 points and r² ≥ 0.5 to call it a trend
# you can extrapolate. Otherwise classify as "noisy" / "stable".
class ForecastService
  R2_TREND_THRESHOLD = 0.5
  MIN_POINTS = 3

  def initialize(marker_series:)
    @series = marker_series
  end

  # Returns a hash keyed by marker → forecast hash
  def forecasts
    @series.each_with_object({}) do |(marker, points), out|
      out[marker] = forecast_one(marker, points)
    end
  end

  private

  def forecast_one(marker, points)
    return { status: "insufficient", marker: marker } if points.size < MIN_POINTS

    # x = days since first sample, y = value
    base = Date.parse(points.first[:date])
    xs = points.map { |p| (Date.parse(p[:date]) - base).to_i.to_f }
    ys = points.map { |p| p[:value].to_f }

    slope, intercept = linreg(xs, ys)
    r2 = r_squared(xs, ys, slope, intercept)

    last = points.last
    ref_low  = last[:ref_low]
    ref_high = last[:ref_high]
    current  = last[:value].to_f

    direction =
      if slope.abs < 1e-6 || r2 < R2_TREND_THRESHOLD
        "stable"
      elsif slope.positive?
        "rising"
      else
        "falling"
      end

    flag = classify(current, slope, ref_low, ref_high, r2)

    eta_iso, eta_target = compute_eta(current, slope, ref_low, ref_high, base, xs.last)

    {
      marker:       marker,
      display_name: last[:display_name],
      direction:    direction,
      slope_per_day: slope.round(6),
      r_squared:    r2.round(3),
      flag:         flag,        # improving | worsening | stable | in_range
      eta_in_range: eta_iso,     # ISO date or nil
      eta_target:   eta_target   # the threshold we're forecasting to (ref_low or ref_high)
    }
  end

  def linreg(xs, ys)
    n = xs.size
    mx = xs.sum / n
    my = ys.sum / n
    num = 0.0; den = 0.0
    xs.each_with_index do |x, i|
      dx = x - mx
      num += dx * (ys[i] - my)
      den += dx * dx
    end
    slope = den.zero? ? 0.0 : num / den
    [slope, my - slope * mx]
  end

  def r_squared(xs, ys, slope, intercept)
    my = ys.sum / ys.size
    ss_tot = ys.sum { |y| (y - my)**2 }
    ss_res = ys.each_with_index.sum { |y, i| (y - (slope * xs[i] + intercept))**2 }
    return 0.0 if ss_tot.zero?
    1.0 - ss_res / ss_tot
  end

  # improving: out of range now but heading towards it with confidence
  # worsening: in range now but heading out, OR out and getting worse
  # in_range: currently in range and trend keeps it there
  # stable: noisy / no clear trend
  def classify(current, slope, ref_low, ref_high, r2)
    in_range = (ref_low.nil? || current >= ref_low) && (ref_high.nil? || current <= ref_high)
    return "stable" if r2 < R2_TREND_THRESHOLD

    if in_range
      moving_out =
        (ref_high && slope.positive? && current > ref_high * 0.9) ||
        (ref_low  && slope.negative? && current < ref_low  * 1.1)
      moving_out ? "worsening" : "in_range"
    else
      heading_to_range =
        (ref_high && current > ref_high && slope.negative?) ||
        (ref_low  && current < ref_low  && slope.positive?)
      heading_to_range ? "improving" : "worsening"
    end
  end

  def compute_eta(current, slope, ref_low, ref_high, base_date, last_x)
    return [nil, nil] if slope.abs < 1e-6
    target =
      if ref_high && current > ref_high && slope.negative? then ref_high
      elsif ref_low && current < ref_low && slope.positive? then ref_low
      else nil
      end
    return [nil, nil] if target.nil?

    days_from_last = (target - current) / slope
    return [nil, target] if days_from_last <= 0 || days_from_last > 365 * 3

    eta = base_date + (last_x + days_from_last).to_i
    [eta.iso8601, target]
  end
end
