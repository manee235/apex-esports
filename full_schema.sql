-- =====================================================================
-- APEX ESPORTS CLUB MANAGEMENT APP — FULL DATABASE SCHEMA
-- Supabase / PostgreSQL
-- Roles: player, manager
-- Includes: profiles, teams, players, matches, attendance,
--           announcements, notifications, private chat, online status
-- =====================================================================

-- ---------------------------------------------------------------------
-- 0. EXTENSIONS
-- ---------------------------------------------------------------------
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- ---------------------------------------------------------------------
-- 1. ENUM TYPES
-- ---------------------------------------------------------------------
CREATE TYPE user_role          AS ENUM ('player', 'manager');
CREATE TYPE match_status       AS ENUM ('scheduled', 'ongoing', 'completed', 'cancelled');
CREATE TYPE match_result       AS ENUM ('win', 'loss', 'draw', 'pending');
CREATE TYPE attendance_status  AS ENUM ('present', 'absent', 'late', 'excused');
CREATE TYPE notification_type  AS ENUM ('sms', 'in_app', 'both');
CREATE TYPE notification_status AS ENUM ('pending', 'sent', 'failed');

-- ---------------------------------------------------------------------
-- 2. PROFILES  (extends Supabase auth.users)
-- ---------------------------------------------------------------------
CREATE TABLE public.profiles (
  id                 UUID        PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name          TEXT        NOT NULL,
  email              TEXT        NOT NULL,
  phone              TEXT        NOT NULL DEFAULT '',
  role               user_role   NOT NULL DEFAULT 'player',
  avatar_url         TEXT,
  profile_completed  BOOLEAN     NOT NULL DEFAULT FALSE,
  is_online          BOOLEAN     NOT NULL DEFAULT FALSE,
  last_seen_at       TIMESTAMPTZ          DEFAULT NOW(),
  created_at         TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at         TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE public.profiles IS
  'One row per auth user. Role decides player vs manager permissions. '
  'Only players self-sign-up; manager rows are promoted manually.';

-- ---------------------------------------------------------------------
-- 3. TEAMS
-- ---------------------------------------------------------------------
CREATE TABLE public.teams (
  id          UUID        PRIMARY KEY DEFAULT uuid_generate_v4(),
  name        TEXT        NOT NULL UNIQUE,
  game_title  TEXT        NOT NULL,
  manager_id  UUID        NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  description TEXT,
  logo_url    TEXT,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ---------------------------------------------------------------------
-- 4. PLAYERS  (team roster membership)
-- ---------------------------------------------------------------------
CREATE TABLE public.players (
  id            UUID        PRIMARY KEY DEFAULT uuid_generate_v4(),
  profile_id    UUID        NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  team_id       UUID        NOT NULL REFERENCES public.teams(id)    ON DELETE CASCADE,
  in_game_name  TEXT        NOT NULL,
  game_role     TEXT,
  jersey_number INT,
  status        TEXT        NOT NULL DEFAULT 'pending'
                CHECK (status IN ('pending','active','benched','removed')),
  joined_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (profile_id, team_id)
);

-- ---------------------------------------------------------------------
-- 5. MATCHES
-- ---------------------------------------------------------------------
CREATE TABLE public.matches (
  id             UUID         PRIMARY KEY DEFAULT uuid_generate_v4(),
  team_id        UUID         NOT NULL REFERENCES public.teams(id)    ON DELETE CASCADE,
  opponent_name  TEXT         NOT NULL,
  match_date     TIMESTAMPTZ  NOT NULL,
  venue          TEXT,
  status         match_status NOT NULL DEFAULT 'scheduled',
  result         match_result NOT NULL DEFAULT 'pending',
  score_summary  TEXT,
  created_by     UUID         NOT NULL REFERENCES public.profiles(id),
  created_at     TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  updated_at     TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  CHECK (match_date > created_at - INTERVAL '1 day')
);

-- ---------------------------------------------------------------------
-- 6. ATTENDANCE  (per match, per player)
-- ---------------------------------------------------------------------
CREATE TABLE public.attendance (
  id          UUID              PRIMARY KEY DEFAULT uuid_generate_v4(),
  match_id    UUID              NOT NULL REFERENCES public.matches(id)  ON DELETE CASCADE,
  player_id   UUID              NOT NULL REFERENCES public.players(id)  ON DELETE CASCADE,
  status      attendance_status NOT NULL DEFAULT 'present',
  notes       TEXT,
  marked_by   UUID              REFERENCES public.profiles(id),
  created_at  TIMESTAMPTZ       NOT NULL DEFAULT NOW(),
  UNIQUE (match_id, player_id)
);

-- ---------------------------------------------------------------------
-- 7. ANNOUNCEMENTS  (team-wide broadcast messages)
-- ---------------------------------------------------------------------
CREATE TABLE public.announcements (
  id          UUID        PRIMARY KEY DEFAULT uuid_generate_v4(),
  team_id     UUID        NOT NULL REFERENCES public.teams(id)    ON DELETE CASCADE,
  title       TEXT        NOT NULL,
  content     TEXT        NOT NULL,
  created_by  UUID        NOT NULL REFERENCES public.profiles(id),
  created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ---------------------------------------------------------------------
-- 8. NOTIFICATIONS LOG
-- ---------------------------------------------------------------------
CREATE TABLE public.notifications (
  id              UUID                PRIMARY KEY DEFAULT uuid_generate_v4(),
  sender_id       UUID                NOT NULL REFERENCES public.profiles(id),
  recipient_id    UUID                REFERENCES public.profiles(id),
  team_id         UUID                REFERENCES public.teams(id),
  announcement_id UUID                REFERENCES public.announcements(id),
  match_id        UUID                REFERENCES public.matches(id),
  message         TEXT                NOT NULL,
  phone_number    TEXT,
  type            notification_type   NOT NULL DEFAULT 'sms',
  status          notification_status NOT NULL DEFAULT 'pending',
  provider_ref    TEXT,
  sent_at         TIMESTAMPTZ,
  created_at      TIMESTAMPTZ         NOT NULL DEFAULT NOW()
);

-- ---------------------------------------------------------------------
-- 9. CONVERSATIONS  (private / group chat threads)
-- ---------------------------------------------------------------------
CREATE TABLE public.conversations (
  id          UUID        PRIMARY KEY DEFAULT uuid_generate_v4(),
  type        TEXT        NOT NULL DEFAULT 'direct',   -- 'direct' | 'group'
  name        TEXT,                                    -- group name only
  avatar_url  TEXT,
  created_by  UUID        REFERENCES public.profiles(id) ON DELETE SET NULL,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ---------------------------------------------------------------------
-- 10. CONVERSATION PARTICIPANTS
-- ---------------------------------------------------------------------
CREATE TABLE public.conversation_participants (
  id                UUID        PRIMARY KEY DEFAULT uuid_generate_v4(),
  conversation_id   UUID        NOT NULL REFERENCES public.conversations(id) ON DELETE CASCADE,
  profile_id        UUID        NOT NULL REFERENCES public.profiles(id)      ON DELETE CASCADE,
  joined_at         TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  last_read_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (conversation_id, profile_id)
);

-- ---------------------------------------------------------------------
-- 11. MESSAGES
-- ---------------------------------------------------------------------
CREATE TABLE public.messages (
  id                UUID        PRIMARY KEY DEFAULT uuid_generate_v4(),
  conversation_id   UUID        NOT NULL REFERENCES public.conversations(id) ON DELETE CASCADE,
  sender_id         UUID        NOT NULL REFERENCES public.profiles(id)      ON DELETE CASCADE,
  content           TEXT        NOT NULL,
  type              TEXT        NOT NULL DEFAULT 'text',   -- 'text' | 'image'
  image_url         TEXT,
  is_deleted        BOOLEAN     NOT NULL DEFAULT FALSE,
  created_at        TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at        TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- =====================================================================
-- 12. INDEXES
-- =====================================================================
CREATE INDEX idx_players_team_id             ON public.players(team_id);
CREATE INDEX idx_players_profile_id          ON public.players(profile_id);
CREATE INDEX idx_matches_team_id             ON public.matches(team_id);
CREATE INDEX idx_attendance_match_id         ON public.attendance(match_id);
CREATE INDEX idx_notifications_team_id       ON public.notifications(team_id);
CREATE INDEX idx_announcements_team_id       ON public.announcements(team_id);
CREATE INDEX idx_cp_profile_id               ON public.conversation_participants(profile_id);
CREATE INDEX idx_cp_conversation_id          ON public.conversation_participants(conversation_id);
CREATE INDEX idx_messages_conversation_created ON public.messages(conversation_id, created_at DESC);
CREATE INDEX idx_messages_sender             ON public.messages(sender_id);
CREATE INDEX idx_profiles_is_online          ON public.profiles(is_online);

-- =====================================================================
-- 13. updated_at TRIGGER FUNCTION
-- =====================================================================
CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_profiles_updated_at      BEFORE UPDATE ON public.profiles      FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER trg_teams_updated_at         BEFORE UPDATE ON public.teams         FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER trg_matches_updated_at       BEFORE UPDATE ON public.matches        FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER trg_conversations_updated_at BEFORE UPDATE ON public.conversations  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();
CREATE TRIGGER trg_messages_updated_at      BEFORE UPDATE ON public.messages       FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

-- =====================================================================
-- 14. AUTO-CREATE PROFILE ON SIGN UP (player-only; managers promoted manually)
-- =====================================================================
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (id, full_name, email, phone, role)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'full_name', 'Unnamed'),
    NEW.email,
    COALESCE(NEW.raw_user_meta_data->>'phone', ''),
    'player'
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER trg_on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- =====================================================================
-- 15. ROW LEVEL SECURITY
-- =====================================================================
ALTER TABLE public.profiles              ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.teams                 ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.players               ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.matches               ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.attendance            ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.announcements         ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications         ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.conversations         ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.conversation_participants ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.messages              ENABLE ROW LEVEL SECURITY;

-- ── Helper functions ─────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.is_team_manager(p_team_id UUID)
RETURNS BOOLEAN AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.teams t
    WHERE t.id = p_team_id AND t.manager_id = auth.uid()
  );
$$ LANGUAGE sql SECURITY DEFINER STABLE;

CREATE OR REPLACE FUNCTION public.is_team_member(p_team_id UUID)
RETURNS BOOLEAN AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.players p
    WHERE p.team_id = p_team_id
      AND p.profile_id = auth.uid()
      AND p.status IN ('active', 'benched')
  );
$$ LANGUAGE sql SECURITY DEFINER STABLE;

-- ── PROFILES ─────────────────────────────────────────────────────────
CREATE POLICY "profiles_select_self"
  ON public.profiles FOR SELECT USING (id = auth.uid());

CREATE POLICY "profiles_select_teammates"
  ON public.profiles FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM public.players me
      JOIN public.players them ON me.team_id = them.team_id
      WHERE me.profile_id = auth.uid() AND them.profile_id = public.profiles.id
    )
  );

