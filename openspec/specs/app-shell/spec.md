# app-shell Specification

## Purpose
TBD - created by archiving change person-a-flutter-frontend. Update Purpose after archive.
## Requirements
### Requirement: App boots into a tabbed shell
The system SHALL start as a Flutter web app with two tabs: **Upload** and **Chat**.

#### Scenario: Launching the App
- **WHEN** the user opens the app
- **THEN** the app shows the tabbed shell and the Upload tab is selected by default

#### Scenario: Tab switching
- **WHEN** the user taps the Chat tab
- **THEN** the app shows the Chat screen, preserving the Upload screen's state in the background



### Requirement: Supabase initialization
The system SHALL initialize the Supabase client from a URL and anon key supplied via build-time configuration. The service-role key SHALL NOT be embedded in the client.

#### Scenario: Real mode without credentials
- **WHEN** the app runs in real mode without a configured Supabase URL or anon key
- **THEN** the app fails fast with a clear startup error message

