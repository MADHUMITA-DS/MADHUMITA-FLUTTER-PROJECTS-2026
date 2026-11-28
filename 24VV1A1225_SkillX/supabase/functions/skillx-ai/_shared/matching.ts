// ============================================================
// SKILLX AI — DATABASE-AWARE MATCHING & RANKING
//
// Source of truth: public.skills + public.user_skills +
// public.profiles + public.reviews + public.blocked_users.
//
// The model can REQUEST a skill (e.g. "Java") but the backend
// decides exactly how that skill is queried. All queries are
// parameterized through the Supabase query builder — no raw,
// model-generated SQL is ever executed.
//
// Ranking is completely transparent and explainable. We expose
// human-readable reasons ("teaches Java and Spring Boot") and
// never claim fake percentages, fake expertise or fake stats.
// ============================================================

import type { SupabaseClient } from "npm:@supabase/supabase-js@2";

export interface SkillRow {
  id: number;
  name: string;
}

interface CandidateUser {
  user_id: string;
  full_name: string;
  profile_image: string | null;
  bio: string;
  college: string;
  department: string;
  year_of_study: string;
  teaching_skills: string[];
  matched_exact: string[];
  matched_related: string[];
  average_rating: number;
  review_count: number;
}

export interface Recommendation {
  user_id: string;
  full_name: string;
  profile_image: string | null;
  bio: string;
  college: string;
  department: string;
  year_of_study: string;
  teaching_skills: string[];
  matched_skills: string[];
  matched_skill_ids: number[];
  exact_matches: number;
  average_rating: number;
  review_count: number;
  reason: string;
}

export interface SkillResolution {
  primaryResolved: SkillRow[];
  primaryMissing: string[];
  relatedResolved: SkillRow[];
}

export interface MatchOutcome {
  recommendations: Recommendation[];
  total: number;
  hasMore: boolean;
  /**
   * True when no direct teacher was found for the requested skills and the
   * recommendations were filled with general SkillX members the user can
   * still connect with.
   */
  isFallback: boolean;
}

// Shorthand aliases so natural requests like "DSA" or "ML" can
// resolve to the real skill names actually registered in SkillX.
const SKILL_ALIASES: Record<string, string[]> = {
  dsa: ["DSA", "Data Structures", "Algorithms"],
  "data structures": ["Data Structures", "DSA"],
  algorithms: ["Algorithms", "DSA"],
  ml: ["Machine Learning"],
  "machine learning": ["Machine Learning"],
  ai: ["Artificial Intelligence"],
  "artificial intelligence": ["Artificial Intelligence"],
  "web dev": ["Web Development"],
  "web development": ["Web Development"],
  rdbms: ["SQL", "Databases"],
  dbms: ["Databases", "SQL"],
  js: ["JavaScript"],
  ts: ["TypeScript"],
  node: ["Node.js"],
  react: ["React", "React Native"],
  backend: ["Backend Development"],
  "backend development": ["Backend Development"],
  frontend: ["Frontend Development"],
  "frontend development": ["Frontend Development"],
  ui: ["UI/UX"],
  ux: ["UI/UX"],
  "ui/ux": ["UI/UX"],
};

// ============================================================
// SKILL RESOLUTION (skills table is the source of truth)
// ============================================================

export async function resolveSkills(
  supabase: SupabaseClient,
  primary: string[],
  related: string[],
): Promise<SkillResolution> {
  const primaryResolved = [] as SkillRow[];
  const primaryMissing = [] as string[];

  for (const term of primary) {
    const row = await findSkill(supabase, term);
    if (row) {
      primaryResolved.push(row);
    } else {
      primaryMissing.push(term);
    }
  }

  const relatedResolved = [] as SkillRow[];
  for (const term of related) {
    const row = await findSkill(supabase, term);
    if (row) {
      // Do not duplicate a skill already resolved as primary.
      const already = [...primaryResolved, ...relatedResolved].some(
        (r) => r.name.toLowerCase() === row.name.toLowerCase(),
      );
      if (!already) relatedResolved.push(row);
    }
  }

  return { primaryResolved, primaryMissing, relatedResolved };
}

