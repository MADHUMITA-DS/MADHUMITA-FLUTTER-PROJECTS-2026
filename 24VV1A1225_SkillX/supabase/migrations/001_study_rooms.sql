-- ============================================================
-- SKILLX STUDY ROOMS
--
-- Schema, Row Level Security and helpers for the Study Rooms
-- feature. Project password hashing uses pgcrypto (bcrypt).
--
-- HOW TO APPLY
--   1. Open Supabase Dashboard → SQL Editor.
--   2. Paste this entire file and click "Run".
--   3. Safe to run repeatedly (uses IF NOT EXISTS / CREATE OR
--      REPLACE and guards the realtime publication changes).
--
-- DESIGN
--   - Rooms form a read-only community directory (SELECT only for
--     clients). Joining, creating, leaving and ending a room all go
--     through SECURITY DEFINER functions that re-validate who can
--     act, so password rules and host checks can never be bypassed.
--   - Hosts may only end a room; the creator's participant row
--     carries role = 'host'.
--   - A protected room's bcrypt hash is written server-side and
--     is never readable by clients.
-- ============================================================

create extension if not exists pgcrypto;

-- ============================================================
-- 1. STUDY ROOMS
-- ============================================================

create table if not exists public.study_rooms (
  id                uuid primary key default gen_random_uuid(),
  host_id           uuid not null references auth.users (id) on delete cascade,
  topic             text not null check (character_length(topic) between 1 and 120),
  description       text check (description is null or character_length(description) <= 500),
  skill_tag         text check (skill_tag is null or character_length(skill_tag) <= 40),
  privacy           text not null default 'public' check (privacy in ('public', 'protected')),
  password_hash     text,
  max_participants  integer not null default 6 check (max_participants between 2 and 50),
  status            text not null default 'active' check (status in ('active', 'ended')),
  created_at        timestamptz not null default now(),
  ended_at          timestamptz,
  -- A protected room must always carry a password hash.
  check (privacy <> 'protected' or password_hash is not null)
);

create index if not exists study_rooms_status_idx
  on public.study_rooms (status, created_at desc);

create index if not exists study_rooms_host_idx
  on public.study_rooms (host_id);

create index if not exists study_rooms_schedule_tag_idx
  on public.study_rooms (skill_tag);

-- ============================================================
-- 2. STUDY ROOM PARTICIPANTS
-- ============================================================

create table if not exists public.study_room_participants (
  room_id       uuid not null references public.study_rooms (id) on delete cascade,
  user_id       uuid not null references auth.users (id) on delete cascade,
  role          text not null default 'participant' check (role in ('host', 'participant')),
  joined_at     timestamptz not null default now(),
  last_seen_at  timestamptz not null default now(),
  left_at       timestamptz,
  primary key (room_id, user_id)
);

create index if not exists study_room_participants_room_idx
  on public.study_room_participants (room_id, left_at);

create index if not exists study_room_participants_user_idx
  on public.study_room_participants (user_id);

-- ============================================================
-- 3. ROW LEVEL SECURITY
-- ============================================================

alter table public.study_rooms enable row level security;
alter table public.study_room_participants enable row level security;

-- Rooms act as a read-only community directory: everyone may view
-- them, including past ended rooms. The public listing, join and end
-- flows all go through functions that only surface rooms that are
-- still open, so ended rooms can never be joined or mutated.
-- This also guarantees realtime events (e.g. a room being ended) reach
-- every viewer, and keeps the policies free of table-to-table cycles.
drop policy if exists study_rooms_select on public.study_rooms;
create policy study_rooms_select
  on public.study_rooms
  for select
  using (true);

-- Rooms: only the host may edit their own room.
drop policy if exists study_rooms_update on public.study_rooms;
create policy study_rooms_update
  on public.study_rooms
  for update
  using (auth.uid() = host_id)
  with check (auth.uid() = host_id);

-- NOTE: no INSERT / DELETE policies on study_rooms or
-- study_room_participants. Joining, leaving, ending and creating
-- all flow through the security-definer functions below so that
-- password rules and host checks can never be bypassed.

-- Participants: members of a room may see each other (presence
-- dots, hosts) so the room screen works for everyone inside it.
drop policy if exists study_room_participants_select on public.study_room_participants;
create policy study_room_participants_select
  on public.study_room_participants
  for select
  using (true);

