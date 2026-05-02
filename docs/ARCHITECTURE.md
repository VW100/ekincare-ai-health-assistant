# Architecture

## High-level

```
┌──────────────────────────────────────────────────────────┐
│  Frontend  (Vite + React + TS + Tailwind + Recharts)     │
│                                                          │
│  Pages: Home / Health / Improve / Profile / Reports /    │
│         ReportDetail / MarkerDetail / Action destinations│
│                                                          │
│  AnalyzeModal ──┬─ ConsentPrompt                         │
│                 ├─ SkeletonLoader (during async job)     │
│                 ├─ SummaryCard                           │
│                 ├─ GraphPanel  (lazy-loaded)             │
│                 ├─ ChatInterface ── ChatMessage          │
│                 │     │                                  │
│                 │     └─ inline action chips             │
│                 └─ ErrorState (typed errors + retry)     │
└──────────────────────────────────────────────────────────┘
                          │
                          ▼  fetch + SSE
┌──────────────────────────────────────────────────────────┐
│  Backend  (Rails 7 API + SQLite + ActiveJob :async)      │
│                                                          │
│  Controllers       Services           Jobs               │
│  ─────────         ────────           ────               │
│  Reports           McpClient          AnalyzeReportJob   │
│  AnalysisJobs      ReportAggregator                      │
│  Consents          TrendAnalysis                         │
│  Markers           ForecastService                       │
│                    GuidelinesRetriever (RAG)             │
│                    LLMService — Gemini + stub            │
│                    ActionRecommendationService           │
│                                                          │
│  Models                                                  │
│  ──────                                                  │
│  User, Report, Observation, AnalysisCache,               │
│  Consent, ChatMessage, AnalysisJob, LLMAuditLog          │
└──────────────────────────────────────────────────────────┘
                          │
                          ▼  HTTPS (only egress for health data)
            ┌─────────────────────────────────┐
            │  Google Gemini 2.5 Flash Lite   │
            │  • generateContent (analyze)    │
            │  • streamGenerateContent (chat) │
            │  • multimodal (image)           │
            └─────────────────────────────────┘
```

## Request flow — analyze

```
1. Frontend POST /reports/:id/analyze
2. Rails — consent gate; if absent → 403 consent_required
3. Compute analysis_key = "analysis:report:<id>:<sha1(model+prompt+payload_shape)>"
4. AnalysisCache hit? → return inline (200, {analysis, cached: true})
5. Cache miss → enqueue AnalyzeReportJob → 202 {job_id, status: "pending"}
6. Frontend polls /jobs/:id every 1s
7. Job:
   ReportAggregator → marker_series
   TrendAnalysis    → descriptors + chart_series + forecasts
   GuidelinesRetriever → top-k clinical-guideline chunks
   LLMService.analyze(aggregated, trends, guidelines)
     → Gemini generateContent (or stub if no key / on error)
     → LLMAuditLog row written (status, latency, tokens)
   AnalysisCache.create_or_find_by!(analysis_key) — atomic upsert
8. /jobs/:id returns {status: "completed", analysis: {...}}
```

## Request flow — chat (streaming)

```
1. Frontend POST /reports/:id/chat/stream  body {user_message}
2. Rails — consent gate
3. Persist user message to chat_messages
4. ActionController::Live opens SSE response
5. LLMService.stream_chat:
     - Builds prompt with persisted history + RAG guidelines
     - POST to Gemini :streamGenerateContent?alt=sse
     - For each chunk:  emit "event: token" with delta
     - On complete:     emit "event: done" with full payload
     - On error:        emit "event: error", fall back to stub
6. Persist assistant message (final reply + suggested_actions)
7. LLMAuditLog written
```

## Cache invalidation

Cache key fingerprint = SHA1 of `model · PROMPT_VERSION · SYSTEM_PROMPT · ANALYSIS_SCHEMA · payload_shape`.

Result: editing the prompt template, swapping models, or changing the schema all bump the fingerprint and silently retire stale entries. No manual cache-clear needed.

## Concurrency & locking

- **In-process**: per-`analysis_key` `Mutex` prevents duplicate LLM calls on simultaneous requests within one Puma process.
- **Cross-process**: unique index on `analysis_caches.analysis_key` + `create_or_find_by!` makes the upsert idempotent.
- **For multi-process production**: replace the in-process Mutex with a Redis-backed lock (e.g. `redlock-rb`).

## Privacy boundaries

- `LLMService` is the **only** module allowed to make outbound HTTPS calls with health data.
- `config.filter_parameters` strips raw values from request logs.
- `LLMAuditLog` records metadata only — no values, no prompts (only the SHA1 hash).
- Server-side log lines that include user data redact `[FILTERED]` automatically.

## What ships vs what's stubbed

| Layer | Real | Stubbed |
|------|------|---------|
| Rails API + DB + ActiveJob | ✅ | — |
| Gemini integration (analyze, chat, streaming, vision) | ✅ when `GEMINI_API_KEY` set | falls back to deterministic offline stub |
| MCP server | — | `McpClient` reads from local seeds — same interface a real MCP client would expose |
| Auth | — | `X-User-Email` header shim |
| Booking flows behind action-card CTAs | — | mock destination pages under `/actions/*` |
