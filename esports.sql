-- =====================================================================
-- ESPORTS CLUB MANAGEMENT APP — SUPABASE / POSTGRESQL SCHEMA
-- Roles: player, manager
-- =====================================================================

-- ---------------------------------------------------------------------
-- 0. EXTENSIONS
-- ---------------------------------------------------------------------
create extension if not exists "uuid-ossp";
create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------
-- 1. ENUM TYPES
-- ---------------------------------------------------------------------
create type user_role as enum ('player', 'manager');
create type match_status as enum ('scheduled', 'ongoing', 'completed', 'cancelled');
create type match_result as enum ('win', 'loss', 'draw', 'pending');
create type attendance_status as enum ('present', 'absent', 'late', 'excused');
create type notification_type as enum ('sms', 'in_app', 'both');
create type notification_status as enum ('pending', 'sent', 'failed');

-- ---------------------------------------------------------------------
-- 2. PROFILES  (extends Supabase auth.users)
-- ---------------------------------------------------------------------
create table public.profiles (
  id          uuid primary key references auth.users(id) on delete cascade,
  full_name   text not null,
  email       text not null,
  phone       text not null,            -- needed for SMS, E.164 format e.g. +9477xxxxxxx
  role        user_role not null default 'player',
  avatar_url  text,                     -- public URL from the 'avatars' storage bucket
  profile_completed boolean not null default false,  -- false until photo/profile setup step is done
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

comment on table public.profiles is
  'One row per auth user. Role decides player vs manager permissions. '
  'Only players self-sign-up; manager rows are seeded manually by an admin (see section 14).';

-- ---------------------------------------------------------------------
-- 3. TEAMS
-- ---------------------------------------------------------------------
create table public.teams (
  id          uuid primary key default uuid_generate_v4(),
  name        text not null unique,
  game_title  text not null,            -- e.g. Valorant, Mobile Legends
  manager_id  uuid not null references public.profiles(id) on delete cascade,
  description text,
  logo_url    text,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

-- ---------------------------------------------------------------------
-- 4. PLAYERS  (membership of a profile inside a team)
-- ---------------------------------------------------------------------
create table public.players (
  id            uuid primary key default uuid_generate_v4(),
  profile_id    uuid not null references public.profiles(id) on delete cascade,
  team_id       uuid not null references public.teams(id) on delete cascade,
  in_game_name  text not null,
  game_role     text,                   -- e.g. Duelist, Jungler, Support
  jersey_number int,
  status        text not null default 'pending' check (status in ('pending','active','benched','removed')),
  joined_at     timestamptz not null default now(),
  unique (profile_id, team_id)
);

-- ---------------------------------------------------------------------
-- 5. MATCHES
-- ---------------------------------------------------------------------
create table public.matches (
  id             uuid primary key default uuid_generate_v4(),
  team_id        uuid not null references public.teams(id) on delete cascade,
  opponent_name  text not null,
  match_date     timestamptz not null,
  venue          text,
  status         match_status not null default 'scheduled',
  result         match_result not null default 'pending',
  score_summary  text,
  created_by     uuid not null references public.profiles(id),
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now(),
  check (match_date > created_at - interval '1 day')
);

-- ---------------------------------------------------------------------
-- 6. ATTENDANCE  (per match, per player)
-- ---------------------------------------------------------------------
create table public.attendance (
  id          uuid primary key default uuid_generate_v4(),
  match_id    uuid not null references public.matches(id) on delete cascade,
  player_id   uuid not null references public.players(id) on delete cascade,
  status      attendance_status not null default 'present',
  notes       text,
  marked_by   uuid references public.profiles(id),
  created_at  timestamptz not null default now(),
  unique (match_id, player_id)
);

-- ---------------------------------------------------------------------
-- 7. ANNOUNCEMENTS  (team-wide messages, source for SMS broadcast)
-- ---------------------------------------------------------------------
create table public.announcements (
  id          uuid primary key default uuid_generate_v4(),
  team_id     uuid not null references public.teams(id) on delete cascade,
  title       text not null,
  content     text not null,
  created_by  uuid not null references public.profiles(id),
  created_at  timestamptz not null default now()
);

-- ---------------------------------------------------------------------
-- 8. NOTIFICATIONS LOG  (records every SMS / in-app notification sent)
-- ---------------------------------------------------------------------
create table public.notifications (
  id              uuid primary key default uuid_generate_v4(),
  sender_id       uuid not null references public.profiles(id),
  recipient_id    uuid references public.profiles(id),     -- null when it's a team broadcast
  team_id         uuid references public.teams(id),
  announcement_id uuid references public.announcements(id),
  match_id        uuid references public.matches(id),
  message         text not null,
  phone_number    text,                 -- snapshot of recipient's phone at send time
  type            notification_type not null default 'sms',
  status          notification_status not null default 'pending',
  provider_ref    text,                 -- e.g. Twilio message SID, for tracking/debugging
  sent_at         timestamptz,
  created_at      timestamptz not null default now()
);

-- =====================================================================
-- 9. INDEXES
-- =====================================================================
create index idx_players_team_id        on public.players(team_id);
create index idx_players_profile_id     on public.players(profile_id);
create index idx_matches_team_id        on public.matches(team_id);
create index idx_attendance_match_id    on public.attendance(match_id);
create index idx_notifications_team_id  on public.notifications(team_id);
create index idx_announcements_team_id  on public.announcements(team_id);

-- =====================================================================
-- 10. updated_at TRIGGER FUNCTION
-- =====================================================================
create or replace function public.set_updated_at()
returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

create trigger trg_profiles_updated_at before update on public.profiles
  for each row execute function public.set_updated_at();
create trigger trg_teams_updated_at before update on public.teams
  for each row execute function public.set_updated_at();
create trigger trg_matches_updated_at before update on public.matches
  for each row execute function public.set_updated_at();

-- =====================================================================
-- 11. AUTO-CREATE PROFILE ON SIGN UP
--     Public sign-up is PLAYER-ONLY -- role is hard-coded to 'player' here
--     regardless of any metadata sent from the client, so nobody can sign
--     themselves up as a manager. Managers are seeded manually (section 14).
-- =====================================================================
create or replace function public.handle_new_user()
returns trigger as $$
begin
  insert into public.profiles (id, full_name, email, phone, role)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'full_name', 'Unnamed'),
    new.email,
    coalesce(new.raw_user_meta_data->>'phone', ''),
    'player'
  );
  return new;