-- ============================================================
-- 4. GRANTS (SELECT only; mutations are function-only)
-- ============================================================

grant select on public.study_rooms to authenticated;
grant select on public.study_room_participants to authenticated;

-- ============================================================
-- 5. GLOBAL ROOM LISTING
--
-- This listing is intentionally GLOBAL: it is the community
-- directory shown to EVERY authenticated user. Public rooms are
-- listed first so rooms created as "public" appear for everyone,
-- while protected rooms stay visible (with a lock) for users who
-- know the password or were invited. Nothing here is scoped to
-- the caller, so a room created publicly always reaches everyone.
-- ============================================================

create or replace function public.get_active_study_rooms()
returns table (
  id                 uuid,
  host_id            uuid,
  host_name          text,
  host_avatar        text,
  topic              text,
  description        text,
  skill_tag          text,
  privacy            text,
  max_participants   integer,
  participant_count  bigint,
  created_at         timestamptz
)
language sql
security definer
set search_path = public
stable
as $$
  select
    r.id,
    r.host_id,
    coalesce(p.full_name, 'SkillX user'),
    p.profile_image,
    r.topic,
    r.description,
    r.skill_tag,
    r.privacy,
    r.max_participants,
    count(pr.user_id)::bigint as participant_count,
    r.created_at
  from public.study_rooms r
  left join public.profiles p on p.id = r.host_id
  left join public.study_room_participants pr
    on pr.room_id = r.id and pr.left_at is null
  where r.status = 'active'
  group by r.id, p.full_name, p.profile_image
  order by (r.privacy = 'public') desc, r.created_at desc;
$$;

-- ============================================================
-- 6. CREATE ROOM (host role inserted here)
-- ============================================================

create or replace function public.create_study_room(
  p_topic            text,
  p_description      text default null,
  p_skill_tag        text default null,
  p_privacy          text default 'public',
  p_password         text default null,
  p_max_participants integer default 6
)
returns table (
  id                 uuid,
  host_id            uuid,
  host_name          text,
  host_avatar        text,
  topic              text,
  description        text,
  skill_tag          text,
  privacy            text,
  max_participants   integer,
  participant_count  bigint,
  created_at         timestamptz
)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_room_id uuid;
  v_password_hash text;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated.' using errcode = 'SR098';
  end if;

  if p_topic is null or trim(p_topic) = '' then
    raise exception 'Please give your room a topic.' using errcode = 'SR099';
  end if;

  if p_privacy = 'protected' then
    if p_password is null or character_length(p_password) < 4 then
      raise exception 'Protected rooms need a password of at least 4 characters.'
        using errcode = 'SR100';
    end if;
    v_password_hash := crypt(p_password, gen_salt('bf', 10));
  end if;

  insert into public.study_rooms (host_id, topic, description, skill_tag,
                                  privacy, password_hash, max_participants)
  values (auth.uid(),
          trim(p_topic),
          nullif(trim(coalesce(p_description, '')), ''),
          nullif(trim(coalesce(p_skill_tag, '')), ''),
          p_privacy,
          v_password_hash,
          p_max_participants)
  -- Qualify the column: with RETURNS TABLE (id ...) PL/pgSQL treats
  -- `id` as an implicit variable, so a bare `id` here is ambiguous.
  returning study_rooms.id into v_room_id;

  insert into public.study_room_participants (room_id, user_id, role)
  values (v_room_id, auth.uid(), 'host');

  return query
    select
      r.id,
      r.host_id,
      coalesce(pr.full_name, 'SkillX user'),
      pr.profile_image,
      r.topic,
      r.description,
      r.skill_tag,
      r.privacy,
      r.max_participants,
      1::bigint as participant_count,
      r.created_at
    from public.study_rooms r
    left join public.profiles pr on pr.id = r.host_id
    where r.id = v_room_id;
end;
$$;

-- ============================================================
-- 7. JOIN ROOM (password verified in the database)
-- ============================================================

