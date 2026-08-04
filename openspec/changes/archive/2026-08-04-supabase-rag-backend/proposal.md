## Why

The Flutter web app needs an end-to-end RAG backend so users can upload documents and get grounded answers, but today there is no backend logic to embed, store, or query documents. This change delivers that backend as two deployable Supabase Edge Functions powered by the Gemini API, keeping scope minimal for a 1-day hackathon build.

## What Changes

- Add a Supabase Edge Function `process-file` that accepts uploaded file text + file name, chunks the text (~500 tokens/chunk, fixed-size, no overlap), embeds each chunk with Gemini `gemini-embedding-001` (768 dimensions), and inserts each chunk into the existing `documents` table. Returns JSON with the number of chunks stored.
- Add a Supabase Edge Function `ask-question` that accepts `{ "question": string }`, embeds the question, calls the existing `match_documents` SQL function for the top 3 similar chunks, builds a context-grounded prompt, and sends it to Gemini `gemini-flash-latest`. Returns `{ "answer": string }`.
- Configure secrets (Gemini API key, Supabase service role key) as environment variables via `supabase secrets set` — never hardcoded.
- Deploy both functions with `supabase functions deploy`.

## Capabilities

### New Capabilities
- `file-processing`: Accepts uploaded file text via HTTP POST, chunks it, generates 768-dim embeddings, and stores chunks in the `documents` table.
- `question-answering`: Accepts a user question via HTTP POST, retrieves the top 3 most relevant chunks via `match_documents`, and returns a context-grounded answer from Gemini.

### Modified Capabilities
<!-- None — no existing specs to change. -->

## Impact

- **New code**: `supabase/functions/process-file/index.ts` and `supabase/functions/ask-question/index.ts` (TypeScript/Deno).
- **Existing infra (no changes)**: `documents` table (id, content, embedding vector(768), file_name, created_at) and `match_documents(query_embedding vector(768), match_count int)` SQL function.
- **Secrets**: `GEMINI_API_KEY` and `SUPABASE_SERVICE_ROLE_KEY` stored as Supabase function secrets.
- **External API**: Google Gemini (`gemini-embedding-001` for embeddings, `gemini-flash-latest` for generation).
- **Frontend contract**: Two HTTP POST JSON endpoints consumed by the Flutter web app.