CREATE POLICY "profiles_update_self"
  ON public.profiles FOR UPDATE USING (id = auth.uid());

-- ── TEAMS ─────────────────────────────────────────────────────────────
CREATE POLICY "teams_select_member_or_manager"
  ON public.teams FOR SELECT
  USING (manager_id = auth.uid() OR public.is_team_member(id));

CREATE POLICY "teams_insert_manager"
  ON public.teams FOR INSERT WITH CHECK (manager_id = auth.uid());

CREATE POLICY "teams_update_manager"
  ON public.teams FOR UPDATE USING (manager_id = auth.uid());

CREATE POLICY "teams_delete_manager"
  ON public.teams FOR DELETE USING (manager_id = auth.uid());

-- ── PLAYERS ───────────────────────────────────────────────────────────
CREATE POLICY "players_select_team"
  ON public.players FOR SELECT
  USING (public.is_team_manager(team_id) OR public.is_team_member(team_id));

CREATE POLICY "players_select_self"
  ON public.players FOR SELECT USING (profile_id = auth.uid());

CREATE POLICY "players_insert_self"
  ON public.players FOR INSERT WITH CHECK (profile_id = auth.uid() AND status = 'pending');

CREATE POLICY "players_delete_self"
  ON public.players FOR DELETE USING (profile_id = auth.uid() AND status = 'pending');

