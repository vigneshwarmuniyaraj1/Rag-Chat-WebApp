## Purpose

The `file-processing` capability powers the `process-file` Supabase Edge Function: it accepts uploaded document text, splits it into fixed-size chunks, generates a 768-dimension Gemini embedding per chunk, and stores each chunk in the `documents` table so it can be retrieved during question answering.

## Requirements

### Requirement: Accept uploaded file content

The `process-file` edge function SHALL accept an HTTP POST request with a JSON body containing `content` (the extracted text of the uploaded file) and `file_name` (the original file name). The function SHALL respond with HTTP 400 and a JSON error message when either field is missing or `content` is empty.

#### Scenario: Valid file content submitted
- **WHEN** a client POSTs JSON `{ "content": "...", "file_name": "notes.txt" }` to the `process-file` endpoint
- **THEN** the function accepts the request and processes the text

#### Scenario: Missing fields
- **WHEN** a client POSTs JSON without `content` or `file_name`, or with empty `content`
- **THEN** the function returns HTTP 400 with a JSON error body

### Requirement: Chunk the file text

The `process-file` function SHALL split the `content` into chunks of approximately 500 tokens using simple fixed-size chunking with no overlap, splitting on whitespace boundaries to avoid cutting words mid-chunk. A single chunk SHALL be produced when the content fits within one chunk.

#### Scenario: Long text is split into multiple chunks
- **WHEN** the submitted `content` exceeds the ~500 token chunk budget
- **THEN** the function splits the text into multiple chunks of roughly equal size

#### Scenario: Short text stays as one chunk
- **WHEN** the submitted `content` fits within the chunk budget
- **THEN** the function produces a single chunk

### Requirement: Generate embeddings for each chunk

The `process-file` function SHALL call the Gemini `gemini-embedding-001` model with `outputDimensionality: 768` to generate a 768-dimension embedding vector for every chunk. The function SHALL use the same embedding model configuration as the `ask-question` function so that document and question embeddings are comparable.

#### Scenario: Embedding generated per chunk
- **WHEN** the function processes a chunk
- **THEN** it generates a 768-dimension embedding vector for that chunk using the Gemini embedding API

#### Scenario: Gemini API failure
- **WHEN** the Gemini embedding API returns an error
- **THEN** the function returns an HTTP error with a JSON message describing the failure

### Requirement: Store chunks in documents table

The `process-file` function SHALL insert one row per chunk into the existing `documents` table with the chunk text in `content`, the embedding vector in `embedding`, and `file_name` set to the submitted file name. The function SHALL respond with HTTP 200 and JSON `{ "stored": <count> }` where `<count>` is the number of chunks inserted.

#### Scenario: All chunks inserted successfully
- **WHEN** every chunk has been embedded
- **THEN** the function inserts all chunk rows into `documents` and returns HTTP 200 with the count of stored chunks

#### Scenario: Insert failure
- **WHEN** a chunk insert into the `documents` table fails
- **THEN** the function returns an HTTP error with a JSON message describing the failure

### Requirement: Protect API keys

The `process-file` function SHALL read the Gemini API key from the `GEMINI_API_KEY` environment variable and the Supabase service role key from the `SUPABASE_SERVICE_ROLE_KEY` environment variable. The function SHALL NOT contain hardcoded keys and SHALL NOT include keys in its response body.

#### Scenario: Keys read from environment
- **WHEN** the function runs
- **THEN** it reads `GEMINI_API_KEY` and `SUPABASE_SERVICE_ROLE_KEY` from the environment and never logs or returns them

### Requirement: Return clean JSON

The `process-file` function SHALL return responses as JSON with a `Content-Type: application/json` header so the Flutter frontend can parse them without additional logic.

#### Scenario: Success and error responses are JSON
- **WHEN** the function completes (success or failure)
- **THEN** the response body is valid JSON with the appropriate content type
