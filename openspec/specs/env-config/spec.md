# env-config Specification

## Purpose
Specifies how the application manages environment variables (e.g. Supabase keys) without leaking them to source control.

## Requirements

### Requirement: Local .env File Configuration
The application MUST load configuration values from a local `.env` file at startup. The `.env` file MUST NOT be checked into version control.

#### Scenario: App Initialization
- **WHEN** the application starts up
- **THEN** it loads the `.env` file and uses `SUPABASE_URL` and `SUPABASE_ANON_KEY` to initialize the Supabase client.

### Requirement: Document Expected Variables
A `.env.example` file SHOULD be provided to document required variables.

#### Scenario: New Developer Onboarding
- **WHEN** a new developer clones the repo
- **THEN** they can copy `.env.example` to `.env` and fill in their actual credentials.
