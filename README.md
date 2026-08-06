# Rag-Chat-WebApp

RAG Document Q&A WebApp — a Flutter web app where users upload files, which are chunked and stored as vector embeddings in Supabase (pgvector). User questions are matched against these vectors via similarity search, and the relevant chunks are passed to an LLM to generate grounded, context-aware answers.

## Project structure

```
Rag-Chat-WebApp/
├── frontend/              Flutter web frontend (UI)
│   ├── lib/
│   │   ├── main.dart      Entry point: env + Supabase bootstrap
│   │   ├── app.dart       Root widget
│   │   ├── core/          Theme and app-wide config
│   │   ├── data/          Models, API client, text extraction
│   │   ├── state/         ChangeNotifier stores
│   │   ├── screens/       Screens (home, upload, chat)
│   │   └── widgets/       Reusable widgets
│   └── test/              Widget tests
├── backend/               Supabase edge functions (API)
│   └── functions/
│       ├── _shared/       Code shared across functions
│       ├── ask-question/  Embed + retrieve + generate grounded answer
│       └── process-file/  Chunk + embed + store document text
└── openspec/              OpenSpec proposals, specs and archive
```

## Getting started

### Backend (Supabase edge functions)

1. Install the [Supabase CLI](https://supabase.com/docs/guides/cli).
2. Set secrets:

   ```sh
   supabase secrets set GEMINI_API_KEY=<key>
   supabase secrets set SUPABASE_SERVICE_ROLE_KEY=<key>
   ```

3. Deploy:

   ```sh
   supabase functions deploy --all
   ```

### Frontend (Flutter web)

1. Copy `frontend/.env.example` to `frontend/.env` and fill in your Supabase URL and anon key.
2. Run from `frontend/`:

   ```sh
   flutter pub get
   flutter run -d chrome
   ```

3. Run tests and analysis:

   ```sh
   flutter test
   flutter analyze
   ```
