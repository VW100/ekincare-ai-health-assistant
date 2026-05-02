# Seeds: 1 demo user with 3 reports (Sept 2025, Dec 2025, Apr 2026)
# Trends are realistic: HbA1c improving slightly, LDL high but trending down,
# Vitamin D rising from low, etc. NEVER log raw values in real envs.

puts "Seeding demo data..."

user = User.find_or_create_by!(email: "vaibhav@ekincare.com") do |u|
  u.name = "Vaibhav Wadhwani"
end

REPORTS_DEFINITION = [
  { name: "Annual Health Checkup", taken_on: Date.parse("2025-09-15"), lab_name: "Apollo Diagnostics" },
  { name: "Quarterly Follow-up",   taken_on: Date.parse("2025-12-20"), lab_name: "Thyrocare" },
  { name: "Latest Health Checkup", taken_on: Date.parse("2026-04-10"), lab_name: "Apollo Diagnostics" }
].freeze

# Each marker is [marker, display, loinc, [v1, v2, v3], unit, low, high]
MARKERS = [
  ["hba1c",          "HbA1c",                 "4548-4",  [6.8, 6.5, 6.2],   "%",     4.0, 5.6],
  ["fasting_glucose","Fasting Glucose",       "1558-6",  [110, 105, 102],   "mg/dL", 70,  99],
  ["total_cholesterol","Total Cholesterol",   "2093-3",  [220, 210, 205],   "mg/dL", 0,   200],
  ["ldl",            "LDL Cholesterol",       "13457-7", [145, 135, 128],   "mg/dL", 0,   100],
  ["hdl",            "HDL Cholesterol",       "2085-9",  [38, 42, 45],      "mg/dL", 40,  60],
  ["triglycerides",  "Triglycerides",         "2571-8",  [180, 165, 150],   "mg/dL", 0,   150],
  ["vitamin_d",      "Vitamin D (25-OH)",     "62292-8", [18, 22, 28],      "ng/mL", 30,  100],
  ["vitamin_b12",    "Vitamin B12",           "2132-9",  [280, 320, 340],   "pg/mL", 200, 900],
  ["tsh",            "TSH",                   "3016-3",  [2.1, 2.3, 2.5],   "mIU/L", 0.4, 4.0],
  ["hemoglobin",     "Hemoglobin",            "718-7",   [13.5, 13.8, 14.0],"g/dL",  13.0,17.0]
].freeze

def status_for(value, low, high)
  return "low"  if low  && value < low
  return "high" if high && value > high
  "normal"
end

REPORTS_DEFINITION.each_with_index do |defn, idx|
  report = user.reports.find_or_create_by!(name: defn[:name], taken_on: defn[:taken_on]) do |r|
    r.lab_name = defn[:lab_name]
    r.source = "mcp"
    r.raw_payload = { resourceType: "DiagnosticReport", status: "final" }
  end

  report.observations.destroy_all

  MARKERS.each do |marker, display, loinc, values, unit, low, high|
    value = values[idx]
    report.observations.create!(
      marker: marker,
      display_name: display,
      loinc: loinc,
      value: value,
      unit: unit,
      reference_low: low,
      reference_high: high,
      status: status_for(value, low, high),
      taken_on: defn[:taken_on]
    )
  end
end

puts "Done. User: #{user.email}, reports: #{user.reports.count}, observations: #{Observation.count}"
