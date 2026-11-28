// ============================================================
// SKILLX AI — INTENT & SKILL EXTRACTION
//
// The model's only job is to turn the student's natural-language
// message into a structured learning intent. All database
// decisions stay in server-side code: the model never executes
// SQL, never browses the database, and never fabricates users.
// The database remains the source of truth.
// ============================================================

import type { AiProvider, ChatMessage } from "./provider.ts";

export interface SkillIntent {
  intent: "learn" | "other";
  skills: string[];
  related_skills: string[];
  goal: string;
  refines: boolean;
  department_filter: boolean;
}

export interface ConversationTurn {
  role: "user" | "assistant";
  message: string;
  skills?: string[];
}

const MAX_SKILLS = 8;
const MAX_SKILL_LEN = 40;

export function buildSystemPrompt(availableSkills: string[]): string {
  const skillList =
    availableSkills.length > 0
      ? availableSkills.join(", ")
      : "(SkillX currently has very few skills registered)";

  return [
    "You are SkillX AI, an assistant for a student skill exchange platform.",
    "Your job is to understand what the authenticated student wants to learn",
    "and identify the relevant skills to search for.",

    "You must NEVER invent SkillX users, skills, ratings, profiles, or availability.",
    "Database results are the source of truth.",
    "Only recommend services built from the database results provided to you.",

    "The available skills that actually exist in the SkillX database are listed",
    "in the user message as 'Available SkillX skills'. When your answer names a",
    "skill, prefer the real names from that list and copy them exactly.",

    "Return ONLY a single JSON object, no markdown, no commentary:",
    JSON.stringify(
      {
        intent: "learn",
        skills: ["Java", "Spring Boot"],
        related_skills: ["SQL"],
        goal: "placement preparation",
        refines: false,
        department_filter: false,
      },
      null,
      2,
    ).slice(0, 400),

    "Field rules:",
    "- intent: 'learn' when the student wants to learn / get a teacher / find a mentor.",
    "  Use 'other' for anything else (chatting, requests unrelated to discovering teachers).",
    "- skills: the actual skills the student wants to learn RIGHT NOW.",
    "  If the new message narrows or adds to an earlier request, merge the earlier",
    "  context (shown as 'Previously identified skills') so the list is the CURRENT set.",
    "- related_skills: useful adjacent skills from the available list (keep it small, max 5).",
    "- goal: a short phrase describing the student's goal, or null.",
    "- refines: true only when this message adjusts or filters a previous request.",
    "- department_filter: true only when the student asks for people from their own",
    "  department/college (use the student context given in the user message).",
    "",
    "If the student is not asking to learn something with a real matching area, ",
    "return skills: [] and related_skills: [].",
  ].join("\n");
}

export function buildUserPrompt(
  message: string,
  turns: ConversationTurn[],
  availableSkills: string[],
  userContext: string,
): string {
  const lines: string[] = [];

  if (turns.length > 0) {
    const historyLines = turns.map((t) => {
      const base = `${t.role.toUpperCase()}: ${t.message}`;
      if (t.skills && t.skills.length > 0) {
        return `${base} [matched skills: ${t.skills.join(", ")}]`;
      }
      return base;
    });
    lines.push(
      "Earlier in this conversation:\n" + historyLines.join("\n"),
    );
  }

  if (userContext) {
    lines.push(`About the requesting student: ${userContext}`);
  }

  lines.push(`Available SkillX skills: ${skillListForPrompt(availableSkills)}`);
  lines.push("Current request from the student:");
  lines.push(message);

  return lines.join("\n\n");
}

function skillListForPrompt(skills: string[]): string {
  // Keep the model payload small: a few hundred public skill
  // names is enough; nothing private is ever sent.
  const capped = skills.slice(0, 250);
  return capped.length > 0 ? capped.join(", ") : "(none registered)";
}

export function defaultIntent(): SkillIntent {
  return {
    intent: "learn",
    skills: [],
    related_skills: [],
    goal: "",
    refines: false,
    department_filter: false,
  };
}

/**
 * Asks the AI provider to extract a structured intent and returns
 * a validated, sanitized instance. On any failure the original
 * message is tokenized as a minimal fallback so the request can
 * still be answered entirely from real database data.
 */
export async function extractSkillIntent(
  provider: AiProvider,
  opts: {
    message: string;
    turns: ConversationTurn[];
    availableSkills: string[];
    userContext: string;
  },
): Promise<SkillIntent> {
  const messages: ChatMessage[] = [
    {
      role: "system",
      content: buildSystemPrompt(opts.availableSkills),
    },
    {
      role: "user",
      content: buildUserPrompt(
        opts.message,
        opts.turns,
        opts.availableSkills,
        opts.userContext,
      ),
    },
  ];

  let raw = "";
  try {
    raw = await provider.complete(messages);
  } catch (err) {
    console.error("skillx-ai intent extraction failed:", err);
    return tokenFallbackIntent(opts.message);
  }

  const parsed = parseJsonObject(raw);
  if (!parsed) {
    return tokenFallbackIntent(opts.message);
  }

  return normalizeIntent(parsed, opts.message);
}

