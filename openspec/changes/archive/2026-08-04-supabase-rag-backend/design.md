## Context

The Flutter web app has an existing Supabase project with a `documents` table (id uuid, content text, embedding vector(768), file_name text, created_at timestamp) and a `match_documents(query_embedding vector(768), match_count int)` SQL function for similarity search. There is currently no backend code to populate the table or to answer questions. This change adds two Supabase Edge Functions (TypeScript/Deno) that use the Gemini API for embeddings and answer generation. The frontend is built separately and only calls these two HTTP POST endpoints, expecting clean JSON responses. MVP for a 1-day hackathon: no retries, no reranking, simple fixed-size chunking.

## Goals / Non-Goals

**Goals:**
- Provide a working end-to-end backend: file text in → embedded chunks stored; question in → grounded answer out.
- Keep both functions simple, stateless, and deployable today with `supabase functions deploy`.
- Store all secrets (Gemini key, service role key) as environment variables — never hardcoded.
- Return clean JSON parsable by Flutter without extra logic.

**Non-Goals:**
- Retries, exponential backoff, or rate-limit handling.
- Reranking, hybrid search, or advanced chunking (semantic boundaries, overlap, summarization).
- Authentication / authorization beyond whatever Supabase platform provides.
- Frontend work — only the two backend endpoints are in scope.
- Managing document deletion, updates, or deduplication of re-uploads.

## Decisions

- **Two separate edge functions vs. one combined function** → Two (`process-file`, `ask-question`). Rationale: clear separation of concerns, independent deploy/scale, and each maps to a distinct frontend action. Alternative considered: single `/rag` router — rejected as it couples ingestion and querying.
- **Simple fixed-size chunking (~500 tokens, no overlap)** → Chunk by character/token budget with a hard split on whitespace. Rationale: MVP simplicity; avoids dependency on a tokenizer. Rough heuristic: ~500 tokens ≈ 2000 characters of English text. Alternative considered: overlap chunks or semantic splitting — rejected, out of MVP scope.
- **Supabase service role key for inserts/queries** → Use `SUPABASE_SERVICE_ROLE_KEY` env var with the Supabase REST/PostgREST API (via the `SupabaseClient` from `@supabase/supabase-js`) to bypass RLS for ingestion and to call `match_documents` via an RPC. Rationale: simplest approach and the service role is the standard server-side pattern. Alternative: Postgres connection with `pg` driver — rejected for higher complexity.
- **Gemini embedding endpoint** → `gemini-embedding-001` with `outputDimensionality: 768` to match the `vector(768)` column. Rationale: dimension mismatch would break insertion and similarity search. Deterministic model params shared between both functions to keep question and document embeddings comparable.
- **Gemini generation endpoint** → `gemini-flash-latest` (fast, cheap, adequate for grounded Q&A). Prompt instructs the model to answer only from provided context. Rationale: fast generation fits hackathon latency; grounding via prompt is the MVP approach vs. more advanced grounding/attribution.
- **Vector insert format** → Insert embedding as a Postgres array / `vector` literal string (e.g., `[...]`) in the `documents.embedding` column. Rationale: Supabase PostgREST inserts vectors as string arrays; keep consistent formatting.
- **Secrets management** → `GEMINI_API_KEY` and `SUPABASE_SERVICE_ROLE_KEY` set via `supabase secrets set` and read from `Deno.env.get()`. Rationale: environment variables are the platform-native pattern; never commit keys.
- **CORS handling** → Edge functions allow `--no-verify-jwt` and set permissive `Access-Control-Allow-Origin` headers for the MVP so the Flutter web frontend can call them directly. Rationale: simple direct calls from browser; auth is a non-goal.

## Risks / Trade-offs

- [Token/dimension mismatch between embedding model output and `vector(768)`] → Pin `outputDimensionality: 768` explicitly and share model params between both functions.
- [Large files → many embedding API calls, slow or rate-limited] → Accept for MVP; process-file handles one file per request; caller should keep files small. No retry logic by design.
- [Chunking heuristic (~500 tokens ≈ 2000 chars) is approximate] → Mitigation: chunk on whitespace boundaries near the budget to avoid cutting words; acceptable for MVP.
- [Storing service role key in edge function env] → Standard Supabase pattern, but key grants full DB access. Mitigation: keep it secret, only referenced as `Deno.env.get()`; never logged or returned in responses.
- [Model names like `gemini-flash-latest` may change over time] → Read model names from env vars with sensible defaults so they can be updated without redeploying code.
- [No retries → transient Gemini failures surface to client] → Accepted for MVP; frontend receives a clean error JSON and can retry at the UI level.

## Migration Plan

- Deploy: `supabase secrets set GEMINI_API_KEY=... SUPABASE_SERVICE_ROLE_KEY=...`, then `supabase functions deploy process-file` and `supabase functions deploy ask-question` (or `supabase functions deploy --all`).
- Verify: POST sample text to `process-file` and confirm row count in `documents`; POST a question to `ask-question` and confirm an answer. The existing `documents` table and `match_documents` function require no changes.
- Rollback: prior deployed versions can be restored via `supabase functions deploy --no-verify-jwt` / Supabase dashboard; no schema migration is involved.

## Open Questions

- None blocking. Chunk size and top-k are constants in code that the team can tune after the hackathon (e.g., chunk size, `match_count`).
