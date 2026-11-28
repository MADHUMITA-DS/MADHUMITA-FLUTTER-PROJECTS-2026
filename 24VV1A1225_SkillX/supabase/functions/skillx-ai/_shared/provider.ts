// ============================================================
// SKILLX AI — PROVIDER ABSTRACTION
//
// The SkillX AI Edge Function does NOT depend on a single LLM
// vendor. It talks to any OpenAI-compatible Chat Completions
// endpoint through this small adapter, so the provider can be
// swapped later (OpenAI, Azure OpenAI, Groq, Together, local
// vLLM/Ollama gateways, etc.) by changing only environment
// variables — never Dart code and never the database.
//
// REQUIRED env var (Edge Function secret):
//   AI_API_KEY        the API key for the chat completions API
//
// OPTIONAL env vars:
//   AI_BASE_URL       base URL, default https://api.openai.com/v1
//   AI_MODEL          model id, default gpt-4o-mini
//   AI_TIMEOUT_MS     request timeout, default 30000
//
// SECURITY
//   - The API key lives ONLY as a server-side Edge Function
//     secret. It is never compiled into the Flutter app, never
//     placed in pubspec.yaml / assets / git, and never exposed
//     to clients.
//   - The model is only used for skill-intent extraction on a
//     tiny, curated payload (public skill names + the user's own
//     message). No private data is forwarded.
// ============================================================

export interface ProviderConfig {
  baseUrl: string;
  apiKey: string;
  model: string;
  timeoutMs: number;
}

export interface ChatMessage {
  role: "system" | "user" | "assistant";
  content: string;
}

export class AiProvider {
  private readonly baseUrl: string;
  private readonly apiKey: string;
  private readonly model: string;
  private readonly timeoutMs: number;

  constructor(config: ProviderConfig) {
    this.baseUrl = config.baseUrl.replace(/\/+$/, "");
    this.apiKey = config.apiKey;
    this.model = config.model;
    this.timeoutMs = config.timeoutMs;
  }

  /**
   * Sends a list of messages and returns the raw completion text.
   * Structured JSON output is requested; callers parse it.
   */
  async complete(messages: ChatMessage[]): Promise<string> {
    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), this.timeoutMs);

    try {
      const res = await fetch(`${this.baseUrl}/chat/completions`, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "Authorization": `Bearer ${this.apiKey}`,
        },
        body: JSON.stringify({
          model: this.model,
          messages,
          temperature: 0.2,
          max_tokens: 700,
          response_format: { type: "json_object" },
        }),
        signal: controller.signal,
      });

      if (!res.ok) {
        const body = await res.text().catch(() => "");
        throw new Error(
          `AI provider HTTP ${res.status}: ${body.slice(0, 300)}`,
        );
      }

      const data = await res.json();

      const content = data?.choices?.[0]?.message?.content;
      if (typeof content !== "string" || content.trim() === "") {
        throw new Error("AI provider returned an empty response.");
      }

      return content;
    } finally {
      clearTimeout(timer);
    }
  }
}

export function loadProviderConfig(): ProviderConfig {
  const apiKey = Deno.env.get("AI_API_KEY");
  if (!apiKey || apiKey.trim() === "") {
    throw new Error(
      "AI_API_KEY is missing. Configure it as an Edge Function secret: " +
        "supabase secrets set AI_API_KEY=sk-... ",
    );
  }

  return {
    baseUrl: Deno.env.get("AI_BASE_URL") || "https://api.openai.com/v1",
    apiKey: apiKey.trim(),
    model: Deno.env.get("AI_MODEL") || "gpt-4o-mini",
    timeoutMs: Number(Deno.env.get("AI_TIMEOUT_MS") || 30000),
  };
}