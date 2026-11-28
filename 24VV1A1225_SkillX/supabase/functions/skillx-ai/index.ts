// ============================================================
// SKILLX AI — SKILL-MATCHING ASSISTANT (Supabase Edge Function)
//
// Endpoint: /functions/v1/skillx-ai
//
// Flow:
//   authenticated request
//     → rate limit
//     → structured skill-intent extraction (AI provider)
//     → resolve skills against public.skills   (source of truth)
//     → find real teachers via public.user_skills
//     → fetch public profile data + ratings
//     → exclude blocked users
//     → explainable ranking
//     → structured response (never invented data)
//
// SECURITY
//   - Requires a valid Supabase JWT; unauthenticated → 401.
//   - Uses the SUPABASE_SERVICE_ROLE_KEY ONLY server-side.
//   - The AI model receives only public skill names and the
//     user's own message; the model can never touch the DB.
//   - All DB queries are parameterized via the query builder.
//   - No raw SQL, no private data, no secrets returned.
//
// DEPLOY
//   supabase secrets set AI_API_KEY=sk-...
//   supabase functions deploy skillx-ai
// ============================================================

import { createClient } from "npm:@supabase/supabase-js@2";
import { AiProvider, loadProviderConfig } from "./_shared/provider.ts";
import {
  extractSkillIntent,
  tokenFallbackIntent,
  type ConversationTurn,
  type SkillIntent,
} from "./_shared/intent.ts";
import {
  buildResponseMessage,
  matchAndRecommend,
  resolveSkills,
} from "./_shared/matching.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

interface AiResponse {
  message: string;
  intent: string;
  goal: string | null;
  skills: string[];
  resolved_skills: string[];
  unmatched_skills: string[];
  related_skills: string[];
  department_filter: boolean;
  recommendations: unknown[];
  total: number;
  has_more: boolean;
  is_fallback: boolean;
}

// ------------------------------------------------------------
// SIMPLE IN-MEMORY RATE LIMITER (per user)
// ------------------------------------------------------------

const RATE_WINDOW_MS = 60_000;
const RATE_MAX = 20;
const rateStore = new Map<string, number[]>();

function rateCheck(userId: string): { ok: boolean; retryAfterMs: number } {
  const now = Date.now();
  const stamp = rateStore.get(userId) ?? [];
  const window = stamp.filter((t) => now - t < RATE_WINDOW_MS);
  rateStore.set(userId, window);

  if (window.length >= RATE_MAX) {
    return { ok: false, retryAfterMs: RATE_WINDOW_MS - (now - window[0]) };
  }

  window.push(now);
  rateStore.set(userId, window);
  return { ok: true, retryAfterMs: 0 };
}

// ------------------------------------------------------------
// HELPERS
// ------------------------------------------------------------

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

function friendlyError(errorKey: string): string {
  const map: Record<string, string> = {
    auth: "You need to be signed in to use SkillX AI.",
    rate: "You are sending requests too quickly. Please wait a moment and try again.",
    not_configured: "SkillX AI is not configured yet. Please try again later.",
    ai: "SkillX AI is temporarily unavailable. Please try again.",
    supabase: "SkillX AI could not load data right now. Please try again.",
    invalid: "SkillX AI couldn't understand that. Please try rephrasing your request.",
    method: "This endpoint only accepts POST requests.",
  };
  return map[errorKey] ?? "SkillX AI is temporarily unavailable. Please try again.";
}

function sanitizeHistory(raw: unknown): ConversationTurn[] {
  if (!Array.isArray(raw)) return [];

  const out: ConversationTurn[] = [];
  const source = raw.slice(-8);

  for (const item of source) {
    if (!item || typeof item !== "object") continue;
    const record = item as Record<string, unknown>;
    const role =
      record.role === "user" || record.role === "assistant"
        ? record.role
        : undefined;
    const message =
      typeof record.message === "string" ? record.message.trim().slice(0, 500) : "";
    if (!role || !message) continue;

    let skills: string[] = [];
    if (Array.isArray(record.skills)) {
      skills = record.skills
        .filter((s): s is string => typeof s === "string" && s.length > 0)
        .slice(0, 12);
    }

    out.push({ role, message, skills });
  }

  return out;
}

const BASIC_CHAT_RE =
  /^(hi|hello|hey|thanks|thank you|who are you|what can you do|help)\b.*$/i;

