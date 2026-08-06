## Overview

This design outlines the technical approach for adding environment variable configuration via `.env` file, replacing the hardcoded command-line arguments for Supabase credentials. It also includes a fix to the `pdfjs-dist` version used for PDF text extraction.

## Architecture & Interfaces

- **Flutter App**: Added `flutter_dotenv` package.
- **Startup**: `dotenv.load()` is called before Supabase initialization.
- **Secrets**: `.env` is listed in `.gitignore` to prevent credential leaks.
- **PDF Extraction**: Upgraded `pdfjs-dist` URL from `3.11.174/build/pdf.min.js` to `4.0.379/build/pdf.min.mjs` to resolve dynamic import issues.

## Data Model

No database changes.

## Security & Privacy

Credentials are now stored in an untracked local `.env` file. A `.env.example` file should be used to document the expected keys without exposing actual secrets.

## Migration Plan

No database migrations. Developers just need to create a local `.env` file.
