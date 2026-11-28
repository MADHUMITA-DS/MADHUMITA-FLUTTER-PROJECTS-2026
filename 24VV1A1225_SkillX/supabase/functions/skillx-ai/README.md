# SkillX AI — Supabase Edge Function

Server-side AI layer for the **SkillX AI** skill-discovery feature.

The Flutter app never touches an AI provider or the service-role key. It calls
this function, which authenticates the user, extracts a structured learning
intent, queries the **real** SkillX database, ranks real teachers, and returns
structured recommendations.

## Architecture

```
Flutter (authenticated user)
   → POST /functions/v1/skillx-ai   { message, history, limit?, offset? }
   → verify JWT + rate limit
   → AI provider extracts structured intent (JSON only)
   → resolve skills against public.skills          (source of truth)
   → find real teachers via public.user_skills
   → public profile data + reviews ratings
   → exclude blocked users
   → explainable ranking
   → structured response
   → Flutter renders recommendation cards
```

## Deploy

```bash
# 1. Set the AI provider secret (server-side only, never in the app)
supabase secrets set AI_API_KEY=sk-your-provider-key

# 2. Optional provider tuning
supabase secrets set AI_BASE_URL=https://api.openai.com/v1
supabase secrets set AI_MODEL=gpt-4o-mini
supabase secrets set AI_TIMEOUT_MS=30000

# 3. Deploy the function
supabase functions deploy skillx-ai
```

The function requires no database migration. It reads existing SkillX tables
(`skills`, `user_skills`, `profiles`, `reviews`, `blocked_users`) through the
Supabase query builder only — no raw SQL, no arbitrary AI-generated queries.

## Provider abstraction

`_shared/provider.ts` wraps any **OpenAI-compatible** `/chat/completions`
endpoint. Swap providers (OpenAI, Azure OpenAI, Groq, Together, local vLLM…)
by changing `AI_BASE_URL` and `AI_MODEL` — no code changes.

## Security notes

- Require auth: unauthenticated calls return `401`.
- `SUPABASE_SERVICE_ROLE_KEY` stays server-side.
- The model receives only public skill names + the user's own message.
- The model can never browse the database or run SQL.
- Only public profile fields and aggregate review ratings are returned.