CREATE POLICY "players_insert_manager"
  ON public.players FOR INSERT WITH CHECK (public.is_team_manager(team_id));

CREATE POLICY "players_update_manager"
  ON public.players FOR UPDATE USING (public.is_team_manager(team_id));

CREATE POLICY "players_delete_manager"
  ON public.players FOR DELETE USING (public.is_team_manager(team_id));

-- ── MATCHES ───────────────────────────────────────────────────────────
CREATE POLICY "matches_select_team"
  ON public.matches FOR SELECT
  USING (public.is_team_manager(team_id) OR public.is_team_member(team_id));

CREATE POLICY "matches_insert_manager"
  ON public.matches FOR INSERT WITH CHECK (public.is_team_manager(team_id));

CREATE POLICY "matches_update_manager"
  ON public.matches FOR UPDATE USING (public.is_team_manager(team_id));

CREATE POLICY "matches_delete_manager"
  ON public.matches FOR DELETE USING (public.is_team_manager(team_id));

-- ── ATTENDANCE ────────────────────────────────────────────────────────
CREATE POLICY "attendance_select_team"
  ON public.attendance FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM public.matches m WHERE m.id = match_id
        AND (public.is_team_manager(m.team_id) OR public.is_team_member(m.team_id))
    )
  );

CREATE POLICY "attendance_insert_manager"
  ON public.attendance FOR INSERT WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.matches m WHERE m.id = match_id
        AND public.is_team_manager(m.team_id)
    )
  );