const SHOW_MORE = /\b(more|others?)\b/i;
const IS_MORE_REQUEST =
  /(show|find|get|see|load|there|who|any)\s+(more|others?)\b/i;

function isShowMoreRequest(message: string): boolean {
  return IS_MORE_REQUEST.test(message) && SHOW_MORE.test(message);
}

async function loadAvailableSkillNames(
  supabase: ReturnType<typeof createClient>,
): Promise<string[]> {
  const { data, error } = await supabase
    .from("skills")
    .select("name")
    .order("name")
    .limit(300);

  if (error) return [];
  return (data ?? [])
    .map((row) => row.name?.toString())
    .filter((name): name is string => Boolean(name) && name.length > 0)
    .slice(0, 250);
}

async function loadUserContext(
  supabase: ReturnType<typeof createClient>,
  userId: string,
): Promise<string> {
  const parts: string[] = [];

  const { data: profile } = await supabase
    .from("profiles")
    .select("department, full_name")
    .eq("id", userId)
    .maybeSingle();

  if (profile?.department) {
    parts.push(`student from the ${profile.department} department`);
  }
  if (profile?.full_name) {
    parts.push(`their name is ${profile.full_name}`);
  }

  const { data: userSkillRows } = await supabase
    .from("user_skills")
    .select("skill_type, skills ( name )")
    .eq("user_id", userId);

  const teaching: string[] = [];
  const learning: string[] = [];

  for (const row of userSkillRows ?? []) {
    const nested = row.skills as { name?: string } | { name?: string }[] | null;
    const name = Array.isArray(nested) ? nested[0]?.name : nested?.name;
    if (!name) continue;
    if (row.skill_type === "teach") teaching.push(name);
    if (row.skill_type === "learn") learning.push(name);
  }

  if (teaching.length > 0) {
    parts.push(`they already teach: ${teaching.join(", ")}`);
  }
  if (learning.length > 0) {
    parts.push(`they are learning: ${learning.join(", ")}`);
  }

  return parts.join(". ");
}

