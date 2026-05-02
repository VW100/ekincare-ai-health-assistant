module Api
  module V1
    # Per-marker drill-down: returns marker info, education content, full
    # history across all reports, and forecast.
    class MarkersController < ApplicationController
      MARKER_INFO = {
        "hba1c"             => { display: "HbA1c", what: "Average blood-sugar level over the last ~3 months. Used to screen for and monitor diabetes." },
        "fasting_glucose"   => { display: "Fasting Glucose", what: "Blood sugar after at least 8 hours without food — a snapshot of how your body handles sugar at rest." },
        "ldl"               => { display: "LDL Cholesterol", what: "The 'bad' cholesterol — too much can build up in artery walls. Lower is better." },
        "hdl"               => { display: "HDL Cholesterol", what: "The 'good' cholesterol — helps clear LDL from your arteries. Higher is better." },
        "total_cholesterol" => { display: "Total Cholesterol", what: "Sum of LDL, HDL, and a fraction of triglycerides. A general cardiovascular-risk marker." },
        "triglycerides"     => { display: "Triglycerides", what: "Fat circulating in the blood. High levels often track with refined-carb intake and weight." },
        "vitamin_d"         => { display: "Vitamin D (25-OH)", what: "Important for bone health and immune function. Common to be low in people with limited sun exposure." },
        "vitamin_b12"       => { display: "Vitamin B12", what: "Essential for nerve function and red-blood-cell formation. Vegetarians and older adults are at higher risk of low levels." },
        "tsh"               => { display: "TSH", what: "Thyroid-stimulating hormone — the gatekeeper that tells your thyroid how hard to work." },
        "hemoglobin"        => { display: "Hemoglobin", what: "The protein in red blood cells that carries oxygen. Low hemoglobin = anemia." }
      }.freeze

      def show
        key = params[:marker].to_s
        info = MARKER_INFO[key] or return render(json: { error: "unknown_marker" }, status: :not_found)

        history = ::Observation
          .joins(:report)
          .where(marker: key, reports: { user_id: current_user.id })
          .order("reports.taken_on ASC")
          .map do |o|
            {
              date: o.report.taken_on.iso8601,
              value: o.value.to_f,
              unit: o.unit,
              status: o.status,
              ref_low: o.reference_low&.to_f,
              ref_high: o.reference_high&.to_f
            }
          end

        forecast = nil
        if history.size >= 3
          series = { key => history.map { |h| h.merge(display_name: info[:display]) } }
          forecast = ForecastService.new(marker_series: series).forecasts[key]
        end

        guidelines = GuidelinesRetriever.retrieve(marker_keys: [key], focus_status: history.last(1))

        render json: {
          marker: key,
          display_name: info[:display],
          what_is_it: info[:what],
          history: history,
          forecast: forecast,
          guidelines: guidelines
        }
      end
    end
  end
end
