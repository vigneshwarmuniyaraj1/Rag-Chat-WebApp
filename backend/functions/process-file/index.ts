import { corsHeaders, json } from "../_shared/cors.ts";
import {
  EMBEDDING_DIMENSIONS,
  embedText,
  formatVector,
} from "../_shared/embedding.ts";
import { createAdminClient } from "../_shared/supabase.ts";

// ~500 tokens ≈ 2000 characters of English text (MVP heuristic, no overlap).
const CHUNK_MAX_CHARS = 2000;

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

    const rows = [];
    for (const chunk of chunks) {
      const embedding = await embedText(chunk);
      if (embedding.length !== EMBEDDING_DIMENSIONS) {
        throw new Error(`Unexpected embedding dimension: ${embedding.length}`);
      }
      rows.push({ content: chunk, embedding: formatVector(embedding), file_name: fileName });
    }

    const supabase = createAdminClient();
    const { error } = await supabase.from("documents").insert(rows);
    if (error) throw error;

    return json({ stored: rows.length });
  } catch (err) {
    const message = err instanceof Error ? err.message : "Internal error";
    return json({ error: message }, 500);
  }
});
