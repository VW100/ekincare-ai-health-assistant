# EkinCare AI Health Assistant — Build Plan

## Stack & decisions (locked)
- **Backend**: Rails 7.1 (`api_only`), SQLite (dev) → Postgres (prod, see migration path below)
- **Frontend**: Vite + React 18 + TypeScript, Tailwind, Recharts (lazy), react-router
- **LLM**: Google Gemini (`gemini-2.5-flash-lite` — current free-tier model). Stub fallback when no key.
- **Background jobs**: ActiveJob with `:async` adapter (in-process threads). Swap to Sidekiq/solid_queue for prod.
- **MCP**: `Services::McpClient` interface, currently reads from seed; swap body for real endpoint later.

---

## Phase A — Persistence, audit, cache versioning, forecasting (foundation)

| # | Item | Where |
|---|------|-------|
| A1 | New tables: `consents`, `llm_audit_logs`, `chat_messages`, `analysis_jobs` | one combined migration |
| A2 | Cache key includes `model_version + sha1(prompt_template + payload_shape)` | `ReportsController#analyze`, `LLMService` |
| A3 | Every LLM call writes `LlmAuditLog` (latency, status, token counts) | `LLMService` |
| A4 | Consent gate: `Consent` row with kind="ai_analysis"; `/analyze` returns 403 if missing | `ApplicationController` + new `Api::V1::ConsentsController` |
| A5 | `ForecastService` — linear regression over points → `eta_in_range`, `direction_strength` | new service |
| A6 | Persist chat threads — `ChatMessage.create!` on every turn, `GET /reports/:id/chat` returns history | new endpoint + hook update |

## Phase B — Async jobs + streaming chat

| # | Item | Where |
|---|------|-------|
| B1 | `AnalyzeReportJob` (ActiveJob :async). `/analyze` returns `{job_id, status}`; `/jobs/:id` polls | new job, controller, model |
| B2 | SSE streaming chat. `POST /reports/:id/chat/stream` uses `ActionController::Live` + Gemini `streamGenerateContent?alt=sse` | new endpoint + frontend SSE reader |

## Phase C — RAG + Multimodal

| # | Item | Where |
|---|------|-------|
| C1 | `GuidelinesRetriever`: keyword/marker-based retrieval over hand-authored clinical guideline corpus (ADA, AHA, ICMR-India). Top-k chunks injected into prompt. | `app/services/guidelines_retriever.rb`, `app/services/guidelines_corpus.rb` |
| C2 | `POST /reports/:id/chat/image` — upload meal or report photo → Gemini Vision via `LLMService#analyze_image` → contextualised reply | new endpoint + frontend uploader |

## Phase D — Frontend deepening

| # | Item | Where |
|---|------|-------|
| D1 | Error UX: typed errors (`quota`, `network`, `timeout`, `server`) + retry button | `src/api/client.ts`, new `ErrorState` component |
| D2 | Async analyze: skeleton + polling on job_id | `useReportAnalysis.ts` |
| D3 | SSE streaming chat consumer (fetch + ReadableStream) | `useReportAnalysis.ts`, new `lib/stream.ts` |
| D4 | Consent prompt before first analyze | new `ConsentPrompt` component |
| D5 | Per-marker drill-down route `/health/markers/:marker` with educational content + history | new page |
| D6 | Action destination pages (consult, dietician, diet plan, walk path) wired from CTAs | new pages |
| D7 | Multimodal upload UI (camera button in chat input) | `ChatInterface.tsx` |
| D8 | Code-split Recharts via `React.lazy(() => import("@/components/analyze/GraphPanel"))` | `AnalyzeModal.tsx` |

## Phase E — Engineering hygiene

| # | Item | Where |
|---|------|-------|
| E1 | VCR cassettes for `LLMService` specs | `spec/services/llm_service_spec.rb` + `spec/cassettes/` |
| E2 | GitHub Actions CI: rspec + tsc on PR | `.github/workflows/ci.yml` |
| E3 | Document Postgres + Redis migration path | README appendix |

---

## Items deliberately not in scope (per user)
- Real auth (JWT/session) — `X-User-Email` shim retained
- Rate limiting (rack-attack)
- PHI scrubbing of outbound payload

## Items partially scoped
- **Postgres + Redis (#12)**: cannot install in this sandbox (no sudo). Migration path documented in README; in-process Mutex + ActiveJob async adapter substitute for now.
- **CI (#16)**: workflow file written; cannot push to GitHub without remote.
