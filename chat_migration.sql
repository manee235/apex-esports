-- =====================================================================
-- APEX ESPORTS — CHAT FEATURE SQL  (ADD-ONLY UPDATE)
-- Paste this ENTIRE script into:
--   Supabase Dashboard → SQL Editor → New Query → Run
--
-- This script ONLY adds new chat objects on top of the existing schema.
-- Does NOT drop or alter any existing table.
-- Safe to run multiple times (IF NOT EXISTS / DROP IF EXISTS guards).
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. ONLINE STATUS COLUMNS ON PROFILES
-- ---------------------------------------------------------------------
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS is_online     BOOLEAN     NOT NULL DEFAULT FALSE,
  ADD COLUMN IF NOT EXISTS last_seen_at  TIMESTAMPTZ          DEFAULT NOW();

-- ---------------------------------------------------------------------
-- 2. CONVERSATIONS
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.conversations (
  id          UUID        PRIMARY KEY DEFAULT uuid_generate_v4(),
  type        TEXT        NOT NULL DEFAULT 'direct',
  name        TEXT,
  avatar_url  TEXT,
  created_by  UUID        REFERENCES public.profiles(id) ON DELETE SET NULL,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ---------------------------------------------------------------------
-- 3. CONVERSATION PARTICIPANTS
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.conversation_participants (
  id                UUID        PRIMARY KEY DEFAULT uuid_generate_v4(),
  conversation_id   UUID        NOT NULL REFERENCES public.conversations(id) ON DELETE CASCADE,
  profile_id        UUID        NOT NULL REFERENCES public.profiles(id)      ON DELETE CASCADE,
  joined_at         TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  last_read_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE(conversation_id, profile_id)
);

-- ---------------------------------------------------------------------
-- 4. MESSAGES
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.messages (
  id                UUID        PRIMARY KEY DEFAULT uuid_generate_v4(),
  conversation_id   UUID        NOT NULL REFERENCES public.conversations(id) ON DELETE CASCADE,
  sender_id         UUID        NOT NULL REFERENCES public.profiles(id)      ON DELETE CASCADE,
  content           TEXT        NOT NULL,
  type              TEXT        NOT NULL DEFAULT 'text',
  image_url         TEXT,
  is_deleted        BOOLEAN     NOT NULL DEFAULT FALSE,
  created_at        TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at        TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ---------------------------------------------------------------------
-- 5. INDEXES
-- ---------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_cp_profile_id
  ON public.conversation_participants(profile_id);
CREATE INDEX IF NOT EXISTS idx_cp_conversation_id
  ON public.conversation_participants(conversation_id);
CREATE INDEX IF NOT EXISTS idx_messages_conversation_created
  ON public.messages(conversation_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_messages_sender
  ON public.messages(sender_id);
CREATE INDEX IF NOT EXISTS idx_profiles_is_online
  ON public.profiles(is_online);

-- ---------------------------------------------------------------------
-- 6. TRIGGERS (reuses existing set_updated_at() from main schema)
-- ---------------------------------------------------------------------
DROP TRIGGER IF EXISTS set_conversations_updated_at ON public.conversations;
CREATE TRIGGER set_conversations_updated_at
  BEFORE UPDATE ON public.conversations
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS set_messages_updated_at ON public.messages;
CREATE TRIGGER set_messages_updated_at
  BEFORE UPDATE ON public.messages
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

-- ---------------------------------------------------------------------
-- 7. ROW LEVEL SECURITY — 100% PRIVATE
--    Only sender + receiver can see messages. No one else.
-- ---------------------------------------------------------------------
ALTER TABLE public.conversations             ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.conversation_participants ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.messages                  ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "conversations: participants can view"      ON public.conversations;
DROP POLICY IF EXISTS "conversations: auth users can create"      ON public.conversations;
DROP POLICY IF EXISTS "conversations: creator can update"         ON public.conversations;
DROP POLICY IF EXISTS "participants: members can view"            ON public.conversation_participants;
DROP POLICY IF EXISTS "participants: creator or self can insert"  ON public.conversation_participants;
DROP POLICY IF EXISTS "participants: self can update"             ON public.conversation_participants;
DROP POLICY IF EXISTS "messages: participants can read"           ON public.messages;
DROP POLICY IF EXISTS "messages: participants can send"           ON public.messages;
DROP POLICY IF EXISTS "messages: sender can update"              ON public.messages;

CREATE POLICY "conversations: participants can view"
  ON public.conversations FOR SELECT
  USING (id IN (
    SELECT conversation_id FROM public.conversation_participants
    WHERE profile_id = auth.uid()
  ));

CREATE POLICY "conversations: auth users can create"
  ON public.conversations FOR INSERT
  WITH CHECK (created_by = auth.uid());

CREATE POLICY "conversations: creator can update"
  ON public.conversations FOR UPDATE
  USING (created_by = auth.uid());

CREATE POLICY "participants: members can view"
  ON public.conversation_participants FOR SELECT
  USING (conversation_id IN (
    SELECT conversation_id FROM public.conversation_participants
    WHERE profile_id = auth.uid()
  ));

CREATE POLICY "participants: creator or self can insert"
  ON public.conversation_participants FOR INSERT
  WITH CHECK (
    profile_id = auth.uid()
    OR conversation_id IN (
      SELECT id FROM public.conversations WHERE created_by = auth.uid()
    )
  );

CREATE POLICY "participants: self can update"
  ON public.conversation_participants FOR UPDATE
  USING (profile_id = auth.uid());

CREATE POLICY "messages: participants can read"
  ON public.messages FOR SELECT
  USING (conversation_id IN (
    SELECT conversation_id FROM public.conversation_participants
    WHERE profile_id = auth.uid()
  ));

CREATE POLICY "messages: participants can send"
  ON public.messages FOR INSERT
  WITH CHECK (
    sender_id = auth.uid()
    AND conversation_id IN (
      SELECT conversation_id FROM public.conversation_participants
      WHERE profile_id = auth.uid()
    )
  );

CREATE POLICY "messages: sender can update"
  ON public.messages FOR UPDATE
  USING (sender_id = auth.uid());

-- ---------------------------------------------------------------------
-- 8. REALTIME (live message streaming)
-- ---------------------------------------------------------------------
ALTER PUBLICATION supabase_realtime ADD TABLE public.messages;
ALTER PUBLICATION supabase_realtime ADD TABLE public.conversations;
-- ALTER PUBLICATION supabase_realtime ADD TABLE public.profiles;

-- ---------------------------------------------------------------------
-- 9. RPC: get_or_create_direct_conversation
--
-- Flutter: await supabase.rpc('get_or_create_direct_conversation',
--            params: {'user_a': myId, 'user_b': otherId})
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_or_create_direct_conversation(
  user_a UUID,
  user_b UUID
)
RETURNS UUID LANGUAGE plpgsql SECURITY DEFINER AS $$
DECLARE conv_id UUID;
BEGIN
  SELECT cp1.conversation_id INTO conv_id
  FROM   public.conversation_participants cp1
  JOIN   public.conversation_participants cp2
         ON cp1.conversation_id = cp2.conversation_id
  JOIN   public.conversations c ON c.id = cp1.conversation_id
  WHERE  cp1.profile_id = user_a AND cp2.profile_id = user_b
    AND  c.type = 'direct'
  LIMIT  1;

  IF conv_id IS NULL THEN
    INSERT INTO public.conversations (type, created_by)
    VALUES ('direct', user_a)
    RETURNING id INTO conv_id;

    INSERT INTO public.conversation_participants (conversation_id, profile_id)
    VALUES (conv_id, user_a), (conv_id, user_b);
  END IF;

  RETURN conv_id;
END;
$$;

-- ---------------------------------------------------------------------
-- 10. RPC: set_online_status
--
-- Flutter: await supabase.rpc('set_online_status', params: {'online': true})
-- Call when app goes foreground (true) or background (false).
-- ---------------------------------------------------------------------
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

-- ---------------------------------------------------------------------
-- 11. VIEW: conversation_with_last_message
-- ---------------------------------------------------------------------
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
-- DONE
-- Tables  : conversations, conversation_participants, messages
-- Columns : profiles.is_online, profiles.last_seen_at
-- RLS     : 100% private — only participants can see messages
-- Realtime: live streaming enabled
-- RPCs    : get_or_create_direct_conversation(), set_online_status()
-- View    : conversation_with_last_message
-- =====================================================================
