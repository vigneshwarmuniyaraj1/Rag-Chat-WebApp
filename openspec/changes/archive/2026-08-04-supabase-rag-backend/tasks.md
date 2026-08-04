## 1. Setup & Configuration

- [x] 1.1 Initialize Supabase functions directory with `supabase functions new process-file` and `supabase functions new ask-question`
- [x] 1.2 Set function secrets via `supabase secrets set GEMINI_API_KEY=<key> SUPABASE_SERVICE_ROLE_KEY=<key>` (values from team, never committed)
- [x] 1.3 Confirm `documents` table and `match_documents` SQL function exist in the Supabase project

## 2. process-file Edge Function

- [x] 2.1 Implement request handler parsing JSON body (`content`, `file_name`) with HTTP 400 + JSON error for missing/empty fields
- [x] 2.2 Implement simple fixed-size chunker (~500 tokens, no overlap, whitespace-safe boundaries)
- [x] 2.3 Implement Gemini embedding call using `gemini-embedding-001` with `outputDimensionality: 768`, key from `GEMINI_API_KEY` env var
- [x] 2.4 Implement insert of each chunk (content, embedding, file_name) into the `documents` table using the service role client
- [x] 2.5 Return HTTP 200 JSON `{ "stored": <count> }` on success; JSON error responses otherwise
- [x] 2.6 Set `Content-Type: application/json` on all responses and permissive CORS headers for the Flutter frontend

## 3. ask-question Edge Function

- [x] 3.1 Implement request handler parsing JSON body (`question`) with HTTP 400 + JSON error for missing/empty question
- [x] 3.2 Implement Gemini embedding call for the question using the same model/config as `process-file`
- [x] 3.3 Implement `match_documents` RPC call with the question embedding and match count 3
- [x] 3.4 Build a grounded prompt from retrieved chunks + question, instructing the model to answer only from context
- [x] 3.5 Implement Gemini generation call using `gemini-flash-latest` and return HTTP 200 JSON `{ "answer": <text> }`
- [x] 3.6 Handle the no-context case with an answer indicating no relevant context was found; JSON error responses otherwise
- [x] 3.7 Set `Content-Type: application/json` on all responses and permissive CORS headers for the Flutter frontend

## 4. Verification & Deployment

- [x] 4.1 Deploy functions with `supabase functions deploy process-file` and `supabase functions deploy ask-question`
- [x] 4.2 Smoke test `process-file`: POST sample text + file_name, confirm HTTP 200 with chunk count, verify rows in `documents`
- [x] 4.3 Smoke test `ask-question`: POST a question related to uploaded content, confirm HTTP 200 with `{ "answer": ... }`
- [x] 4.4 Confirm no API keys appear in source code or function responses
