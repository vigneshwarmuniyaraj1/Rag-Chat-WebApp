# Frontend Engineer — Flutter Frontend: Design

## Context

This is a greenfield build — the repo contains only planning docs. The 2-person plan splits the RAG demo into **Frontend Engineer = Flutter web frontend** and **Backend Engineer = Supabase backend/AI pipeline** (pgvector, Edge Functions, LLM). The Backend Engineer's stack is Supabase. The frontend must be fully buildable and demoable before the Backend Engineer's endpoints exist, then integrate via a single switch.

The Backend Engineer's Edge Functions are deployed and the contract has been **verified against the live endpoints** (project ref `znvbbekuajyevkxvesvy`). It differs from the original plan in three ways, all captured here:
- `process-file` takes **extracted text** (`content`), not a storage path → no Supabase Storage bucket is used.
- The frontend therefore owns **text extraction** (`.txt` decode + `.pdf` via pdf.js).
- `ask-question` returns **no `sources`** — answers render without a source list.

## Goals / Non-Goals

**Goals:**
- Flutter web app with Upload and Chat screens that runs end-to-end against hardcoded mock data with zero backend dependencies.
- One interface (`RagApi`) as the shared contract; both mock and real implementations conform to it.
- Flip one flag to swap mock → real (Supabase SDK), enabling integration in minutes.
- Per-file status lifecycle with auto-process; chat with loading state.
- Real integration path: extract text from `.txt`/`.pdf` in-app, call `process-file` and `ask-question`.

**Non-Goals:**
- No backend implementation (that's the Backend Engineer's responsibility). We only define the request/response contract.
- No streaming/SSE answers — synchronous request/response only.
- No true byte-level progress (the pipeline exposes no progress events on web); indeterminate/simulated progress instead.
- No auth system — anonymous access via the public anon key.
- No vector/embedding logic in the frontend — embeddings stay entirely server-side.

## Decisions

### D1. Direct Supabase Integration (Mock API Removed)
The UI depends on an abstract `RagApi`, which is now strictly implemented by `SupabaseRagApi`:

```dart
abstract class RagApi {
  Future<AskResponse> ask(String question);
  Future<ProcessResult> processFile(FileItem file);
}

class SupabaseRagApi implements RagApi { /* SDK calls to Edge Functions */ }
```

*Decision history:* We originally planned a `MockRagApi` with a `useMock` flag for Phase 1. As we moved to Phase 2, the mock implementation and the toggle were entirely removed to enforce a hard switch to the real backend.

### D2. Supabase via the official SDK
`supabase_flutter` handles init and `functions.invoke(...)`. The SDK carries the anon key as the auth header and Edge Function CORS is handled by Supabase's template. **Supabase Storage is not used** — `process-file` accepts extracted text directly.
*Alternative considered:* raw `http` calls to Edge Function URLs → rejected, more CORS/header code for zero benefit.

### D3. Contract (verified against live endpoints)
- **`process-file`** (Edge Function, synchronous):
  ```json
  POST body: { "content": "<full extracted text>", "file_name": "example.txt" }
  → 200: { "stored": 3 }   // number of chunks saved
  ```
- **`ask-question`** (Edge Function, synchronous):
  ```json
  POST body: { "question": "What is this document about?" }
  → 200: { "answer": "..." }   // no sources field
  ```
- App uses the **anon key** only; never the service-role key.
- Project URL + anon key are supplied via `--dart-define` (`SUPABASE_URL`, `SUPABASE_ANON_KEY`); the anon key is not committed to source.

### D4. Auto-process flow
Each selected file flows: `queued → extracting → processing → processed | failed`. Processing triggers immediately after text extraction — no intermediate state, no extra button.
*Alternative considered:* manual "Process files" button → rejected; adds a step and a state for no demo benefit.

### D5. State management: setState + one ChangeNotifier
Plain `setState` per screen; a single `ChangeNotifier` holds the shared uploaded-files list. No Provider/Bloc/Riverpod — a 1-day demo doesn't need it.
*Alternative considered:* Provider/Riverpod → rejected as over-engineering for this scope.

### D6. Indeterminate progress
The pipeline exposes no progress events on web (no storage upload, no extraction progress). Show an indeterminate indicator during `extracting` and `processing`, then flip to `processed`/`failed`. True percentages are out of scope.

### D7. (Deprecated) Mock is slow and fallible on purpose
*This decision was retired when MockRagApi was deleted during the transition to Phase 2.*

### D8. Text extraction lives in the frontend
Because `process-file` requires extracted text, the app extracts it:
- `.txt` → `utf8.decode(bytes)` (trivial — bytes are the text).
- `.pdf` → **pdf.js** loaded into the page, `getDocument({data})`, then per-page `getTextContent()` joined in order.
- Rationale: keeps the Backend Engineer's functions unchanged; server-side PDF parsing was the alternative but would require a contract change.
*Alternative considered:* send raw bytes to the Backend Engineer → rejected by decision to honor the deployed contract.

## Architecture

```
lib/
  main.dart                 # useMock switch + Supabase init (dart-define creds)
  models/
    file_item.dart          # name, bytes, status enum
    ask_response.dart       # answer, sources (may be empty)
    process_result.dart     # chunksCreated (mapped from {stored})
  services/
    rag_api.dart            # RagApi interface + AskResponse/ProcessResult
    supabase_rag_api.dart   # extract → invoke process-file/ask-question
    supabase_service.dart   # SDK init wrapper (fail-fast without creds)
    text_extractor.dart     # .txt decode + pdf.js glue for .pdf
  screens/
    home_screen.dart        # bottom tabs: Upload / Chat
    upload_screen.dart
    chat_screen.dart
  widgets/
    file_tile.dart
    message_bubble.dart
  change_notifiers/
    upload_store.dart
```

Phase 2 wiring: `Supabase.initialize`/`SupabaseClient` with `SUPABASE_URL` + `SUPABASE_ANON_KEY`, then `functions.invoke('process-file', body: {content, file_name})` and `functions.invoke('ask-question', body: {question})`.

## Risks / Trade-offs

- **[PDF extraction quality on web]** → pdf.js is battle-tested; if a PDF fails to parse, surface a `failed` status and the demo falls back to `.txt` files.
- **[pdf.js loading (CDN/CORS)]** → load the library lazily with a timeout and a clear error if unavailable.
- **[No `sources` in answers]** → UI already renders answers without a source list; a richer demo would ask the Backend Engineer to add `sources` later.
- **[CORS on Edge Functions]** → SDK + Supabase template CORS handles it; endpoints verified live (unauth GET returns 400, confirming deployment).
- **[Contract drift]** → resolved; the mock mirrors the verified live contract.

## Migration Plan

Phase 1 (mock-first) is fully complete and the mock code has been removed. 
Phase 2 (integration) is active: The app now permanently points to Supabase. To run the app, you must supply a real URL/anonKey via `--dart-define`.

## Open Questions

- Exact sample file names + canned Q&A to match the Backend Engineer's demo files (deferred to integration hour).
- Whether the Backend Engineer can later return `sources` for a richer demo. Not blocking.
