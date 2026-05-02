# Contributing

This is a proof-of-concept built for ekincare. Contributions are welcome — the codebase is small and easy to extend.

## Local development

See [README.md](README.md) for setup. In short:

```bash
# Backend
cd backend && bundle install && bin/rails db:setup && bin/rails s

# Frontend (separate terminal)
cd frontend && npm install && npm run dev
```

## Project conventions

- **Ruby**: 2-space indent, double quotes, service classes under `app/services/`, jobs under `app/jobs/`
- **TypeScript**: 2-space indent, double quotes, types in `src/types/`, hooks in `src/hooks/`
- **Tests**: every service has a spec; controller specs cover the happy + auth paths; LLM calls go through VCR cassettes (no live network in CI)
- **Privacy**: code that touches health values must NOT log raw values. Audit logs store metadata only (latency, tokens, status).

## Branching

- `main` — protected, deployable
- Feature branches: `feat/<short-name>`, bug fixes: `fix/<short-name>`

## Pre-PR checklist

```bash
# Backend
cd backend && bundle exec rspec

# Frontend
cd frontend && npm run lint && npm run build
```

CI ([`.github/workflows/ci.yml`](.github/workflows/ci.yml)) runs the same checks plus a bundle-size budget.

## Adding new clinical guidelines

`backend/app/services/guidelines_corpus.rb` is the source of truth for RAG retrieval. Each chunk needs:

- `source` — short citation label (e.g. `"ADA 2024"`)
- `markers` — list of marker keys this chunk covers
- `keywords` — lowercase words that should match user-message intent
- `text` — concise paraphrase (keep it short — context-window cost)

Always paraphrase or quote with permission. Don't paste copyrighted full text.

## Adding new lab markers

1. `backend/db/seeds.rb` — add a row to the `MARKERS` constant
2. `backend/app/controllers/api/v1/markers_controller.rb` — add an entry to `MARKER_INFO`
3. (Optional) `backend/app/services/guidelines_corpus.rb` — link guideline chunks via the new marker key
