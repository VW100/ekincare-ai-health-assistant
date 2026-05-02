# Maps abnormal observations & trend descriptors to clickable action CTAs.
# Used both by the stub LLM responder and as a deterministic fallback the
# frontend can rely on when the LLM omits actions.
class ActionRecommendationService
  def initialize(observations:, trends: [])
    @observations = observations
    @trends = trends
  end

  def recommend
    actions = []

    if has_abnormal?(%w[hba1c fasting_glucose])
      actions << action(:diet, "A low-glycemic, fibre-rich meal plan can help steady your blood sugar.", "View diet plan")
      actions << action(:exercise, "Aim for 30-min brisk walks 5x/week — proven to improve glucose response.", "Start a 30-day walk path")
    end

    if has_abnormal?(%w[ldl total_cholesterol triglycerides hdl])
      actions << action(:diet, "A heart-healthy diet (more soluble fibre, fewer trans-fats) supports cholesterol balance.", "View diet plan")
      actions << action(:dietician, "A dietician can tailor this to your taste and routine.", "Book a dietician")
    end

    if has_abnormal?(%w[vitamin_d vitamin_b12 hemoglobin])
      actions << action(:consultation, "A short consult can confirm whether supplementation makes sense for you.", "Book a teleconsult")
    end

    actions << action(:consultation, "Talk to a doctor to interpret these results in your full clinical context.", "Book a teleconsult") if actions.empty?

    actions.uniq { |a| a["type"] }.first(4)
  end

  private

  def has_abnormal?(markers)
    @observations.any? { |o| markers.include?(o[:marker].to_s) && %w[high low].include?(o[:status]) }
  end

  def action(type, text, cta)
    { "type" => type.to_s, "text" => text, "cta" => cta }
  end
end