end;
$$ language plpgsql security definer;

create trigger trg_on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- =====================================================================
-- 12. ROW LEVEL SECURITY
-- =====================================================================
alter table public.profiles      enable row level security;
alter table public.teams         enable row level security;
alter table public.players       enable row level security;
alter table public.matches       enable row level security;
alter table public.attendance    enable row level security;
alter table public.announcements enable row level security;
alter table public.notifications enable row level security;

-- Helper: is the current user a manager of this team?
create or replace function public.is_team_manager(p_team_id uuid)
returns boolean as $$
  select exists (
    select 1 from public.teams t
    where t.id = p_team_id and t.manager_id = auth.uid()
  );
$$ language sql security definer stable;

-- Helper: is the current user a member (player) of this team?
create or replace function public.is_team_member(p_team_id uuid)
returns boolean as $$
  select exists (
    select 1 from public.players p
    where p.team_id = p_team_id and p.profile_id = auth.uid() and p.status in ('active', 'benched')
  );
$$ language sql security definer stable;

-- PROFILES: everyone can read their own; managers can read their players' profiles
create policy "profiles_select_self" on public.profiles
  for select using (id = auth.uid());
create policy "profiles_select_teammates" on public.profiles
  for select using (
    exists (
      select 1 from public.players me
      join public.players them on me.team_id = them.team_id
      where me.profile_id = auth.uid() and them.profile_id = public.profiles.id
    )
  );
create policy "profiles_update_self" on public.profiles
  for update using (id = auth.uid());

-- TEAMS: managers manage their own team; players can read their team
create policy "teams_select_member_or_manager" on public.teams
  for select using (manager_id = auth.uid() or public.is_team_member(id));
create policy "teams_insert_manager" on public.teams
  for insert with check (manager_id = auth.uid());
create policy "teams_update_manager" on public.teams
  for update using (manager_id = auth.uid());
create policy "teams_delete_manager" on public.teams
  for delete using (manager_id = auth.uid());

-- PLAYERS: manager full CRUD on their team's roster; players can read their own team's roster
create policy "players_select_team" on public.players
  for select using (public.is_team_manager(team_id) or public.is_team_member(team_id));
create policy "players_select_self" on public.players
  for select using (profile_id = auth.uid());
create policy "players_insert_self" on public.players
  for insert with check (profile_id = auth.uid() and status = 'pending');
create policy "players_delete_self" on public.players
  for delete using (profile_id = auth.uid() and status = 'pending');
