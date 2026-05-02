# Security

## Reporting a vulnerability

Please email security issues privately to the project owner rather than opening a public issue. We aim to acknowledge within 48 hours.

## Health-data handling — current posture

This repo is a **proof-of-concept**, not a production deployment. The following are intentional limits to be aware of:

| Concern | Status |
|---------|--------|
| TLS in transit | Not configured (run behind a reverse proxy in any deploy) |
| Auth | `X-User-Email` header shim — replace with JWT/session before production |
| PHI scrubbing of outbound LLM payload | Not implemented — assumes the seed data has no patient identifiers |
| Encryption at rest | SQLite default (none). Use Postgres + disk encryption + `attr_encrypted` for sensitive columns in production |
| Audit log | ✅ `llm_audit_logs` records every outbound LLM call (latency, tokens, status, error) — never raw values |
| Consent gate | ✅ `consents` table; `before_action :require_ai_consent` blocks `/analyze` and `/chat` until granted |
| Cache invalidation | ✅ Cache key includes a hash of the prompt template + model — bumps automatically when either changes |
| Right-to-erasure | Not built. `dependent: :destroy` cascades on `User#destroy` will remove derived data; add an export+delete UI before launch |
| Rate limiting | Not built. Add `rack-attack` before exposing publicly |

## Secrets in this repo

- `backend/.env` is **never committed** (see `.gitignore`).
- `backend/.env.example` shows required keys with empty values.
- `backend/.env.test` ships with `GEMINI_API_KEY=` empty so test runs use the offline stub and recorded VCR cassettes — no live network in CI.
- The recorded cassette at `backend/spec/cassettes/llm_service/analyze_hba1c_high.yml` has the API key redacted to `<GEMINI_API_KEY>`.

## If you exposed your API key

Google AI Studio keys can be rotated at https://aistudio.google.com/apikey — delete the leaked key, create a new one, paste into your local `backend/.env`. The leaked key remains valid until you revoke it.