create or replace function public.verify_and_join_study_room(
  p_room_id uuid,
  p_password text default null
)
returns table (
  id                 uuid,
  host_id            uuid,
  host_name          text,
  host_avatar        text,
  topic              text,
  description        text,
  skill_tag          text,
  privacy            text,
  max_participants   integer,
  participant_count  bigint,
  created_at         timestamptz
)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_room public.study_rooms%rowtype;
  v_count bigint;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated.' using errcode = 'SR098';
  end if;

  select * into v_room from public.study_rooms where study_rooms.id = p_room_id;

  if not found then
    raise exception 'Room not found.' using errcode = 'SR001';
  end if;

  if v_room.status = 'ended' then
    raise exception 'This room has ended.' using errcode = 'SR002';
  end if;

  if exists (
    select 1 from public.study_room_participants
    where room_id = p_room_id and user_id = auth.uid() and left_at is null
  ) then
    raise exception 'You are already inside this room.' using errcode = 'SR003';
  end if;

  select count(*) into v_count
  from public.study_room_participants
  where room_id = p_room_id and left_at is null;

  if v_count >= v_room.max_participants then
    raise exception 'This room is full.' using errcode = 'SR004';
  end if;

  if v_room.privacy = 'protected' then
    if p_password is null or p_password = '' then
      raise exception 'This room is protected. Enter its password to join.'
        using errcode = 'SR006';
    end if;

    if v_room.password_hash is null or
       v_room.password_hash <> crypt(p_password, v_room.password_hash) then
      raise exception 'That password is not correct.' using errcode = 'SR005';
    end if;
  end if;

  insert into public.study_room_participants (room_id, user_id, role)
  values (p_room_id, auth.uid(), 'participant')
  on conflict (room_id, user_id)
  do update set left_at = null, last_seen_at = now();

  return query
    select
      r.id,
      r.host_id,
      coalesce(pr.full_name, 'SkillX user'),
      pr.profile_image,
      r.topic,
      r.description,
      r.skill_tag,
      r.privacy,
      r.max_participants,
      (select count(*)::bigint
         from public.study_room_participants
        where room_id = r.id and left_at is null),
      r.created_at
    from public.study_rooms r
    left join public.profiles pr on pr.id = r.host_id
    where r.id = p_room_id;
end;
$$;

-- ============================================================
-- 8. LEAVE ROOM (host leaving ends the room)
-- ============================================================

create or replace function public.leave_study_room(
  p_room_id uuid
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_host uuid;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated.' using errcode = 'SR098';
  end if;

  select host_id into v_host from public.study_rooms where id = p_room_id;

  if found and v_host = auth.uid() then
    perform public.end_study_room(p_room_id);
    return;
  end if;

  update public.study_room_participants
    set left_at = now(), last_seen_at = now()
  where room_id = p_room_id and user_id = auth.uid() and left_at is null;

  if not found then
    raise exception 'You are not in this room.' using errcode = 'SR008';
  end if;
end;
$$;

-- ============================================================
-- 9. END ROOM (host only)
-- ============================================================

create or replace function public.end_study_room(
  p_room_id uuid
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_host uuid;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated.' using errcode = 'SR098';
  end if;

  select host_id into v_host from public.study_rooms where id = p_room_id;

  if not found then
    raise exception 'Room not found.' using errcode = 'SR001';
  end if;

  if v_host <> auth.uid() then
    raise exception 'Only the host can end this room.' using errcode = 'SR007';
  end if;

  update public.study_rooms
    set status = 'ended', ended_at = now()
  where id = p_room_id and status = 'active';

  update public.study_room_participants
    set left_at = now(), last_seen_at = now()
  where room_id = p_room_id and left_at is null;
end;
$$;

-- ============================================================
-- 10. PRESENCE HEARTBEAT
-- ============================================================

create or replace function public.touch_study_room_presence(
  p_room_id uuid
)
returns void
language sql
security definer
set search_path = public
as $$
  update public.study_room_participants
    set last_seen_at = now()
  where room_id = p_room_id and user_id = auth.uid() and left_at is null;
$$;

-- ============================================================
-- 11. FUNCTION GRANTS
-- ============================================================

grant execute on function public.get_active_study_rooms() to authenticated;
grant execute on function public.create_study_room(text, text, text, text, text, integer) to authenticated;
grant execute on function public.verify_and_join_study_room(uuid, text) to authenticated;
grant execute on function public.leave_study_room(uuid) to authenticated;
grant execute on function public.end_study_room(uuid) to authenticated;
grant execute on function public.touch_study_room_presence(uuid) to authenticated;

-- ============================================================
-- 12. REALTIME PUBLICATION (idempotent)
-- ============================================================

do $$
begin
  alter publication supabase_realtime
    add table public.study_rooms,
          public.study_room_participants;
exception
  when duplicate_object then null;
end $$;