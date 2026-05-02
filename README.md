# ekincare AI Health Assistant

A proof-of-concept AI Health Coach built into the ekincare app. Tap **Analyze Report** on any lab report and get:

- a friendly, plain-English summary grounded in clinical guidelines (ADA, AHA, WHO, ICMR-NIN)
- 3–4 trend charts with **forecasts** ("at this rate, your HbA1c reaches normal by Nov 2026")
- a **streaming chat** that answers follow-ups, never closes, and surfaces the right next step inline
- contextual action chips (book a doctor, see a dietician, start a 14-day diet plan, start a 30-day walk path)
- a **per-marker drill-down** with educational content + the guideline chunks that apply
- **photo input** — share a meal or paper-report image, get an AI-grounded reply

> ⚠️ This is a proof of concept, not a medical device. Output is for education and is not a substitute for professional medical advice.

---

## Quick start (TL;DR)

```bash
# 1. Backend  ─ Rails 7 + SQLite + ActiveJob :async
cd backend
cp .env.example .env             # (optional) paste your Gemini key
bundle install
bin/rails db:setup               # creates DB + runs migrations + seeds
bin/rails s                      # http://localhost:3000

# 2. Frontend ─ Vite + React + TS + Tailwind + Recharts (separate terminal)
cd frontend
cp .env.example .env
npm install
npm run dev                      # http://localhost:5173
```

Open http://localhost:5173 → **Health** tab → **Medical Reports** → tap any report → **Analyze Report with AI**.

The app runs **end-to-end with no API key** — `LLMService` falls back to a deterministic offline stub. Drop a free Gemini key into `backend/.env` to switch on real AI responses.

---

## Demo flow

| Step | Where | What you see |
|---|---|---|
| 1 | Bottom-tab **Health** | Medical Reports / Prescriptions / Health Profile / etc |
| 2 | **Medical Reports** | List of your reports with abnormal-marker badges |
| 3 | Tap a report | Full results table — each row is tappable |
| 4 | Tap a row (e.g. HbA1c) | **Per-marker drill-down**: what it means, history chart with forecast, applicable guideline excerpts |
| 5 | Tap **Analyze Report with AI** | Consent prompt (first time only) |
| 6 | Grant consent | Skeleton loader while AI grounds its reply in guidelines |
| 7 | Modal opens | Summary, trend bullets, 3–4 charts with **"improving" / "watch" / "on track"** badges and forecast ETAs |
| 8 | Chat opener | Greets you with summary + first follow-up question + 3 starter action chips |
| 9 | Type "is 6.2 hba1c worrying" | **Tokens stream live**, reply cites *"(5.7%–6.4%) per ADA 2024"*, action chips appear inline |
| 10 | Tap a chip | Routes to a dedicated action destination page (consultation / dietician / diet plan / walk path) |
| 11 | Tap the camera icon | Upload a meal photo — Gemini Vision describes what it sees and tailors advice to your lab values |

UI mockups for tabs 1–4 are in [`UI_example/`](UI_example/).

---

## Tech stack