async function findSkill(
  supabase: SupabaseClient,
  rawTerm: string,
): Promise<SkillRow | null> {
  const term = rawTerm.trim().slice(0, 60);
  if (!term) return null;

  // 1. Exact, case-insensitive match first.
  const exact = await querySkill(supabase, term, true);
  if (exact) return exact;

  // 2. Word-token fuzzy match ("Java" must not match "JavaScript").
  const fuzzy = await querySkill(supabase, `%${escapeLike(term)}%`, false);
  if (fuzzy) return fuzzy;

  // 3. Common shorthand aliases.
  const aliases = SKILL_ALIASES[_normalize(term)] ?? [];
  for (const alias of aliases) {
    const viaAlias = await querySkill(supabase, alias, true);
    if (viaAlias) return viaAlias;
  }

  return null;
}

async function querySkill(
  supabase: SupabaseClient,
  pattern: string,
  exactOnly: boolean,
): Promise<SkillRow | null> {
  const { data, error } = await supabase
    .from("skills")
    .select("id, name")
    .ilike("name", pattern)
    .order("name")
    .limit(8);

  if (error || !data || data.length === 0) {
    if (error) {
      console.error("skillx-ai skill lookup error:", error.message);
    }
    return null;
  }

  const matches = exactOnly
    ? data
    : data.filter((row) => tokensMatch(termOf(pattern), row.name));

  if (matches.length === 0) return null;

  matches.sort(
    (a, b) =>
      a.name.length - b.name.length ||
      a.name.localeCompare(b.name),
  );

  return { id: Number(matches[0].id), name: matches[0].name };
}

function termOf(pattern: string): string {
  return pattern.replace(/^%|%$/g, "");
}

/**
 * For fuzzy matches every token of the term must appear as a
 * whole word inside the real skill name, preventing over-matches
 * like "Java" → "JavaScript" or "C" → "C++".
 */
function tokensMatch(term: string, name: string): boolean {
  const termTokens = term.toLowerCase().split(/\s+/).filter(Boolean);
  const nameTokens = new Set(
    name.toLowerCase().split(/\s+/).filter(Boolean),
  );
  return termTokens.every((t) => nameTokens.has(t));
}

function escapeLike(value: string): string {
  return value.replace(/[%_\\]/g, (c) => `\\${c}`);
}

function _normalize(value: string): string {
  return value.trim().toLowerCase().replace(/\s{2,}/g, " ");
}

// ============================================================
// CANDIDATE SEARCH
// ============================================================

async function findTeacherMap(
  supabase: SupabaseClient,
  skillIds: number[],
  currentUserId: string,
): Promise<Map<string, Set<number>>> {
  const byUser = new Map<string, Set<number>>();
  if (skillIds.length === 0) return byUser;

  const { data, error } = await supabase
    .from("user_skills")
    .select("user_id, skill_id")
    .in("skill_id", skillIds)
    .eq("skill_type", "teach");

  if (error) {
    console.error("skillx-ai teacher lookup error:", error.message);
    return byUser;
  }

  for (const row of data ?? []) {
    const uid = row.user_id?.toString();
    const sid = Number(row.skill_id);
    if (!uid || !Number.isFinite(sid) || uid === currentUserId) continue;
    if (!byUser.has(uid)) byUser.set(uid, new Set());
    byUser.get(uid)!.add(sid);
  }

  return byUser;
}

async function fetchProfiles(
  supabase: SupabaseClient,
  userIds: string[],
): Promise<Map<string, Record<string, unknown>>> {
  const out = new Map<string, Record<string, unknown>>();
  if (userIds.length === 0) return out;

  const { data } = await supabase
    .from("profiles")
    .select(
      "id, full_name, profile_image, bio, college, department, year_of_study",
    )
    .in("id", userIds);

  for (const row of data ?? []) {
    const id = row.id?.toString();
    if (id) out.set(id, row);
  }

  return out;
}

async function fetchRatings(
  supabase: SupabaseClient,
  userIds: string[],
): Promise<Map<string, { average: number; count: number }>> {
  const out = new Map<string, { average: number; count: number }>();
  if (userIds.length === 0) return out;

  for (const id of userIds) {
    out.set(id, { average: 0, count: 0 });
  }

  const { data } = await supabase
    .from("reviews")
    .select("reviewed_user_id, rating")
    .in("reviewed_user_id", userIds);

  for (const row of data ?? []) {
    const uid = row.reviewed_user_id?.toString();
    const rating = Number(row.rating);
    if (!uid || !out.has(uid) || !Number.isFinite(rating) || rating <= 0) {
      continue;
    }
    const current = out.get(uid)!;
    current.average += rating;
    current.count += 1;
  }

  for (const id of userIds) {
    const entry = out.get(id);
    if (entry && entry.count > 0) {
      entry.average = Math.round((entry.average / entry.count) * 10) / 10;
    }
  }

  return out;
}

