-- ============================================================
-- 002: STUDY ROOM GROUP CHAT + SENT-REQUESTS VISIBILITY FIX
-- ============================================================

-- ------------------------------------------------------------
-- 1. GROUP CHAT TABLE
-- ------------------------------------------------------------

create table if not exists public.study_room_messages (
  id           uuid primary key default gen_random_uuid(),
  room_id      uuid not null references public.study_rooms(id) on delete cascade,
  user_id      uuid not null references auth.users(id) on delete cascade,
  message_text text,
  message_type text not null default 'text'
               check (message_type in ('text', 'image', 'file')),
  file_url     text,
  file_name    text,
  created_at   timestamptz not null default now()
);

create index if not exists study_room_messages_room_created_idx
  on public.study_room_messages (room_id, created_at);

alter table public.study_room_messages enable row level security;

-- Only active participants of the room can post messages.
create policy "study room chat: participants can post"
on public.study_room_messages for insert
to authenticated
with check (
  auth.uid() = user_id
  and exists (
    select 1 from public.study_room_participants p
    where p.room_id = study_room_messages.room_id
      and p.user_id = auth.uid()
      and p.left_at is null
  )
);

-- Only active participants can read the room chat.
create policy "study room chat: participants can read"
on public.study_room_messages for select
to authenticated
using (
  exists (
    select 1 from public.study_room_participants p
    where p.room_id = study_room_messages.room_id
      and p.user_id = auth.uid()
      and p.left_at is null
  )
);

-- ------------------------------------------------------------
-- 2. SENT REQUESTS VISIBILITY FIX
--
-- The remote RLS allowed a user to see requests only when they
-- were the RECEIVER, so rows they sent never showed up in the
-- "Sent" tab. This additive policy lets the sender read their
-- own outgoing requests too (multiple SELECT policies OR together).
-- ------------------------------------------------------------

drop policy if exists "exchange requests sender can view own sent"
  on public.exchange_requests;

create policy "exchange requests sender can view own sent"
on public.exchange_requests for select
to authenticated
using (sender_id = auth.uid());

-- ------------------------------------------------------------
-- 3. REALTIME PUBLICATION (idempotent)
-- ------------------------------------------------------------

do $$
begin
  alter publication supabase_realtime
    add table public.study_room_messages,
          public.exchange_requests;
exception
  when duplicate_object then null;
end $$;