CREATE POLICY "attendance_update_manager"
  ON public.attendance FOR UPDATE USING (
    EXISTS (
      SELECT 1 FROM public.matches m WHERE m.id = match_id
        AND public.is_team_manager(m.team_id)
    )
  );

-- ── ANNOUNCEMENTS ────────────────────────────────────────────────────
CREATE POLICY "announcements_select_team"
  ON public.announcements FOR SELECT
  USING (public.is_team_manager(team_id) OR public.is_team_member(team_id));

CREATE POLICY "announcements_insert_manager"
  ON public.announcements FOR INSERT WITH CHECK (public.is_team_manager(team_id));

CREATE POLICY "announcements_delete_manager"
  ON public.announcements FOR DELETE USING (public.is_team_manager(team_id));

-- ── NOTIFICATIONS ────────────────────────────────────────────────────
CREATE POLICY "notifications_select_own"
  ON public.notifications FOR SELECT
  USING (sender_id = auth.uid() OR recipient_id = auth.uid());

CREATE POLICY "notifications_insert_manager"
  ON public.notifications FOR INSERT WITH CHECK (sender_id = auth.uid());

-- ── CONVERSATIONS (private chat) ──────────────────────────────────────
CREATE POLICY "conversations_select_participant"
  ON public.conversations FOR SELECT
  USING (id IN (
    SELECT conversation_id FROM public.conversation_participants
    WHERE profile_id = auth.uid()
  ));

CREATE POLICY "conversations_insert_auth"
  ON public.conversations FOR INSERT WITH CHECK (created_by = auth.uid());

CREATE POLICY "conversations_update_creator"
  ON public.conversations FOR UPDATE USING (created_by = auth.uid());

-- ── CONVERSATION PARTICIPANTS ─────────────────────────────────────────
CREATE POLICY "cp_select_member"
  ON public.conversation_participants FOR SELECT
  USING (conversation_id IN (
    SELECT conversation_id FROM public.conversation_participants
    WHERE profile_id = auth.uid()
  ));

CREATE POLICY "cp_insert_creator_or_self"
  ON public.conversation_participants FOR INSERT WITH CHECK (
    profile_id = auth.uid()
    OR conversation_id IN (
      SELECT id FROM public.conversations WHERE created_by = auth.uid()
    )
  );

CREATE POLICY "cp_update_self"
  ON public.conversation_participants FOR UPDATE USING (profile_id = auth.uid());

-- ── MESSAGES (100% private — only sender+receiver can read) ───────────
CREATE POLICY "messages_select_participant"
  ON public.messages FOR SELECT
  USING (conversation_id IN (
    SELECT conversation_id FROM public.conversation_participants
    WHERE profile_id = auth.uid()
  ));

CREATE POLICY "messages_insert_participant"
  ON public.messages FOR INSERT WITH CHECK (
    sender_id = auth.uid()
    AND conversation_id IN (
      SELECT conversation_id FROM public.conversation_participants
      WHERE profile_id = auth.uid()
    )
  );

CREATE POLICY "messages_update_sender"
  ON public.messages FOR UPDATE USING (sender_id = auth.uid());

-- =====================================================================
-- 16. REALTIME PUBLICATION
-- =====================================================================
ALTER PUBLICATION supabase_realtime ADD TABLE public.messages;
ALTER PUBLICATION supabase_realtime ADD TABLE public.conversations;