| Layer | What | Why |
|-------|------|-----|
| Backend | Rails 7.1 (API mode), SQLite, ActiveJob (`:async`), Puma | Fast to ship, zero-install demo. Swap to Postgres + Sidekiq for production (3-line change — see [Postgres + Redis migration path](#postgres--redis-migration-path)) |
| Frontend | Vite + React 18 + TypeScript, Tailwind, Recharts, react-router | Fast HMR, mobile-width layout that mirrors the ekincare iOS app |
| LLM | Google Gemini 2.5 Flash Lite via REST | Generous free tier, native JSON-mode + structured-output schema, multimodal |
| Streaming | Server-Sent Events via `ActionController::Live` ↔ Gemini `:streamGenerateContent?alt=sse` | Simpler than WebSockets, plays well with Rails request lifecycle |
| RAG | Hand-curated guideline corpus + keyword-weighted retriever | For ~12 chunks, simpler and more auditable than a vector DB. Swap to pgvector when corpus > 100 chunks |
| Tests | RSpec, VCR cassettes, WebMock | Tests run offline in CI without burning Gemini quota |
| CI | GitHub Actions | rspec + tsc + vite build + bundle-size budget on every PR |

---

## Architecture

See [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) for the full diagram + request flows.

```
React mobile-web ──► Rails API ──► Gemini (only egress for health data)
                       │
                       ├─ ActiveJob :async  → AnalyzeReportJob
                       ├─ ActionController::Live → SSE chat tokens
                       └─ SQLite             → reports, observations,
                                              chat_messages, analysis_caches,
                                              consents, llm_audit_logs,
                                              analysis_jobs
```

---

## Repository layout

```
.
├── backend/                    # Rails 7 API
│   ├── app/
│   │   ├── controllers/api/v1/ # reports, consents, analysis_jobs, markers
│   │   ├── jobs/               # AnalyzeReportJob
│   │   ├── models/             # User, Report, Observation, Consent, …
│   │   └── services/           # LLMService, GuidelinesRetriever, ForecastService, …
│   ├── db/migrate/             # 6 migrations
│   ├── db/seeds.rb             # 1 user × 3 reports × 10 markers, realistic trends
│   └── spec/                   # rspec + VCR cassettes
│
├── frontend/                   # Vite + React + TS
│   ├── src/
│   │   ├── api/                # typed client + ApiError class
│   │   ├── components/analyze/ # AnalyzeModal + sub-components
│   │   ├── components/layout/  # AppShell + bottom tab bar
│   │   ├── hooks/              # useReportAnalysis (job poll + SSE consumer)
│   │   ├── lib/                # SSE parser, utility helpers
│   │   ├── pages/              # tab pages, ReportDetail, MarkerDetail, action destinations
│   │   └── types/              # TS types matching backend JSON contract
│   └── tailwind.config.js
│
├── docs/
│   ├── ARCHITECTURE.md         # diagrams + request flows
│   ├── PROBLEM_STATEMENT.md    # original brief
│   └── PROJECT_PLAN.md         # build plan + decisions
│
├── .github/workflows/ci.yml    # rspec + tsc + bundle-size budget
├── UI_example/                 # mobile UI screenshots (tabs 1-4)
├── README.md                   # you are here
├── CONTRIBUTING.md
└── SECURITY.md
```

---

## Detailed setup

### Prerequisites

| Tool | Version | Notes |
|------|---------|-------|
| Ruby | 3.2.x | `rbenv install 3.2.11` or via `asdf`/`mise` |
| Node | 20.x | via `nvm install 20` |
| Bundler | ≥ 2.4 | `gem install bundler` |
| SQLite | bundled with Ruby's `sqlite3` gem | no separate install needed in dev |

### 1. Clone & enter

```bash
git clone <your-repo-url> ekincare
cd ekincare
```

### 2. Backend

```bash
cd backend
cp .env.example .env
# (Optional) paste a Gemini API key into .env. Without it, the app uses the
# deterministic offline stub — fully functional for demoing the UX.
# Get a free key at https://aistudio.google.com/apikey
bundle install                         # ~1 min the first time
bin/rails db:create db:migrate db:seed # creates db/development.sqlite3 + 30 observations
bin/rails s -p 3000                    # backend at http://localhost:3000
```

Sanity check: `curl http://localhost:3000/api/v1/health` → `{"status":"ok"}`.

### 3. Frontend

```bash
cd ../frontend
cp .env.example .env
npm install                            # ~30s
npm run dev                            # frontend at http://localhost:5173
```

The Vite dev server proxies `/api/*` to the backend on port 3000 — no CORS issues.

### 4. (Optional) plug in a real Gemini key

```bash
# In backend/.env:
GEMINI_API_KEY=AIza...
GEMINI_MODEL=gemini-2.5-flash-lite     # default; "gemini-2.5-flash" works too
```

Restart the Rails server. Bouncing the key on/off is the easiest way to compare the stub vs live AI responses.

### 5. Run the tests

```bash
# Backend (16 examples — uses VCR cassette to replay any live Gemini calls)
cd backend && bundle exec rspec

# Frontend type-check
cd frontend && npm run lint   # alias for `tsc --noEmit`

# Frontend prod build
cd frontend && npm run build
```

CI runs the same three commands plus a bundle-size budget — see `.github/workflows/ci.yml`.

---

## API reference

All endpoints accept `X-User-Email` (auth shim — replace with your real auth in prod).

| Method | Path | Purpose |
|--------|------|---------|
| `GET`  | `/api/v1/health` | Liveness probe |
| `GET`  | `/api/v1/consents` | Consent status for the current user |
| `POST` | `/api/v1/consents` body `{kind: "ai_analysis"}` | Grant consent |
| `DELETE` | `/api/v1/consents` | Revoke consent |
| `GET`  | `/api/v1/reports` | List reports for the user |
| `GET`  | `/api/v1/reports/:id` | One report + observations |
| `POST` | `/api/v1/reports/:id/analyze` | Returns `{analysis, cached: true}` if cached, otherwise `202 {job_id, status: "pending"}` |
| `GET`  | `/api/v1/jobs/:id` | Poll job status; includes `analysis` payload when completed |
| `POST` | `/api/v1/reports/:id/chat` body `{user_message}` | Non-streaming chat (kept for compat) |
| `POST` | `/api/v1/reports/:id/chat/stream` body `{user_message}` | SSE — `event: token` deltas + `event: done` final payload |
| `POST` | `/api/v1/reports/:id/chat/image` multipart `image` + `user_message` | Multimodal — meal or report photo |
| `GET`  | `/api/v1/reports/:id/chat` | Persisted chat thread |
| `GET`  | `/api/v1/markers/:marker` | Per-marker drill-down: definition, history, forecast, applicable guidelines |

### Locked JSON contract — `/analyze` payload

```jsonc
{
  "summary":   "string",
  "insights":  ["string", "..."],
  "trends":    ["string", "..."],
  "questions": ["string", "..."],          // 1–2 max — the bot self-limits
  "actions":   [{ "type": "diet|exercise|consultation|dietician", "text": "...", "cta": "..." }],
  "chart_series":  [
    {
      "marker": "hba1c",
      "display_name": "HbA1c",
      "unit": "%",
      "ref_low": 4.0,
      "ref_high": 5.6,
      "points": [{ "date": "2025-09-15", "value": 6.8, "status": "high" }, "..."],
      "forecast": { "flag": "improving", "eta_in_range": "2026-11-03", "direction": "falling", "r_squared": 0.998 }
    }
  ],
  "has_trend_data": true,
  "forecasts":      { "<marker>": { "flag": "improving", "eta_in_range": "..." } },
  "guidelines_used": ["ADA 2024 Standards of Care", "AHA — Heart-Healthy Eating", "..."]
}
```

The schema is enforced server-side via Gemini's `responseSchema` (JSON-mode) **and** a server-side parser that retries / falls back to the stub on parse failure.

---

## Verification — confirmed working

Reproduced on a clean Pop!_OS 22.04 VM (Ruby 3.2.11, Node 20.20.2):

```
✓ /health                       {"status":"ok"}
✓ /reports                      3 reports
✓ /reports/3                    10 observations, FHIR-like
✓ /consents                     granted: true
✓ POST /reports/3/analyze       202 {job_id, status:"pending"}      ← async!
✓ /jobs/2                       completed in 1s; payload includes:
                                  forecasts.fasting_glucose.eta_in_range = "2026-06-27"
                                  guidelines_used = [ADA, ADA-Nutrition, AHA, AHA-Heart]
✓ /markers/hba1c                forecast.flag="improving", eta="2026-11-03"
                                guidelines = [ADA, ADA-Nutrition, WHO, AASM/SRS]
✓ /chat/stream                  3 token chunks + done event
                                Gemini cites "(5.7%–6.4%) per ADA 2024" inline
                                suggested_actions inline: [diet, exercise, consultation]
✓ /reports/3/chat               10 persisted messages
✓ Cross-user request            HTTP 401 (auth shim correctly scopes)
✓ Concurrent /analyze (5x)      5×200, 1 cache row (per-key Mutex + unique index)
✓ rspec                         16 examples, 0 failures (offline, cassette replay)
✓ tsc --noEmit                  clean
✓ vite build                    main 244 KB, GraphPanel chunk 378 KB (lazy)
```

---

## Capabilities

| Area | What's in |
|------|-----------|
| Auth | `X-User-Email` shim — replace with JWT/session in prod |
| **Consent gate** | `consents` table; `before_action :require_ai_consent` blocks `/analyze` and `/chat` until granted |
| **Audit log** | `llm_audit_logs` records every outbound LLM call (latency, tokens, status, error class) — never raw values |
| **Cache versioning** | Cache key includes a SHA1 of model + prompt template + payload shape — prompt edits auto-invalidate stale entries |
| **Background jobs** | `AnalyzeReportJob` runs off the request thread (ActiveJob `:async`). Frontend polls `/api/v1/jobs/:id` |
| **Streaming chat** | SSE via `ActionController::Live` + Gemini `streamGenerateContent?alt=sse`. Frontend consumer in `src/lib/sse.ts` |
| **RAG** | `GuidelinesRetriever` over hand-authored ADA / AHA / WHO / ICMR-NIN corpus. Top-k chunks injected into prompt; Gemini cites them inline |
| **Multimodal** | `POST /reports/:id/chat/image` — meal or report photo → Gemini Vision |
| **Forecasting** | `ForecastService` linear regression per marker → `eta_in_range`, `flag` (`improving` / `worsening` / `in_range` / `stable`) |
| **Persisted chat** | `chat_messages` table; `GET /reports/:id/chat` returns the thread |
| **Per-marker drill-down** | `/health/markers/:marker` — what the marker means, history, forecast, applicable guideline excerpts |
| **Action destinations** | Routes: `/actions/{consultation,dietician,diet,walk}` |
| **Error UX** | Typed `ApiError` (network / timeout / quota / consent / unauthorized / server) with retry; quota errors degrade gracefully to stub |
| **Code-split** | Recharts loaded via `React.lazy` — main bundle 244 KB (was 600 KB) |
| **CI** | `.github/workflows/ci.yml` |

---

## Design decisions worth flagging

1. **Strict JSON output, not free text.** Every LLM call uses Gemini's `responseSchema`. The bot can never wander off into freeform medical advice; the schema enumerates allowed action types.

2. **Stub fallback is first-class.** The same module that talks to Gemini ships a deterministic, context-aware offline responder. The whole UI is demoable in a clean clone with no API key — useful for ekincare interviewers, useful for CI, useful when Gemini is degraded.

3. **Cache key is a fingerprint, not a manual version string.** SHA1 over model + prompt template + payload shape. Editing the prompt automatically retires stale cache entries — no manual "bump version" step to forget.

4. **RAG is hand-curated, not embedded.** With ~12 guideline chunks, keyword + marker matching is simpler and more auditable than embeddings. When the corpus passes ~100 chunks, swap in pgvector — the `GuidelinesRetriever` interface stays the same.

5. **Per-marker Mutex, not a global lock.** A global lock would serialise every analyze request. Per-key locks let two users' analyses run in parallel while still preventing duplicate LLM calls when React StrictMode double-fires within a single user's session.

6. **MCP is an interface, not the implementation yet.** `Services::McpClient` is the swap point. The implementation reads from local seeds today; it'll talk to a real MCP server tomorrow with no controller changes.

7. **Privacy-by-design boundaries.** `LLMService` is the only module that makes outbound HTTPS calls with health data. `LLMAuditLog` records metadata only. Rails' `filter_parameters` strips raw values from logs.

---

## Postgres + Redis migration path

This codebase ships with SQLite + in-process locks for zero-install demoability. Production deploys should swap two layers:

### 1. Postgres

```ruby
# backend/Gemfile
- gem "sqlite3", "~> 1.7"
+ gem "pg",      "~> 1.5"
```

```yaml
# backend/config/database.yml
default: &default
  adapter: postgresql
  pool: <%= ENV.fetch("RAILS_MAX_THREADS") { 5 } %>
  url:  <%= ENV["DATABASE_URL"] %>
```

`bundle install && rails db:create db:migrate db:seed`. All migrations are vanilla AR (no SQLite-specific syntax). The `t.json` columns become native `jsonb`.

### 2. Redis

For cross-process safety:

- **Cache**: `config.cache_store = :redis_cache_store, { url: ENV["REDIS_URL"] }`
- **Job queue**: replace the `:async` adapter with `:sidekiq` (or `:solid_queue` for zero-extra-deps queueing on Postgres)
- **Per-key analysis lock**: replace the in-process `Mutex` in `ReportsController` with a Redis-backed lock (e.g. `redlock-rb`) so concurrent Puma workers / horizontal pods don't double-run the LLM

### 3. Object storage for images

`chat_image` currently reads the upload into memory and forwards bytes to Gemini. Add ActiveStorage with S3 if you want to retain photos for re-analysis or audit.

---

## Roadmap

These are the things I would build next, in priority order:

1. **Real auth** — JWT/session, replace `X-User-Email`
2. **Rate limiting** — `rack-attack`, per-user daily LLM budget
3. **PHI scrubbing** — strip identifiers from outbound LLM payloads on contact with real data
4. **Encryption at rest** — Postgres + `attr_encrypted` for sensitive columns
5. **Right-to-erasure UI** — DPDP / HIPAA compliance
6. **Streaming analyze** — same SSE pattern as chat for the analyze flow itself
7. **Real MCP integration** — replace `McpClient` body
8. **Real booking integration** — wire action CTAs to live ekincare APIs
9. **Vector-DB RAG** — pgvector once the corpus is large enough to justify it
10. **OpenTelemetry** — traces, latency dashboards, LLM token meter

---

## Credits

- Built by Vaibhav Wadhwani as a candidate take-home for ekincare
- Original brief: [`docs/PROBLEM_STATEMENT.md`](docs/PROBLEM_STATEMENT.md)
- UI mockups: [`UI_example/`](UI_example/)

## License

[MIT](LICENSE) — proof-of-concept, not a medical device.