create policy "players_insert_manager" on public.players
  for insert with check (public.is_team_manager(team_id));
create policy "players_update_manager" on public.players
  for update using (public.is_team_manager(team_id));
create policy "players_delete_manager" on public.players
  for delete using (public.is_team_manager(team_id));

-- MATCHES: manager full CRUD; players read-only for their team
create policy "matches_select_team" on public.matches
  for select using (public.is_team_manager(team_id) or public.is_team_member(team_id));
create policy "matches_insert_manager" on public.matches
  for insert with check (public.is_team_manager(team_id));
create policy "matches_update_manager" on public.matches
  for update using (public.is_team_manager(team_id));
create policy "matches_delete_manager" on public.matches
  for delete using (public.is_team_manager(team_id));

-- ATTENDANCE: manager full CRUD; player can read + update own attendance row
create policy "attendance_select_team" on public.attendance
  for select using (
    exists (select 1 from public.matches m where m.id = match_id and
      (public.is_team_manager(m.team_id) or public.is_team_member(m.team_id)))
  );
create policy "attendance_insert_manager" on public.attendance
  for insert with check (
    exists (select 1 from public.matches m where m.id = match_id and public.is_team_manager(m.team_id))
  );
create policy "attendance_update_manager" on public.attendance
  for update using (
    exists (select 1 from public.matches m where m.id = match_id and public.is_team_manager(m.team_id))
  );

-- ANNOUNCEMENTS: manager creates; team reads
create policy "announcements_select_team" on public.announcements
  for select using (public.is_team_manager(team_id) or public.is_team_member(team_id));
create policy "announcements_insert_manager" on public.announcements
  for insert with check (public.is_team_manager(team_id));
create policy "announcements_delete_manager" on public.announcements
  for delete using (public.is_team_manager(team_id));

-- NOTIFICATIONS: sender (manager) can read/insert; recipient can read their own
create policy "notifications_select_own" on public.notifications
  for select using (sender_id = auth.uid() or recipient_id = auth.uid());
create policy "notifications_insert_manager" on public.notifications
  for insert with check (sender_id = auth.uid());

-- =====================================================================
-- 13. SEED HELPER VIEW (optional) — upcoming matches with team name
-- =====================================================================
create or replace view public.upcoming_matches as
select m.*, t.name as team_name, t.game_title
from public.matches m
join public.teams t on t.id = m.team_id
where m.match_date >= now()
order by m.match_date asc;

-- =====================================================================
-- 14. SEEDING A MANAGER ACCOUNT (predefined login, no public sign-up)
-- =====================================================================
-- Public sign-up (app's "Sign Up" screen) only ever creates 'player' rows
-- (enforced by handle_new_user above). Manager credentials are created
-- once, manually, by whoever administers the project -- typically you,
-- before handing the app to your club's manager. Two ways to do this:
--
-- OPTION A -- Supabase Dashboard (recommended, no SQL needed):
--   1. Authentication -> Users -> Add user -> enter manager's email +
--      a temporary password -> tick "Auto Confirm User".
--   2. Run the SQL below, replacing the email, to flip that profile's
--      role to 'manager' (the trigger will have already created the row
--      as 'player' -- this just promotes it):
--
--      update public.profiles
--      set role = 'manager'
--      where email = 'manager@apexesports.com';
--
-- OPTION B -- SQL only, using Supabase's auth admin function from the
-- SQL editor (service role required) -- or simply use Option A, it's
-- simpler and works the same.
--
-- The Flutter app's LOGIN screen does NOT need to know which path was
-- used: after a successful supabase.auth.signInWithPassword(...), the
-- app reads profiles.role for that user's id and routes to the Manager
-- dashboard or Player dashboard accordingly. There is no separate
-- "manager login" form -- one login screen, role decides the destination.

-- =====================================================================
-- 15. STORAGE BUCKET FOR PROFILE PHOTOS
-- =====================================================================
-- Run this once (Storage tab can also create the bucket via UI instead).
insert into storage.buckets (id, name, public)
values ('avatars', 'avatars', true)
on conflict (id) do nothing;

-- Anyone signed in can upload/replace ONLY their own avatar file.
-- Convention: store each file as  avatars/{auth.uid()}.jpg
create policy "avatar_upload_own" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "avatar_update_own" on storage.objects
  for update to authenticated
  using (
    bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "avatar_read_public" on storage.objects
  for select using (bucket_id = 'avatars');

-- =====================================================================
-- END OF SCHEMA
-- =====================================================================