interface TeachingSkillRow {
  id: number;
  name: string;
}

async function fetchTeachingSkills(
  supabase: SupabaseClient,
  userIds: string[],
): Promise<Map<string, TeachingSkillRow[]>> {
  const out = new Map<string, TeachingSkillRow[]>();
  if (userIds.length === 0) return out;

  const { data, error } = await supabase
    .from("user_skills")
    .select("user_id, skills ( id, name )")
    .in("user_id", userIds)
    .eq("skill_type", "teach");

  if (error || !data) {
    if (error) {
      console.error("skillx-ai teaching skills lookup error:", error.message);
    }
    return out;
  }

  for (const row of data ?? []) {
    const uid = row.user_id?.toString();
    if (!uid) continue;
    const nested = row.skills as
      | { id?: number; name?: string }
      | { id?: number; name?: string }[]
      | null;
    const first = Array.isArray(nested) ? nested[0] : nested;
    const name = first?.name;
    if (!name) continue;
    const id = Number(first?.id);
    if (!Number.isFinite(id)) continue;
    if (!out.has(uid)) out.set(uid, []);
    out.get(uid)!.push({ id, name });
  }

  return out;
}

// ------------------------------------------------------------
// FALLBACK PEOPLE
//
// When NOTHING (primary or related) resolves to a real teacher,
// we still want to give the user real people to reach out to.
// These are genuine SkillX members who registered a teaching
// skill — never invented data — ordered by profile quality so
// the "people you may connect with" list is actually useful.
// ------------------------------------------------------------

async function findFallbackPeople(
  supabase: SupabaseClient,
  currentUserId: string,
  limit: number,
): Promise<CandidateUser[]> {
  const { data, error } = await supabase
    .from("user_skills")
    .select("user_id")
    .eq("skill_type", "teach");

  if (error || !data || data.length === 0) {
    if (error) {
      console.error("skillx-ai fallback lookup error:", error.message);
    }
    return [];
  }

  const userIds = [
    ...new Set(
      data
        .map((row) => row.user_id?.toString())
        .filter((id): id is string => Boolean(id) && id !== currentUserId),
    ),
  ].slice(0, 200);

  const blocked = await blockedIds(supabase, currentUserId);
  const remaining = userIds.filter((id) => !blocked.has(id));

  const profiles = await fetchProfiles(supabase, remaining);
  const ratings = await fetchRatings(supabase, remaining);

  const candidates: CandidateUser[] = [];

  for (const userId of remaining) {
    const profile = profiles.get(userId);
    if (!profile) continue;

    const rating = ratings.get(userId) ?? { average: 0, count: 0 };

    candidates.push({
      user_id: userId,
      full_name: profile.full_name?.toString() || "SkillX User",
      profile_image: profile.profile_image?.toString() || null,
      bio: profile.bio?.toString() || "",
      college: profile.college?.toString() || "",
      department: profile.department?.toString() || "",
      year_of_study: profile.year_of_study?.toString() || "",
      teaching_skills: [],
      matched_exact: [],
      matched_related: [],
      average_rating: rating.average,
      review_count: rating.count,
    });
  }

  candidates.sort(
    (a, b) =>
      b.review_count - a.review_count ||
      b.average_rating - a.average_rating ||
      a.full_name.localeCompare(b.full_name),
  );

  return candidates.slice(0, limit);
}

async function blockedIds(
  supabase: SupabaseClient,
  currentUserId: string,
): Promise<Set<string>> {
  const blocked = new Set<string>();

  const { data } = await supabase
    .from("blocked_users")
    .select("blocker_id, blocked_user_id")
    .or(`blocker_id.eq.${currentUserId},blocked_user_id.eq.${currentUserId}`);

  for (const row of data ?? []) {
    if (row.blocker_id?.toString() === currentUserId) {
      blocked.add(row.blocked_user_id?.toString() ?? "");
    }
    if (row.blocked_user_id?.toString() === currentUserId) {
      blocked.add(row.blocker_id?.toString() ?? "");
    }
  }

  blocked.delete("");
  return blocked;
}

// ============================================================
// TRANSPARENT RANKING
//
// Ordering weights — all explainable from profile data:
//   exact skill match       → high weight per match
//   related skill match     → lower weight per match
//   profile completeness    → small bonus
//   healthy review record   → small supporting weight
// The score is used ONLY for ordering; the UI shows human
// readable reasons, never a fabricated "98% match".
// ============================================================

