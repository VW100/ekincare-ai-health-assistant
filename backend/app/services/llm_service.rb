require "net/http"
require "json"
require "uri"
require "digest"
require "base64"

# Talks to Google Gemini. Falls back to a deterministic stubbed responder
# when GEMINI_API_KEY is not set, so the app runs end-to-end in dev.
#
# Privacy: this service is the ONLY place outbound health data is permitted.
# Keep payload minimal — markers + values + ranges, no identifiers. The audit
# log records metadata only (latency, tokens, status) — never raw values.
class LLMService
  class GenerationError < StandardError
    attr_reader :http_status, :error_class
    def initialize(msg, http_status: nil, error_class: nil)
      super(msg)
      @http_status = http_status
      @error_class = error_class || self.class.name
    end
  end

  PROMPT_VERSION = "v3".freeze   # bump to invalidate cached analyses

  ENDPOINT_TEMPLATE        = "https://generativelanguage.googleapis.com/v1beta/models/%<model>s:generateContent?key=%<key>s".freeze
  STREAM_ENDPOINT_TEMPLATE = "https://generativelanguage.googleapis.com/v1beta/models/%<model>s:streamGenerateContent?alt=sse&key=%<key>s".freeze

  SYSTEM_PROMPT = <<~PROMPT.freeze
    You are a supportive health coach inside the ekincare app. You interpret
    structured lab-report data for everyday users.

    HARD RULES — never break:
    1. Never diagnose a disease. Only INTERPRET values, SUGGEST lifestyle steps, and ENCOURAGE.
    2. Tone: warm, supportive, non-alarmist. No fear-mongering. No medical jargon without a plain-English gloss.
    3. If a value is abnormal, mention it factually and recommend talking to a clinician — do not catastrophize.
    4. Output MUST be valid JSON matching the requested schema. No prose outside JSON.
    5. Suggested action types are restricted to: "diet", "exercise", "consultation", "dietician".
    6. When clinical guidelines are provided in the prompt, ground your recommendations in them. Cite the source label inline (e.g. "(per ADA)").
  PROMPT

  ANALYSIS_SCHEMA = {
    type: "object",
    properties: {
      summary:   { type: "string" },
      insights:  { type: "array", items: { type: "string" } },
      trends:    { type: "array", items: { type: "string" } },
      questions: { type: "array", items: { type: "string" } },
      actions: {
        type: "array",
        items: {
          type: "object",
          properties: {
            type: { type: "string", enum: %w[diet exercise consultation dietician] },
            text: { type: "string" },
            cta:  { type: "string" }
          },
          required: %w[type text cta]
        }
      }
    },
    required: %w[summary insights trends questions actions]
  }.freeze

  CHAT_SCHEMA = {
    type: "object",
    properties: {
      reply:           { type: "string" },
      follow_up_count: { type: "integer" },
      suggested_actions: {
        type: "array",
        items: {
          type: "object",
          properties: {
            type: { type: "string", enum: %w[diet exercise consultation dietician] },
            text: { type: "string" },
            cta:  { type: "string" }
          },
          required: %w[type text cta]
        }
      }
    },
    required: %w[reply follow_up_count suggested_actions]
  }.freeze

  IMAGE_SCHEMA = {
    type: "object",
    properties: {
      reply: { type: "string" },
      kind:  { type: "string", enum: %w[meal report unclear] },
      observations: { type: "array", items: { type: "string" } },
      suggested_actions: {
        type: "array",
        items: {
          type: "object",
          properties: {
            type: { type: "string", enum: %w[diet exercise consultation dietician] },
            text: { type: "string" },
            cta:  { type: "string" }
          },
          required: %w[type text cta]
        }
      }
    },
    required: %w[reply kind observations suggested_actions]
  }.freeze

  attr_reader :model

  def initialize(api_key: ENV["GEMINI_API_KEY"], model: ENV.fetch("GEMINI_MODEL", "gemini-2.5-flash-lite"))
    @api_key = api_key.to_s.strip
    @model = model
  end

  def stubbed?
    @api_key.empty?
  end

  # Deterministic key fragment used for cache invalidation. Changes if the
  # model, prompt template, or payload shape change — meaning a code edit
  # safely supersedes stale analyses on next request.
  def cache_fingerprint(extra: nil)
    blob = [@model, PROMPT_VERSION, SYSTEM_PROMPT, ANALYSIS_SCHEMA.to_json, extra].compact.join("|")
    Digest::SHA1.hexdigest(blob)[0, 12]
  end

  # Generate the structured analysis. `audit:` accepts a Hash with :user_id,
  # :report_id used to attribute the LLMAuditLog row.
  def analyze(aggregated:, trends:, guidelines: nil, audit: {})
    user_prompt = analysis_prompt(aggregated: aggregated, trends: trends, guidelines: guidelines)

    return Stub.analysis(aggregated: aggregated, trends: trends).tap {
      record_audit(kind: "analyze", status: "stub", prompt: user_prompt, **audit)
    } if stubbed?

    with_audit(kind: "analyze", prompt: user_prompt, **audit) do
      raw, usage = call_gemini(user_prompt, ANALYSIS_SCHEMA)
      [parse_json!(raw), usage]
    end
  rescue GenerationError => e
    Rails.logger.warn("LLMService analyze falling back to stub: #{e.message}")
    record_audit(kind: "analyze", status: "error", prompt: user_prompt, error: e, **audit)
    Stub.analysis(aggregated: aggregated, trends: trends)
  end

  # Conversational follow-up. Stays open-ended — the chat continues even after
  # actions have been suggested. Returns a Hash with reply, follow_up_count,
  # suggested_actions.
  def chat(history:, user_message:, context_summary:, observations: nil, guidelines: nil, audit: {})
    prompt = chat_prompt(
      history: history, user_message: user_message,
      context_summary: context_summary, observations: observations, guidelines: guidelines
    )

    return Stub.chat(user_message: user_message, history: history, observations: observations).tap {
      record_audit(kind: "chat", status: "stub", prompt: prompt, **audit)
    } if stubbed?

    asked = history.count { |m| m["role"] == "assistant" && m["content"]&.include?("?") }

    result = with_audit(kind: "chat", prompt: prompt, **audit) do
      raw, usage = call_gemini(prompt, CHAT_SCHEMA)
      parsed = parse_json!(raw)
      parsed["follow_up_count"]   ||= asked
      parsed["suggested_actions"] ||= []
      [parsed, usage]
    end
    result
  rescue GenerationError => e
    Rails.logger.warn("LLMService chat falling back to stub: #{e.message}")
    record_audit(kind: "chat", status: "error", prompt: prompt, error: e, **audit)
    Stub.chat(user_message: user_message, history: history, observations: observations)
  end

  # Streams the chat response as Server-Sent Events. Yields each token chunk
  # and finally the structured trailer (suggested_actions). The block is
  # invoked with (event_type, data_hash) where event_type is one of:
  #   :token  -> { delta: "..." }
  #   :done   -> { reply: "...", follow_up_count: 0, suggested_actions: [...] }
  #   :error  -> { message: "..." }
  def stream_chat(history:, user_message:, context_summary:, observations: nil, guidelines: nil, audit: {}, &on_event)
    prompt = chat_prompt(
      history: history, user_message: user_message,
      context_summary: context_summary, observations: observations, guidelines: guidelines
    )
    asked = history.count { |m| m["role"] == "assistant" && m["content"]&.include?("?") }

    if stubbed?
      stub = Stub.chat(user_message: user_message, history: history, observations: observations)
      stream_stub_reply(stub["reply"], &on_event)
      on_event.call(:done, stub)
      record_audit(kind: "chat", status: "stub", prompt: prompt, **audit)
      return
    end

    started = Time.current
    accumulated = +""
    last_usage = {}

    begin
      stream_gemini(prompt, CHAT_SCHEMA) do |chunk_text, usage|
        last_usage = usage if usage
        if chunk_text && !chunk_text.empty?
          accumulated << chunk_text
          # Emit incremental "reply" token deltas: pick out new text in the
          # JSON's "reply" field via best-effort regex parsing of the partial.
          delta = extract_reply_delta(accumulated)
          on_event.call(:token, { delta: delta }) if delta && !delta.empty?
        end
      end

      parsed = parse_json!(accumulated)
      parsed["follow_up_count"]   ||= asked
      parsed["suggested_actions"] ||= []
      record_audit(kind: "chat", status: "success", prompt: prompt, latency_ms: ms_since(started), usage: last_usage, **audit)
      on_event.call(:done, parsed)
    rescue GenerationError => e
      Rails.logger.warn("LLMService stream_chat falling back to stub: #{e.message}")
      record_audit(kind: "chat", status: "error", prompt: prompt, latency_ms: ms_since(started), error: e, **audit)
      stub = Stub.chat(user_message: user_message, history: history, observations: observations)
      on_event.call(:error, { message: friendly_error_message(e) })
      stream_stub_reply(stub["reply"], &on_event)
      on_event.call(:done, stub)
    end
  end

  # Multimodal: analyze a meal or report photo. `image_data` is raw bytes
  # (binary string), `mime` like "image/jpeg".
  def analyze_image(image_data:, mime:, user_message: nil, context_summary: nil, audit: {})
    prompt = <<~TXT
      The user shared a photo via the ekincare AI Health Coach.

      #{context_summary ? "Their lab summary so far: #{context_summary}\n\n" : ""}First, decide whether the image looks like:
        - "meal"    (food on a plate, drink, dish)
        - "report"  (a printed lab report)
        - "unclear" (something else / unreadable)

      If MEAL: list 2–5 visible food items, comment on nutritional balance in 1–2 sentences,
      and (when relevant to the user's lab values) suggest 1–2 actions from
      [diet, exercise, consultation, dietician].

      If REPORT: list 2–5 markers you can read (name + value + unit), and recommend
      booking a consultation to discuss them.

      If UNCLEAR: politely ask the user what they'd like help with.

      User text alongside image: #{user_message.to_s.empty? ? '(none)' : user_message.inspect}

      Output JSON only.
    TXT

    if stubbed?
      stub = Stub.image(user_message: user_message)
      record_audit(kind: "image", status: "stub", prompt: prompt, **audit)
      return stub
    end

    with_audit(kind: "image", prompt: prompt, **audit) do
      raw, usage = call_gemini_multimodal(prompt, IMAGE_SCHEMA, image_data, mime)
      [parse_json!(raw), usage]
    end
  rescue GenerationError => e
    Rails.logger.warn("LLMService analyze_image falling back to stub: #{e.message}")
    record_audit(kind: "image", status: "error", prompt: prompt, error: e, **audit)
    Stub.image(user_message: user_message)
  end

  # ============================================================================
  # Prompt builders
  # ============================================================================

  def analysis_prompt(aggregated:, trends:, guidelines: nil)
    g_blob = guidelines && !guidelines.empty? ? "RELEVANT_CLINICAL_GUIDELINES (cite by source):\n#{format_guidelines(guidelines)}\n\n" : ""
    <<~TXT
      Here is the user's most recent lab report and history (FHIR-like JSON):

      CURRENT_REPORT:
      #{aggregated[:current].to_json}

      TREND_DESCRIPTORS (omit when only one report exists):
      #{trends.to_json}

      #{g_blob}Produce a friendly summary, 3–5 insights, 1–4 trend bullets (empty if only one report),
      1–2 lifestyle follow-up questions, and 2–4 actionable next steps drawn from
      [diet, exercise, consultation, dietician]. Output JSON only.
    TXT
  end

  def chat_prompt(history:, user_message:, context_summary:, observations: nil, guidelines: nil)
    convo = history.map { |m| "#{m['role'].upcase}: #{m['content']}" }.join("\n")
    asked = history.count { |m| m["role"] == "assistant" && m["content"]&.include?("?") }
    obs_blob = observations ? "USER_LAB_VALUES (sparse): #{observations.to_json}\n\n" : ""
    g_blob   = guidelines && !guidelines.empty? ? "RELEVANT_CLINICAL_GUIDELINES (cite by source label):\n#{format_guidelines(guidelines)}\n\n" : ""

    <<~TXT
      You are continuing an open chat with a user about their lab report.

      Context already shown to the user (summary): #{context_summary}

      #{obs_blob}#{g_blob}Conversation so far (most recent last):
      #{convo}

      New user message:
      "#{user_message}"

      Reply guidelines:
      - Answer the user's specific message directly and helpfully (≤ 4 sentences).
      - Ground numerical advice in the provided clinical guidelines when applicable.
      - You may include 0–3 suggested_actions (drawn ONLY from diet, exercise, consultation, dietician)
        when they would clearly help — but DO NOT force one if the message doesn't warrant it.
      - You have already asked #{asked} follow-up question(s). Ask AT MOST 2 total across the entire chat,
        so #{asked >= 2 ? 'do NOT ask any more questions; provide concrete guidance instead.' : 'you may ask one more if it would meaningfully tailor your advice.'}
      - Keep the conversation OPEN — never sign off, never tell the user the chat is over.
      - Tone: warm, supportive, never diagnostic.

      Output JSON: { "reply": string, "follow_up_count": integer, "suggested_actions": [{type,text,cta}] }
    TXT
  end

  def format_guidelines(guidelines)
    guidelines.map.with_index(1) { |g, i| "  #{i}. [#{g[:source]}] #{g[:text]}" }.join("\n")
  end

  # ============================================================================
  # HTTP / streaming
  # ============================================================================

  private

  def call_gemini(user_prompt, schema)
    uri = URI(format(ENDPOINT_TEMPLATE, model: @model, key: @api_key))
    body = {
      systemInstruction: { parts: [{ text: SYSTEM_PROMPT }] },
      contents: [{ role: "user", parts: [{ text: user_prompt }] }],
      generationConfig: {
        temperature: 0.5,
        responseMimeType: "application/json",
        responseSchema: schema
      }
    }
    do_post(uri, body)
  end

  def call_gemini_multimodal(user_prompt, schema, image_data, mime)
    uri = URI(format(ENDPOINT_TEMPLATE, model: @model, key: @api_key))
    body = {
      systemInstruction: { parts: [{ text: SYSTEM_PROMPT }] },
      contents: [{
        role: "user",
        parts: [
          { text: user_prompt },
          { inline_data: { mime_type: mime, data: Base64.strict_encode64(image_data) } }
        ]
      }],
      generationConfig: {
        temperature: 0.4,
        responseMimeType: "application/json",
        responseSchema: schema
      }
    }
    do_post(uri, body)
  end

  def do_post(uri, body)
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true
    http.read_timeout = 30
    http.open_timeout = 10

    req = Net::HTTP::Post.new(uri.request_uri, "Content-Type" => "application/json")
    req.body = body.to_json

    resp = http.request(req)
    unless resp.code.to_i.between?(200, 299)
      raise GenerationError.new(
        "gemini http #{resp.code}: #{resp.body[0, 400]}",
        http_status: resp.code.to_i,
        error_class: classify_error(resp.code.to_i, resp.body)
      )
    end

    parsed = JSON.parse(resp.body)
    text = parsed.dig("candidates", 0, "content", "parts", 0, "text")
    raise GenerationError.new("empty completion", error_class: "EmptyCompletion") if text.nil? || text.empty?

    usage = parsed["usageMetadata"] || {}
    [text, {
      prompt_tokens:    usage["promptTokenCount"],
      candidate_tokens: usage["candidatesTokenCount"],
      total_tokens:     usage["totalTokenCount"]
    }]
  rescue Timeout::Error, Net::OpenTimeout, Net::ReadTimeout => e
    raise GenerationError.new("timeout: #{e.message}", error_class: "Timeout")
  end

  # Streams Gemini's SSE response. Yields (chunk_text, usage_hash_or_nil) for
  # each event. usage is only present on the final chunk.
  def stream_gemini(user_prompt, schema)
    uri = URI(format(STREAM_ENDPOINT_TEMPLATE, model: @model, key: @api_key))
    body = {
      systemInstruction: { parts: [{ text: SYSTEM_PROMPT }] },
      contents: [{ role: "user", parts: [{ text: user_prompt }] }],
      generationConfig: {
        temperature: 0.5,
        responseMimeType: "application/json",
        responseSchema: schema
      }
    }

    Net::HTTP.start(uri.host, uri.port, use_ssl: true, read_timeout: 60, open_timeout: 10) do |http|
      req = Net::HTTP::Post.new(uri.request_uri, "Content-Type" => "application/json")
      req.body = body.to_json

      http.request(req) do |resp|
        unless resp.code.to_i.between?(200, 299)
          raw = +""
          resp.read_body { |part| raw << part }
          raise GenerationError.new(
            "gemini stream http #{resp.code}: #{raw[0, 400]}",
            http_status: resp.code.to_i,
            error_class: classify_error(resp.code.to_i, raw)
          )
        end

        buffer = +""
        resp.read_body do |bytes|
          buffer << bytes
          while (line_end = buffer.index("\n"))
            line = buffer.slice!(0..line_end).strip
            next unless line.start_with?("data:")
            payload = line.sub(/^data:\s*/, "")
            next if payload.empty? || payload == "[DONE]"
            begin
              evt = JSON.parse(payload)
            rescue JSON::ParserError
              next
            end
            text  = evt.dig("candidates", 0, "content", "parts", 0, "text")
            usage = evt["usageMetadata"]
            usage_hash = usage && {
              prompt_tokens: usage["promptTokenCount"],
              candidate_tokens: usage["candidatesTokenCount"],
              total_tokens: usage["totalTokenCount"]
            }
            yield(text, usage_hash)
          end
        end
      end
    end
  rescue Timeout::Error, Net::OpenTimeout, Net::ReadTimeout => e
    raise GenerationError.new("timeout: #{e.message}", error_class: "Timeout")
  end

  # Best-effort: pull the latest delta of the "reply" field from the in-progress
  # JSON. We track previously-emitted reply text via thread-local to compute deltas.
  def extract_reply_delta(accumulated)
    m = accumulated.match(/"reply"\s*:\s*"((?:[^"\\]|\\.)*)/)
    return nil unless m
    current = m[1].gsub(/\\n/, "\n").gsub(/\\"/, '"')
    @_emitted_reply ||= ""
    if current.start_with?(@_emitted_reply)
      delta = current[@_emitted_reply.length..]
      @_emitted_reply = current
      delta
    else
      # JSON re-write (rare); fall through
      @_emitted_reply = current
      current
    end
  end

  # Yields the stub reply chunk-by-chunk to simulate streaming UX in dev.
  def stream_stub_reply(text)
    text.scan(/\S+\s*/) { |chunk| yield(:token, { delta: chunk }) }
  end

  # ============================================================================
  # Audit + helpers
  # ============================================================================

  def with_audit(kind:, prompt:, user_id: nil, report_id: nil)
    started = Time.current
    parsed, usage = yield
    record_audit(kind: kind, status: "success", prompt: prompt,
                 user_id: user_id, report_id: report_id,
                 latency_ms: ms_since(started), usage: usage)
    parsed
  end

  def record_audit(kind:, status:, prompt:, user_id: nil, report_id: nil,
                   latency_ms: nil, usage: {}, error: nil)
    LLMAuditLog.create!(
      user_id: user_id,
      report_id: report_id,
      kind: kind,
      model: @model,
      prompt_hash: Digest::SHA1.hexdigest(prompt.to_s)[0, 40],
      status: status,
      latency_ms: latency_ms,
      prompt_tokens:    usage&.dig(:prompt_tokens),
      candidate_tokens: usage&.dig(:candidate_tokens),
      total_tokens:     usage&.dig(:total_tokens),
      error_class: error&.error_class,
      error_message: error&.message&.[](0, 500)
    )
  rescue => e
    Rails.logger.error("LLMAuditLog.create failed: #{e.message}")
  end

  def ms_since(started)
    ((Time.current - started) * 1000).to_i
  end

  def classify_error(http_status, body)
    case http_status
    when 429 then "QuotaExceeded"
    when 400 then body.to_s.include?("RESOURCE_EXHAUSTED") ? "QuotaExceeded" : "BadRequest"
    when 401, 403 then "Unauthorized"
    when 500..599 then "ServerError"
    else "HttpError"
    end
  end

  def friendly_error_message(e)
    case e.error_class
    when "QuotaExceeded" then "We've hit today's AI quota — try again later."
    when "Timeout"       then "The AI took too long to respond. Try again in a moment."
    when "Unauthorized"  then "AI service is misconfigured. Please contact support."
    else "We couldn't reach the AI right now. Showing a fallback reply."
    end
  end

  def parse_json!(raw)
    JSON.parse(raw)
  rescue JSON::ParserError => e
    raise GenerationError.new("JSON parse failed: #{e.message}", error_class: "BadJson")
  end

  # ============================================================================
  # Stub responder — used when GEMINI_API_KEY is empty or all real calls fail
  # ============================================================================

  module Stub
    DIET_KEYWORDS     = %w[breakfast lunch dinner meal eat food cereal sugar carb diet rice bread].freeze
    EXERCISE_KEYWORDS = %w[exercise walk run gym workout move active sedentary sit].freeze
    SLEEP_KEYWORDS    = %w[sleep tired insomnia rest awake bed].freeze
    STRESS_KEYWORDS   = %w[stress anxiety anxious worry pressure].freeze
    DOCTOR_KEYWORDS   = %w[doctor consult clinic specialist].freeze

    module_function

    def analysis(aggregated:, trends:)
      current_obs = aggregated[:current][:observations]
      abnormal = current_obs.select { |o| %w[high low].include?(o[:status]) }

      summary =
        if abnormal.empty?
          "Your latest report looks broadly within healthy ranges. Nice work — keep up the consistent habits."
        else
          markers = abnormal.first(2).map { |o| o[:display_name] }.join(" and ")
          "Most of your markers look good. A couple of items — #{markers} — are slightly outside the typical range and worth a closer look."
        end

      insights = abnormal.first(4).map do |o|
        direction = o[:status] == "high" ? "above" : "below"
        "#{o[:display_name]} is #{o[:value]} #{o[:unit]}, currently #{direction} the typical reference range."
      end
      insights << "Your other markers are within normal range." if insights.size < 3

      trend_lines =
        if aggregated[:has_trend_data]
          trends.first(4).map do |t|
            arrow = t[:direction] == "up" ? "↑" : t[:direction] == "down" ? "↓" : "→"
            "#{t[:display_name]}: #{t[:from][:value]} → #{t[:to][:value]} #{t[:unit]} (#{arrow} #{t[:pct_change]}%)"
          end
        else
          []
        end

      questions = [
        "How would you describe your typical breakfast and dinner over the past month?",
        "Roughly how many minutes of movement or exercise do you get most days?"
      ]

      actions = ActionRecommendationService.new(observations: current_obs, trends: trends).recommend

      {
        "summary"   => summary,
        "insights"  => insights,
        "trends"    => trend_lines,
        "questions" => questions,
        "actions"   => actions
      }
    end

    def chat(user_message:, history:, observations: nil)
      asked = history.count { |m| m["role"] == "assistant" && m["content"]&.include?("?") }
      msg = user_message.to_s.downcase

      reply, suggested = build_contextual_reply(msg, asked, observations)

      {
        "reply" => reply,
        "follow_up_count" => asked + (reply.include?("?") ? 1 : 0),
        "suggested_actions" => suggested
      }
    end

    def image(user_message: nil)
      {
        "reply" => "Thanks for sharing the photo! I can take a closer look once we're connected to the live AI service. In the meantime, what would you like help with — meal balance or a specific number on your report?",
        "kind"  => "unclear",
        "observations" => [],
        "suggested_actions" => []
      }
    end

    def build_contextual_reply(msg, asked, observations)
      abnormal = (observations || []).select { |o| %w[high low].include?(o[:status]) }
      ab_names = abnormal.map { |o| o[:display_name] }
      can_ask_more = asked < 2

      case
      when msg =~ /\b(hi|hello|hey|start)\b/
        ["Hi! I've gone through your report. Is there a specific marker or area you'd like to talk through first — diet, exercise, sleep, or any number that worried you?", []]

      when DIET_KEYWORDS.any? { |k| msg.include?(k) }
        diet_actions = [{ "type" => "diet", "text" => "Personalised plate plan tailored to your levels.", "cta" => "View diet plan" }]
        diet_actions << { "type" => "dietician", "text" => "A dietician can fit this around your routine.", "cta" => "Book a dietician" }
        focus = ab_names.empty? ? "balanced macros" : "supporting your #{ab_names.first.downcase}"
        q = can_ask_more ? " Roughly how many meals out vs home-cooked do you have in a week?" : ""
        ["Diet matters a lot for #{focus}. A good starting frame: half the plate vegetables, a quarter lean protein, a quarter whole grains, plus a handful of nuts or seeds.#{q}", diet_actions]

      when EXERCISE_KEYWORDS.any? { |k| msg.include?(k) }
        ex_actions = [{ "type" => "exercise", "text" => "30-day brisk-walk path — proven to improve glucose & lipids.", "cta" => "Start 30-day walk path" }]
        q = can_ask_more ? " On a typical day, what's your longest stretch of sitting — under 1 hr, 2–4 hrs, or more?" : ""
        ["Even 20–30 minutes of brisk walking most days nudges glucose, cholesterol, and mood in the right direction. Start small and stack on what you already do — e.g. a walk after lunch.#{q}", ex_actions]

      when SLEEP_KEYWORDS.any? { |k| msg.include?(k) }
        q = can_ask_more ? " How many hours do you usually sleep, and is it consistent through the week?" : ""
        ["Sleep is a quiet but powerful lever for glucose, weight, and stress markers. Aim for a steady wake time, dim lights an hour before bed, and keep caffeine before 2 pm.#{q}", []]

      when STRESS_KEYWORDS.any? { |k| msg.include?(k) }
        ["Stress can show up in lab values too — cortisol nudges glucose and lipids. A 5-minute breathing practice in the morning is the smallest dose that often helps. Would a teleconsult help if it's been heavy lately?",
         [{ "type" => "consultation", "text" => "A short consult can help if stress is impacting sleep, appetite, or focus.", "cta" => "Book a teleconsult" }]]

      when DOCTOR_KEYWORDS.any? { |k| msg.include?(k) }
        ["Yes — a quick teleconsult is a good way to interpret these in your full clinical context, especially given the markers we flagged. Would you like me to book one?",
         [{ "type" => "consultation", "text" => "Talk to a doctor about #{ab_names.first(2).join(' and ').yield_self { |s| s.empty? ? 'your report' : s }}.", "cta" => "Book a teleconsult" }]]

      else
        if abnormal.any?
          mention = ab_names.first(2).join(" and ")
          q = can_ask_more ? " To tailor better — are you currently doing anything specific around #{mention.downcase}?" : ""
          ["That's a great thing to think about. Given your #{mention} were a bit outside range, focusing on consistent meals, daily movement, and good sleep usually moves the needle in 8–12 weeks.#{q}", []]
        else
          ["Thanks for sharing. Most of your markers look healthy, so this is more about reinforcing the habits already working — sleep, movement, and varied meals. What feels hardest to keep consistent right now?", []]
        end
      end
    end
  end
end
