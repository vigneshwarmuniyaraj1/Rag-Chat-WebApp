import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

// CORS headers so the Flutter web frontend can call this function directly.
const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

// Embedding model must match process-file so question and document vectors are comparable.
const EMBEDDING_MODEL = Deno.env.get("GEMINI_EMBEDDING_MODEL") ?? "gemini-embedding-001";
// Fast/cheap generation model for grounded Q&A.
const GENERATION_MODEL = Deno.env.get("GEMINI_GENERATION_MODEL") ?? "gemini-flash-latest";
const EMBEDDING_DIMENSIONS = 768;
// Number of most-similar document chunks to retrieve.
const MATCH_COUNT = 3;

// Wraps a value as a JSON response with CORS + content-type headers.
function json(data: unknown, status = 200): Response {
  return new Response(JSON.stringify(data), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

// Calls the Gemini embedding API and returns the 768-dimension vector for the given text.
async function embedText(text: string): Promise<number[]> {
  const apiKey = Deno.env.get("GEMINI_API_KEY");
  if (!apiKey) throw new Error("GEMINI_API_KEY is not set");
  const url =
    `https://generativelanguage.googleapis.com/v1beta/models/${EMBEDDING_MODEL}:embedContent?key=${apiKey}`;
  const res = await fetch(url, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      model: `models/${EMBEDDING_MODEL}`,
      content: { parts: [{ text }] },
      outputDimensionality: EMBEDDING_DIMENSIONS,
    }),
  });
  if (!res.ok) {
    const body = await res.text();
    throw new Error(`Embedding API error ${res.status}: ${body}`);
  }
  const data = await res.json();
  return data.embedding?.values ?? [];
}

// Sends the grounded prompt to Gemini and returns the generated answer text.
async function generateAnswer(prompt: string): Promise<string> {
  const apiKey = Deno.env.get("GEMINI_API_KEY");
  if (!apiKey) throw new Error("GEMINI_API_KEY is not set");
  const url =
    `https://generativelanguage.googleapis.com/v1beta/models/${GENERATION_MODEL}:generateContent?key=${apiKey}`;
  const res = await fetch(url, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      contents: [{ parts: [{ text: prompt }] }],
      generationConfig: { temperature: 0.4 },
    }),
  });
  if (!res.ok) {
    const body = await res.text();
    throw new Error(`Generation API error ${res.status}: ${body}`);
  }
  const data = await res.json();
  return data?.candidates?.[0]?.content?.parts?.[0]?.text ?? "";
}

// Formats a vector as a pgvector literal string (e.g., "[0.1,0.2,...]") for PostgREST.
function formatVector(values: number[]): string {
  return `[${values.join(",")}]`;
}

// Builds the prompt that grounds the answer strictly in the retrieved context.
function buildPrompt(context: string, question: string): string {
  return [
    "You are an assistant that answers questions using ONLY the provided context.",
    "",
    "Context:",
    context,
    "",
    `Question: ${question}`,
    "",
    "Answer using only the context above. If the context does not contain the answer, say that you don't know.",
  ].join("\n");
}

// Edge function entry point: embeds the question, retrieves similar chunks, returns a grounded answer.
Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const body = await req.json().catch(() => null);
    const question = typeof body?.question === "string" ? body.question.trim() : "";
    if (!question) {
      return json({ error: "question is required" }, 400);
    }

    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    if (!supabaseUrl || !serviceRoleKey) {
      throw new Error("SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY is not set");
    }
    const supabase = createClient(supabaseUrl, serviceRoleKey, {
      auth: { persistSession: false },
    });

    const questionEmbedding = await embedText(question);
    if (questionEmbedding.length !== EMBEDDING_DIMENSIONS) {
      throw new Error(`Unexpected embedding dimension: ${questionEmbedding.length}`);
    }

    const { data, error } = await supabase.rpc("match_documents", {
      query_embedding: formatVector(questionEmbedding),
      match_count: MATCH_COUNT,
    });
    if (error) throw error;

    const rows = Array.isArray(data) ? data : [];
    if (rows.length === 0) {
      return json({ answer: "No relevant context was found. Upload a document first." });
    }

    const context = rows
      .map((row: Record<string, unknown>) => row.content ?? JSON.stringify(row))
      .filter(Boolean)
      .join("\n\n");

    const answer = await generateAnswer(buildPrompt(context, question));
    return json({ answer });
  } catch (err) {
    const message = err instanceof Error ? err.message : "Internal error";
    return json({ error: message }, 500);
  }
});
