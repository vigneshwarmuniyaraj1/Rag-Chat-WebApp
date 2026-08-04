import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

// CORS headers so the Flutter web frontend can call this function directly.
const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

// Gemini embedding model and config, must match ask-question and the vector(768) column.
const EMBEDDING_MODEL = Deno.env.get("GEMINI_EMBEDDING_MODEL") ?? "gemini-embedding-001";
const EMBEDDING_DIMENSIONS = 768;
// ~500 tokens ≈ 2000 characters of English text (MVP heuristic, no overlap).
const CHUNK_MAX_CHARS = 2000;

// Wraps a value as a JSON response with CORS + content-type headers.
function json(data: unknown, status = 200): Response {
  return new Response(JSON.stringify(data), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

// Simple fixed-size chunker: splits text into ~maxChars chunks on whitespace boundaries.
function chunkText(text: string, maxChars = CHUNK_MAX_CHARS): string[] {
  const normalized = text.replace(/\s+/g, " ").trim();
  if (!normalized) return [];
  const words = normalized.split(" ");
  const chunks: string[] = [];
  let current = "";
  for (const word of words) {
    const candidate = current ? `${current} ${word}` : word;
    if (candidate.length > maxChars && current) {
      chunks.push(current);
      current = word;
    } else {
      current = candidate;
    }
  }
  if (current) chunks.push(current);
  return chunks;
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

// Formats a vector as a pgvector literal string (e.g., "[0.1,0.2,...]") for PostgREST.
function formatVector(values: number[]): string {
  return `[${values.join(",")}]`;
}

// Edge function entry point: receives uploaded text, chunks, embeds, and stores each chunk.
Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const body = await req.json().catch(() => null);
    const content = typeof body?.content === "string" ? body.content.trim() : "";
    const fileName = typeof body?.file_name === "string" ? body.file_name.trim() : "";
    if (!content || !fileName) {
      return json({ error: "content and file_name are required" }, 400);
    }

    const chunks = chunkText(content);
    if (chunks.length === 0) {
      return json({ error: "content produced no chunks" }, 400);
    }

    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    if (!supabaseUrl || !serviceRoleKey) {
      throw new Error("SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY is not set");
    }
    const supabase = createClient(supabaseUrl, serviceRoleKey, {
      auth: { persistSession: false },
    });

    const rows = [];
    for (const chunk of chunks) {
      const embedding = await embedText(chunk);
      if (embedding.length !== EMBEDDING_DIMENSIONS) {
        throw new Error(`Unexpected embedding dimension: ${embedding.length}`);
      }
      rows.push({ content: chunk, embedding: formatVector(embedding), file_name: fileName });
    }

    const { error } = await supabase.from("documents").insert(rows);
    if (error) throw error;

    return json({ stored: rows.length });
  } catch (err) {
    const message = err instanceof Error ? err.message : "Internal error";
    return json({ error: message }, 500);
  }
});