-- =====================================================================
-- 17. RPCs
-- =====================================================================

-- get_or_create_direct_conversation
-- Flutter: supabase.rpc('get_or_create_direct_conversation', params: {'user_a': id1, 'user_b': id2})
CREATE OR REPLACE FUNCTION public.get_or_create_direct_conversation(
  user_a UUID, user_b UUID
) RETURNS UUID LANGUAGE plpgsql SECURITY DEFINER AS $$
DECLARE conv_id UUID;
BEGIN
  SELECT cp1.conversation_id INTO conv_id
  FROM   public.conversation_participants cp1
  JOIN   public.conversation_participants cp2 ON cp1.conversation_id = cp2.conversation_id
  JOIN   public.conversations c ON c.id = cp1.conversation_id
  WHERE  cp1.profile_id = user_a AND cp2.profile_id = user_b AND c.type = 'direct'
  LIMIT  1;

  IF conv_id IS NULL THEN
    INSERT INTO public.conversations (type, created_by) VALUES ('direct', user_a)
    RETURNING id INTO conv_id;
    INSERT INTO public.conversation_participants (conversation_id, profile_id)
    VALUES (conv_id, user_a), (conv_id, user_b);
  END IF;
  RETURN conv_id;
END;
$$;

-- set_online_status
-- Flutter: supabase.rpc('set_online_status', params: {'online': true})
CREATE OR REPLACE FUNCTION public.set_online_status(online BOOLEAN)
RETURNS VOID LANGUAGE plpgsql SECURITY DEFINER AS $$
BEGIN
  UPDATE public.profiles
  SET    is_online    = online,
         last_seen_at = CASE WHEN online THEN NOW() ELSE last_seen_at END,
         updated_at   = NOW()
  WHERE  id = auth.uid();
END;
$$;

-- =====================================================================
-- 18. VIEWS
-- =====================================================================

-- Upcoming matches with team info
CREATE OR REPLACE VIEW public.upcoming_matches AS
SELECT m.*, t.name AS team_name, t.game_title
FROM public.matches m
JOIN public.teams t ON t.id = m.team_id
WHERE m.match_date >= NOW()
ORDER BY m.match_date ASC;

-- Chat list: last message preview per conversation
CREATE OR REPLACE VIEW public.conversation_with_last_message AS
SELECT
  c.id          AS conversation_id,
  c.type, c.name, c.avatar_url, c.updated_at,
  m.id          AS last_message_id,
  m.content     AS last_message,
  m.sender_id   AS last_sender_id,
  m.created_at  AS last_message_at,
  p.full_name   AS last_sender_name
FROM public.conversations c
LEFT JOIN LATERAL (
  SELECT * FROM public.messages
  WHERE  conversation_id = c.id AND is_deleted = FALSE
  ORDER  BY created_at DESC LIMIT 1
) m ON TRUE
LEFT JOIN public.profiles p ON p.id = m.sender_id;

-- =====================================================================
-- 19. STORAGE BUCKET FOR AVATARS
-- =====================================================================
INSERT INTO storage.buckets (id, name, public)
VALUES ('avatars', 'avatars', TRUE)
ON CONFLICT (id) DO NOTHING;

CREATE POLICY "avatar_upload_own" ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'avatars'
    AND (storage.foldername(name))[1] = auth.uid()::TEXT
  );

CREATE POLICY "avatar_update_own" ON storage.objects
  FOR UPDATE TO authenticated
  USING (
    bucket_id = 'avatars'
    AND (storage.foldername(name))[1] = auth.uid()::TEXT
  );

CREATE POLICY "avatar_read_public" ON storage.objects
  FOR SELECT USING (bucket_id = 'avatars');

-- =====================================================================
-- 20. SEED MANAGER ACCOUNT (do this once after running the schema)
-- =====================================================================
-- Step 1: Create user via Supabase Dashboard → Authentication → Add User
--         (enter email + password, tick "Auto Confirm")
-- Step 2: Promote to manager:
--
--   UPDATE public.profiles
--   SET role = 'manager'
--   WHERE email = 'YOUR_MANAGER_EMAIL@example.com';
--
-- All other sign-ups via the app become 'player' automatically.

-- =====================================================================
-- END OF FULL SCHEMA
-- =====================================================================