// ------------------------------------------------------------
// MAIN HANDLER
// ------------------------------------------------------------

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  if (req.method !== "POST") {
    return json({ message: friendlyError("method") }, 405);
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const supabaseKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");

  if (!supabaseUrl || !supabaseKey) {
    console.error("skillx-ai: missing Supabase environment.");
    return json({ message: friendlyError("not_configured") }, 500);
  }

  const authHeader = req.headers.get("Authorization") ?? "";

  const supabase = createClient(supabaseUrl, supabaseKey, {
    global: { headers: { Authorization: authHeader } },
    auth: { persistSession: false },
  });

  const {
    data: { user },
    error: authError,
  } = await supabase.auth.getUser();

  if (authError || !user?.id) {
    return json({ message: friendlyError("auth") }, 401);
  }
  const userId = user.id;

  const rate = rateCheck(userId);
  if (!rate.ok) {
    return json({ message: friendlyError("rate") }, 429);
  }

  // ---- Parse & validate body ---------------------------------
  let body: Record<string, unknown>;
  try {
    body = await req.json();
  } catch {
    return json({ message: friendlyError("invalid") }, 400);
  }

  const message =
    typeof body.message === "string" ? body.message.trim() : "";
  if (!message || message.length === 0 || message.length > 600) {
    return json({ message: friendlyError("invalid") }, 400);
  }

  const history = sanitizeHistory(body.history);
  const requestedLimit = Number(body.limit ?? 5);
  const limit = Number.isFinite(requestedLimit)
    ? Math.min(12, Math.max(1, Math.floor(requestedLimit)))
    : 5;
  const requestedOffset = Number(body.offset ?? 0);
  const offset = Number.isFinite(requestedOffset)
    ? Math.max(0, Math.floor(requestedOffset))
    : 0;

  try {
    // ---- Friendly guidance for plain chat (no AI needed) -------
    if (BASIC_CHAT_RE.test(message) || isPlainChat(message)) {
      return json({
        message:
          "Hey! 👋 I help you find the right person to learn from. " +
          "Tell me what you want to learn — for example, \"I want to learn Java\" " +
          "or \"find me a Flutter mentor for placements\".",
        intent: "other",
        goal: null,
        skills: [],
        resolved_skills: [],
        unmatched_skills: [],
        related_skills: [],
        department_filter: false,
        recommendations: [],
        total: 0,
        has_more: false,
        is_fallback: false,
      });
    }

    let intent: SkillIntent;

    // ---- "Show more" shortcut (reuses the last real request) ---
    if (isShowMoreRequest(message)) {
      const lastAssistant = [...history].reverse().find(
        (t) => t.role === "assistant" && (t.skills?.length ?? 0) > 0,
      );
      if (lastAssistant?.skills?.length) {
        intent = {
          intent: "learn",
          skills: lastAssistant.skills!.slice(0, 6),
          related_skills: [],
          goal: "",
          refines: true,
          department_filter: false,
        };
      } else {
        intent = tokenFallbackIntent(message);
      }
    } else {
      // ---- AI intent extraction ---------------------------------
      if (!Deno.env.get("AI_API_KEY")) {
        return json({ message: friendlyError("not_configured") }, 503);
      }

      const availableSkills = await loadAvailableSkillNames(supabase);
      const userContext = await loadUserContext(supabase, userId);

      const provider = new AiProvider(loadProviderConfig());

      intent = await extractSkillIntent(provider, {
        message,
        turns: history,
        availableSkills,
        userContext,
      });
    }

    if (intent.intent !== "learn" ||
      (intent.skills.length === 0 && intent.related_skills.length === 0)) {
      return json({
        message:
          "I'm here to help you find someone to learn from. " +
          "Try telling me a skill you want to learn, like \"Java\" or \"Flutter\".",
        intent: intent.intent,
        goal: intent.goal || null,
        skills: [],
        resolved_skills: [],
        unmatched_skills: [],
        related_skills: [],
        department_filter: false,
        recommendations: [],
        total: 0,
        has_more: false,
        is_fallback: false,
      });
    }

    // ---- Database-aware resolution (source of truth) -----------
    const resolution = await resolveSkills(
      supabase,
      intent.skills,
      intent.related_skills,
    );

    const outcome = await matchAndRecommend(supabase, {
      currentUserId: userId,
      primarySkills: resolution.primaryResolved,
      relatedSkills: resolution.relatedResolved,
      limit,
      offset,
    });

    // ---- Department filter (only if the DB supports it) --------
    let departmentFiltered = false;
    if ((intent.department_filter || body.department_filter === true) &&
        resolution.primaryResolved.length > 0) {
      const { data: profile } = await supabase
        .from("profiles")
        .select("department")
        .eq("id", userId)
        .maybeSingle();
      const myDept = profile?.department?.toString();
      if (myDept) {
        const kept = outcome.recommendations.filter(
          (r) => r.department.trim().toLowerCase() === myDept.toLowerCase(),
        );
        departmentFiltered = kept.length !== outcome.recommendations.length;
        outcome.recommendations.splice(0, outcome.recommendations.length);
        outcome.recommendations.push(...kept);
        outcome.total = kept.length;
        outcome.hasMore = false;
      }
    }

    const messageText = departmentFiltered
      ? `Here are the SkillX members from your department who teach ${resolution.primaryResolved.map((s) => s.name).join(" and ") || "that skill"}.`
      : buildResponseMessage({
          primaryResolved: resolution.primaryResolved.map((s) => s.name),
          primaryMissing: resolution.primaryMissing,
          relatedResolved: resolution.relatedResolved.map((s) => s.name),
          recommendations: outcome.recommendations.length,
          total: outcome.total,
          refines: intent.refines || history.some((t) => t.role === "user"),
          isFallback: outcome.isFallback,
        });

    const response: AiResponse = {
      message: messageText,
      intent: intent.intent,
      goal: intent.goal || null,
      skills: intent.skills,
      resolved_skills: resolution.primaryResolved.map((s) => s.name),
      unmatched_skills: resolution.primaryMissing,
      related_skills: resolution.relatedResolved.map((s) => s.name),
      department_filter: departmentFiltered,
      recommendations: outcome.recommendations,
      total: outcome.total,
      has_more: outcome.hasMore,
      is_fallback: outcome.isFallback,
    };

    return json(response);
  } catch (err) {
    console.error("skillx-ai unexpected error:", err);
    return json({ message: friendlyError("ai") }, 500);
  }
});

function isPlainChat(message: string): boolean {
  const words = message.toLowerCase().replace(/[^a-z0-9\s]/g, " ");
  const tokens = words.split(/\s+/).filter(Boolean).length;
  if (tokens > 1) return false;

  const hasSkillMarker =
    /learn|teach|mentor|teacher|teacher for|study|master|improve|become|prepare|skill|who teaches/.test(
      message.toLowerCase(),
    );
  return !hasSkillMarker;
}