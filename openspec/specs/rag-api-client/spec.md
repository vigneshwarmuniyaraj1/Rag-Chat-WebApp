# rag-api-client Specification

## Purpose
TBD - created by archiving change person-a-flutter-frontend. Update Purpose after archive.
## Requirements
### Requirement: RagApi contract interface
The system SHALL define an abstract `RagApi` interface with `ask(question)` and `processFile(file)` methods, plus typed response models (`AskResponse`, `ProcessResult`, `FileItem`). All screens and services SHALL depend on this interface only.

#### Scenario: Screens depend on interface
- **WHEN** any screen or service invokes upload processing or question answering
- **THEN** it calls the active `RagApi` implementation through the interface, never a concrete class



### Requirement: SupabaseRagApi implementation
The system SHALL provide a `SupabaseRagApi` that extracts text from files and calls the Backend Engineer's Edge Functions using the `supabase_flutter` SDK. It SHALL use the anon key only and SHALL match the verified JSON contract.

#### Scenario: Process file via Edge Function
- **WHEN** `processFile` is called on `SupabaseRagApi`
- **THEN** the file's text is extracted and the `process-file` Edge Function is invoked with `{content, file_name}`

#### Scenario: Process result mapping
- **WHEN** `process-file` returns `{stored: n}`
- **THEN** `n` is mapped to the processed chunk count on `ProcessResult`

#### Scenario: Ask question via Edge Function
- **WHEN** `ask` is called on `SupabaseRagApi`
- **THEN** the `ask-question` Edge Function is invoked with `{question}` and its `{answer}` response is mapped to `AskResponse` (sources remain empty)

#### Scenario: Edge Function error
- **WHEN** an Edge Function call fails or returns an error status
- **THEN** `SupabaseRagApi` throws a typed error that the UI renders as a user-visible message