export function normalizeIntent(
  parsed: Record<string, unknown>,
  original: string,
): SkillIntent {
  const rawSkills = asStringArray(parsed.skills);
  const rawRelated = asStringArray(parsed.related_skills);

  const intent: SkillIntent = {
    intent:
      typeof parsed.intent === "string" && parsed.intent === "learn"
        ? "learn"
        : "other",
    skills: [...new Set(rawSkills)]
      .map(cleanSkill)
      .filter((s) => s.length > 0)
      .slice(0, MAX_SKILLS),
    related_skills: [...new Set(rawRelated)]
      .map(cleanSkill)
      .filter((s) => s.length > 0)
      .slice(0, 5),
    goal:
      typeof parsed.goal === "string" && parsed.goal.trim().length > 0
        ? parsed.goal.trim().slice(0, 120)
        : "",
    refines: parsed.refines === true,
    department_filter: parsed.department_filter === true,
  };

  const total = intent.skills.length + intent.related_skills.length;
  if (total === 0) {
    return tokenFallbackIntent(original);
  }

  // Sanitize by normalizing away non-name characters too.
  intent.skills = intent.skills.map(cleanSkill).filter((s) => s.length > 0);
  intent.related_skills = intent.related_skills
    .filter((s) => !intent.skills.includes(s))
    .map(cleanSkill)
    .filter((s) => s.length > 0);

  return intent;
}

function cleanSkill(value: string): string {
  return value.trim().replace(/\s{2,}/g, " ").slice(0, MAX_SKILL_LEN);
}

function asStringArray(value: unknown): string[] {
  if (!Array.isArray(value)) return [];
  return value
    .filter((item): item is string => typeof item === "string")
    .map((item) => item.trim())
    .filter((item) => item.length > 0);
}

/**
 * Fallback used when the AI is unreachable or returns garbage:
 * the request is answered with a deterministic word-based token
 * lookup against the real SkillX skills and SQL teacher search,
 * so NOTHING is ever invented.
 */
export function tokenFallbackIntent(message: string): SkillIntent {
  const normalized = message.toLowerCase();

  const tokens = normalized
    .replace(/[^a-z0-9\s+#./-]/g, " ")
    .split(/\s+/)
    .filter((t) => t.length > 1);

  const phrases = buildPhraseCandidates(normalized, tokens);

  const look = (s: string) => phrases.some((p) => p.includes(s));

  const skillMap: Record<string, string> = {
    "dsa": "DSA",
    "data structures": "Data Structures",
    "algorithms": "Algorithms",
    "java": "Java",
    "spring boot": "Spring Boot",
    "spring": "Spring Boot",
    "flutter": "Flutter",
    "dart": "Dart",
    "firebase": "Firebase",
    "sql": "SQL",
    "python": "Python",
    "javascript": "JavaScript",
    "react": "React",
    "html": "HTML",
    "css": "CSS",
    "web development": "Web Development",
    "machine learning": "Machine Learning",
    "ml": "Machine Learning",
    "artificial intelligence": "Artificial Intelligence",
    "node": "Node.js",
    "typescript": "TypeScript",
    "c++": "C++",
    "c": "C Programming",
    ".net": ".NET",
    "c#": "C#",
    "golang": "Go",
    "ui/ux": "UI/UX",
    "photoshop": "Photoshop",
    "figma": "Figma",
  };

  const skills: string[] = [];
  for (const [key, mapped] of Object.entries(skillMap)) {
    if (look(key)) skills.push(mapped);
  }

  const intent: SkillIntent = defaultIntent();
  intent.skills = [...new Set(skills)].slice(0, MAX_SKILLS);
  intent.refines = /also|only|who (knows?|have|teach)|and (knows?|have)/i.test(
    normalized,
  );
  intent.department_filter = /(my|same) department|my college|from my department/i.test(
    normalized,
  );
  return intent;
}

function buildPhraseCandidates(normalized: string, tokens: string[]): string[] {
  const candidates = [normalized];
  for (let i = 0; i < tokens.length - 1; i++) {
    candidates.push(`${tokens[i]} ${tokens[i + 1]}`);
  }
  return candidates;
}

/**
 * Extracts the first JSON object from an AI response. Handles
 * markdown fences and leading/trailing prose defensively.
 */
export function parseJsonObject(raw: string): Record<string, unknown> | null {
  const text = raw.trim();

  try {
    const direct = JSON.parse(text);
    if (direct && typeof direct === "object") {
      return direct as Record<string, unknown>;
    }
  } catch {
    // fall through to extraction
  }

  const fenced = text.match(/```(?:json)?\s*([\s\S]*?)```/);
  const candidate = fenced ? fenced[1] : text;

  const start = candidate.indexOf("{");
  const end = candidate.lastIndexOf("}");
  if (start === -1 || end <= start) return null;

  try {
    const obj = JSON.parse(candidate.slice(start, end + 1));
    if (obj && typeof obj === "object") {
      return obj as Record<string, unknown>;
    }
  } catch {
    return null;
  }

  return null;
}