function rankCandidates(
  candidates: CandidateUser[],
  primary: SkillRow[],
  related: SkillRow[],
): CandidateUser[] {
  void related;

  const primaryNames = new Set(primary.map((s) => s.name.toLowerCase()));

  const scored = candidates.map((candidate) => {
    const exact = candidate.matched_exact.length;
    const relatedCount = candidate.matched_related.length;

    const hasStrongProfile =
      candidate.bio.trim().length > 20 &&
      (candidate.college.trim().length > 0 ||
        candidate.department.trim().length > 0);
    const hasPartialProfile =
      candidate.bio.trim().length > 0 ||
      candidate.college.trim().length > 0 ||
      candidate.department.trim().length > 0;
    const profileBase = hasStrongProfile ? 0.6 : hasPartialProfile ? 0.3 : 0.0;

    const ratingWeight =
      candidate.review_count === 0
        ? 0.0
        : candidate.average_rating >= 4.5
        ? 0.25
        : candidate.average_rating >= 3.5
        ? 0.15
        : 0.05;

    void primaryNames;

    return {
      candidate,
      score: exact * 3.0 + relatedCount * 1.0 + profileBase + ratingWeight,
      exact,
    };
  });

  scored.sort(
    (a, b) =>
      b.score - a.score ||
      b.exact - a.exact ||
      b.candidate.review_count - a.candidate.review_count ||
      a.candidate.full_name.localeCompare(b.candidate.full_name),
  );

  return scored.map((s) => s.candidate);
}

// ============================================================
// PIPELINE
// ============================================================

export async function matchAndRecommend(
  supabase: SupabaseClient,
  opts: {
    currentUserId: string;
    primarySkills: SkillRow[];
    relatedSkills: SkillRow[];
    limit: number;
    offset: number;
  },
): Promise<MatchOutcome> {
  const skillIds = [
    ...new Set([
      ...opts.primarySkills.map((s) => s.id),
      ...opts.relatedSkills.map((s) => s.id),
    ]),
  ];

  const [teacherMap, blocked] = await Promise.all([
    findTeacherMap(supabase, skillIds, opts.currentUserId),
    blockedIds(supabase, opts.currentUserId),
  ]);

  const candidateIds = [...teacherMap.keys()].filter(
    (id) => !blocked.has(id),
  );

  const profiles = await fetchProfiles(supabase, candidateIds);
  const ratings = await fetchRatings(supabase, candidateIds);

  const candidates: CandidateUser[] = [];

  for (const [userId, skillIdSet] of teacherMap) {
    if (blocked.has(userId)) continue;
    const profile = profiles.get(userId);
    if (!profile) continue;

    const matchedExact = opts.primarySkills
      .filter((s) => skillIdSet.has(s.id))
      .map((s) => s.name);
    const matchedRelated = opts.relatedSkills
      .filter((s) => skillIdSet.has(s.id))
      .map((s) => s.name);

    const rating = ratings.get(userId);

    candidates.push({
      user_id: userId,
      full_name: profile.full_name?.toString() || "SkillX User",
      profile_image: profile.profile_image?.toString() || null,
      bio: profile.bio?.toString() || "",
      college: profile.college?.toString() || "",
      department: profile.department?.toString() || "",
      year_of_study: profile.year_of_study?.toString() || "",
      teaching_skills: [],
      matched_exact: matchedExact,
      matched_related: matchedRelated.filter(
        (name) => !matchedExact.includes(name),
      ),
      average_rating: rating?.average ?? 0,
      review_count: rating?.count ?? 0,
    });
  }

  const ranked = rankCandidates(candidates, opts.primarySkills, opts.relatedSkills);

  const hadMatches = ranked.length > 0;

  // Nothing teaches the requested skills — fall back to real members the
  // user can still connect with instead of returning an empty result.
  const finalCandidates = hadMatches
    ? ranked
    : await findFallbackPeople(supabase, opts.currentUserId, opts.limit);

  const total = finalCandidates.length;
  const slice = finalCandidates.slice(opts.offset, opts.offset + opts.limit);

  // Only fetch full teaching-skill lists for the users we actually
  // recommend — a small, bounded query.
  const fullSkills = await fetchTeachingSkills(
    supabase,
    slice.map((c) => c.user_id),
  );

  const recommendations = slice.map((candidate) => {
    const fullRows = fullSkills.get(candidate.user_id) ?? [];
    const fullNames = fullRows.map((row) => row.name);
    const extra = fullNames.filter(
      (name) =>
        !candidate.matched_exact.includes(name) &&
        !candidate.matched_related.includes(name),
    );

    const matchedNamesLower = new Set(
      [...candidate.matched_exact, ...candidate.matched_related].map((n) =>
        n.toLowerCase(),
      ),
    );
    const matchedSkillIds = fullRows
      .filter((row) => matchedNamesLower.has(row.name.toLowerCase()))
      .map((row) => row.id);

    return {
      user_id: candidate.user_id,
      full_name: candidate.full_name,
      profile_image: candidate.profile_image,
      bio: candidate.bio,
      college: candidate.college,
      department: candidate.department,
      year_of_study: candidate.year_of_study,
      teaching_skills: [
        ...candidate.matched_exact,
        ...candidate.matched_related,
        ...extra,
      ],
      matched_skills: [
        ...candidate.matched_exact,
        ...candidate.matched_related,
      ],
      matched_skill_ids: matchedSkillIds,
      exact_matches: candidate.matched_exact.length,
      average_rating: candidate.average_rating,
      review_count: candidate.review_count,
      reason: hadMatches
        ? buildReason(
            candidate.full_name,
            candidate.matched_exact,
            candidate.matched_related,
          )
        : fallbackReason(candidate.full_name, fullNames),
    };
  });

  return {
    recommendations,
    total,
    hasMore: opts.offset + opts.limit < total,
    isFallback: !hadMatches && recommendations.length > 0,
  };
}

