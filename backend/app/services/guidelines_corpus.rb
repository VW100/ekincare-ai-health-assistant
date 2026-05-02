# Hand-authored corpus of clinical guideline chunks. Each chunk:
# - source: short citation label the LLM is told to cite ("ADA 2024", etc.)
# - markers: list of marker keys this chunk relates to
# - keywords: lowercase words that should match user-message intent
# - text: the guideline content (kept short — RAG context window is precious)
#
# Sources are paraphrased — replace with verbatim text + citations once you
# have rights to reproduce the original guidelines.
module GuidelinesCorpus
  CHUNKS = [
    # ── HbA1c / fasting glucose ──────────────────────────────────────────
    {
      source: "ADA 2024 Standards of Care",
      markers: %w[hba1c fasting_glucose],
      keywords: %w[diabetes glucose sugar hba1c a1c blood sugar prediabetes diabetic],
      text: "HbA1c < 5.7% is normal; 5.7–6.4% indicates prediabetes; ≥ 6.5% confirms diabetes. Fasting plasma glucose: < 100 mg/dL normal, 100–125 prediabetes, ≥ 126 diabetes. Lifestyle change (≥ 7% body weight loss, 150 min/week activity) reduces progression to diabetes by ~58% over 3 years."
    },
    {
      source: "ADA 2024 — Nutrition Therapy",
      markers: %w[hba1c fasting_glucose],
      keywords: %w[diet meal eat food carb plate breakfast lunch dinner],
      text: "For people with elevated A1c: emphasize non-starchy vegetables, minimize added sugars and refined grains, prefer whole foods, and individualize carbohydrate intake (track grams per meal). The 'plate method' — half non-starchy veg, quarter lean protein, quarter whole grains — is a simple practical default."
    },

    # ── LDL / cholesterol / cardiovascular ───────────────────────────────
    {
      source: "AHA/ACC 2018 Cholesterol Guideline",
      markers: %w[ldl total_cholesterol triglycerides hdl],
      keywords: %w[cholesterol ldl hdl triglyceride lipid heart cardiac cardiovascular],
      text: "Optimal LDL < 100 mg/dL; near-optimal 100–129; borderline 130–159; high ≥ 160. HDL < 40 (men) or < 50 (women) is a risk factor; ≥ 60 is protective. Triglycerides < 150 normal. A 1% LDL reduction lowers cardiovascular event risk roughly 1%."
    },
    {
      source: "AHA — Heart-Healthy Eating",
      markers: %w[ldl total_cholesterol triglycerides],
      keywords: %w[cholesterol ldl heart diet fat saturated trans oil ghee butter],
      text: "Replace saturated and trans fats with mono- and polyunsaturated fats (olive oil, nuts, fatty fish). Aim for ≥ 25 g soluble fiber/day (oats, beans, fruit). Limit refined carbohydrates and sugar-sweetened beverages — they raise triglycerides. 30–60 min moderate activity 5×/week typically lowers LDL 5–10%."
    },

    # ── Vitamin D ─────────────────────────────────────────────────────────
    {
      source: "Endocrine Society 2024",
      markers: %w[vitamin_d],
      keywords: %w[vitamin d deficiency sun bone immunity],
      text: "Serum 25(OH)D < 20 ng/mL is deficient; 20–29 insufficient; 30–100 sufficient. For deficiency, supplementation of 1,000–2,000 IU/day cholecalciferol typically restores levels in 8–12 weeks; recheck after 3 months. Brief midday sun (10–20 min, arms/legs exposed) supports endogenous synthesis."
    },

    # ── Vitamin B12 ───────────────────────────────────────────────────────
    {
      source: "British Society for Haematology 2024",
      markers: %w[vitamin_b12],
      keywords: %w[b12 vegetarian vegan fatigue tingling neuropathy],
      text: "Serum B12 < 200 pg/mL is deficient; 200–400 borderline. Vegetarians and vegans, older adults, and those on metformin or PPIs are at higher risk. Oral cyanocobalamin 1,000 mcg/day is effective for most; injections only when malabsorption is suspected."
    },

    # ── TSH / thyroid ─────────────────────────────────────────────────────
    {
      source: "ATA 2014 Hypothyroidism Guidelines",
      markers: %w[tsh],
      keywords: %w[thyroid tsh hypothyroid hyperthyroid weight fatigue],
      text: "Reference TSH 0.4–4.0 mIU/L (lab-specific). Subclinical hypothyroidism: TSH 4.0–10 with normal free T4 — repeat at 6–8 weeks before treating. Overt hypothyroidism: TSH > 10 or T4 low — levothyroxine indicated."
    },

    # ── Hemoglobin / iron ────────────────────────────────────────────────
    {
      source: "WHO Anemia Cutoffs",
      markers: %w[hemoglobin],
      keywords: %w[hemoglobin anemia iron tired pale fatigue],
      text: "Anemia: Hb < 13.0 g/dL (men) or < 12.0 g/dL (women, non-pregnant). Mild anemia rarely symptomatic; moderate (8–11) often causes fatigue. First-line workup: ferritin, B12, folate. Iron-rich foods include red meat, lentils, leafy greens; pair with vitamin C to enhance absorption."
    },

    # ── Exercise / physical activity ──────────────────────────────────────
    {
      source: "WHO 2020 Physical Activity Guidelines",
      markers: %w[hba1c ldl total_cholesterol triglycerides hdl],
      keywords: %w[exercise walk run gym workout active sedentary cardio steps],
      text: "Adults: 150–300 min/week moderate aerobic OR 75–150 min vigorous, plus 2 days/week of muscle-strengthening. Even short bouts count — a 10-min post-meal walk meaningfully blunts post-prandial glucose."
    },

    # ── Sleep ─────────────────────────────────────────────────────────────
    {
      source: "AASM/SRS Consensus 2015",
      markers: %w[hba1c],
      keywords: %w[sleep insomnia tired rest awake bed],
      text: "Adults need 7–9 hours/night for optimal cardiometabolic health. Chronic short sleep (< 6 h) raises HbA1c, weight, and blood pressure. Maintain a consistent wake time, dim screens 60 min before bed, and keep caffeine before 2 pm."
    },

    # ── Stress ────────────────────────────────────────────────────────────
    {
      source: "APA Stress in America 2023",
      markers: %w[],
      keywords: %w[stress anxious anxiety worry pressure],
      text: "Chronic stress elevates cortisol, which can raise blood glucose, blood pressure, and abdominal fat. Brief daily mindfulness (5–10 min), aerobic exercise, and adequate sleep are first-line. Persistent symptoms warrant a clinician's input."
    },

    # ── ICMR-India regional context ───────────────────────────────────────
    {
      source: "ICMR-NIN Dietary Guidelines for Indians 2024",
      markers: %w[hba1c ldl total_cholesterol vitamin_b12 vitamin_d],
      keywords: %w[indian rice dal roti chapati ghee idli dosa breakfast],
      text: "For Indian dietary patterns: replace half the refined-rice/wheat staple with millets, whole-wheat or unpolished rice. Limit ghee/butter to ≤ 15 g/day. Include 1 portion of legumes/dal at every main meal for protein, and a fruit + nuts handful daily. Vegetarians benefit from fortified foods or B12 supplementation."
    }
  ].freeze
end
