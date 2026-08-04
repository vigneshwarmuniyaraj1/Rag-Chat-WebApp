## Purpose

The `question-answering` capability powers the `ask-question` Supabase Edge Function: it accepts a user question, generates a 768-dimension Gemini embedding, retrieves the top 3 most similar document chunks via the `match_documents` SQL function, and returns a grounded answer from the Gemini `gemini-flash-latest` model using only the retrieved context.

## Requirements

### Requirement: Accept a user question

The `ask-question` edge function SHALL accept an HTTP POST request with a JSON body containing `question` (a non-empty string). The function SHALL respond with HTTP 400 and a JSON error message when `question` is missing or empty.

#### Scenario: Valid question submitted
- **WHEN** a client POSTs JSON `{ "question": "What is this document about?" }` to the `ask-question` endpoint
- **THEN** the function accepts the request and processes the question

#### Scenario: Missing or empty question
- **WHEN** a client POSTs JSON without `question` or with an empty `question`
- **THEN** the function returns HTTP 400 with a JSON error body

### Requirement: Embed the question

The `ask-question` function SHALL call the Gemini `gemini-embedding-001` model with `outputDimensionality: 768` to generate a 768-dimension embedding vector for the question, using the same configuration as the `process-file` function.

#### Scenario: Question embedding generated
- **WHEN** the function processes a valid question
- **THEN** it generates a 768-dimension embedding vector for the question using the Gemini embedding API

### Requirement: Retrieve similar chunks

The `ask-question` function SHALL call the existing `match_documents` SQL function with the question embedding and a match count of 3, and SHALL receive the top 3 most similar document chunks. When fewer than 3 chunks exist, the function SHALL use whatever matches are returned.

#### Scenario: Top chunks retrieved
- **WHEN** the question embedding is generated
- **THEN** the function calls `match_documents(query_embedding, 3)` and receives the top 3 most similar chunks

#### Scenario: No matching chunks
- **WHEN** no documents match the question
- **THEN** the function proceeds with an empty context set

### Requirement: Generate a grounded answer

The `ask-question` function SHALL build a prompt containing the retrieved chunks as context plus the user's question, instruct the Gemini model `gemini-flash-latest` to answer using ONLY the provided context, and SHALL return the generated answer as JSON `{ "answer": string }` with HTTP 200. When there is no retrieved context, the function SHALL return a JSON answer indicating that no relevant context was found.

#### Scenario: Answer generated from context
- **WHEN** the prompt with retrieved context and question is sent to Gemini
- **THEN** the function returns HTTP 200 with JSON `{ "answer": "<generated text>" }`

#### Scenario: No context available
- **WHEN** no relevant chunks were retrieved
- **THEN** the function returns a JSON answer stating that no relevant context was found

#### Scenario: Gemini API failure
- **WHEN** the Gemini generation API returns an error
- **THEN** the function returns an HTTP error with a JSON message describing the failure

### Requirement: Protect API keys

The `ask-question` function SHALL read the Gemini API key from the `GEMINI_API_KEY` environment variable and the Supabase service role key from the `SUPABASE_SERVICE_ROLE_KEY` environment variable. The function SHALL NOT contain hardcoded keys and SHALL NOT include keys in its response body.

#### Scenario: Keys read from environment
- **WHEN** the function runs
- **THEN** it reads `GEMINI_API_KEY` and `SUPABASE_SERVICE_ROLE_KEY` from the environment and never logs or returns them

### Requirement: Return clean JSON

The `ask-question` function SHALL return responses as JSON with a `Content-Type: application/json` header so the Flutter frontend can parse them without additional logic.

#### Scenario: Success and error responses are JSON
- **WHEN** the function completes (success or failure)
- **THEN** the response body is valid JSON with the appropriate content type