function fallbackReason(name: string, teaching: string[]): string {
  if (teaching.length === 0) {
    return `${name} is a SkillX member you can reach out to.`;
  }
  return `${name} is a SkillX member who can teach ${friendlyList(teaching)} — connect with them to learn together.`;
}

function buildReason(
  name: string,
  exact: string[],
  related: string[],
): string {
  if (exact.length === 0 && related.length === 0) {
    return "Recommended based on their public SkillX profile.";
  }

  if (exact.length > 0 && related.length > 0) {
    return `${name} teaches ${friendlyList(exact)} — matching your request — and also knows ${friendlyList(related)}.`;
  }

  if (exact.length > 0) {
    if (exact.length === 1) {
      return `${name} teaches ${exact[0]}, which matches the skill you mentioned.`;
    }
    return `${name} teaches ${friendlyList(exact)}, matching both skills in your request.`;
  }

  return `${name} teaches ${friendlyList(related)}, which is related to the skills you mentioned.`;
}

// ============================================================
// RESPONSE MESSAGE (generated only from real returned data)
// ============================================================

export function buildResponseMessage(opts: {
  primaryResolved: string[];
  primaryMissing: string[];
  relatedResolved: string[];
  recommendations: number;
  total: number;
  refines: boolean;
  isFallback?: boolean;
}): string {
  // No direct teacher found: tell the user clearly, then point them to
  // real members they can still connect with.
  if (opts.isFallback && opts.recommendations > 0) {
    const skillLabel =
      opts.primaryResolved.length > 0
        ? friendlyList(opts.primaryResolved)
        : opts.primaryMissing.length > 0
          ? friendlyList(opts.primaryMissing)
          : "that skill";

    return `No one with the skill "${skillLabel}" was found right now, but you may connect with the following people:`;
  }

  if (opts.total === 0) {
    const base =
      opts.primaryResolved.length > 0
        ? `I couldn't find anyone currently offering ${friendlyList(opts.primaryResolved)} as a teaching skill right now.`
        : "I couldn't find anyone matching that skill right now.";

    const relatedNote =
      opts.relatedResolved.length > 0 &&
      opts.primaryMissing.length === 0
        ? ` I did find students who teach ${friendlyList(opts.relatedResolved)}.`
        : "";

    return base + relatedNote;
  }

  const target = friendlyList(opts.primaryResolved.length > 0
    ? opts.primaryResolved
    : opts.relatedResolved);

  if (opts.refines) {
    return `Here are the SkillX members who teach ${target}.`;
  }

  return `Great! I found ${opts.total} student${opts.total === 1 ? "" : "s"} who teach ${target}. Here are some people you can learn from.`;
}

function friendlyList(items: string[]): string {
  if (items.length === 0) return "";
  if (items.length === 1) return items[0];
  if (items.length === 2) return `${items[0]} and ${items[1]}`;
  return `${items.slice(0, -1).join(", ")}, and ${items[items.length - 1]}`;
}