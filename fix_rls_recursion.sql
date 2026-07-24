-- =====================================================================
-- FIX: Infinite recursion in conversation_participants RLS policy
-- Run this in: Supabase Dashboard → SQL Editor → New Query → Run
-- =====================================================================

-- The old policy caused infinite recursion because it queried
-- conversation_participants INSIDE a policy ON conversation_participants.
-- Fix: A user simply sees rows where they are the participant (no self-join).

DROP POLICY IF EXISTS "participants: members can view"   ON public.conversation_participants;
DROP POLICY IF EXISTS "cp_select_member"                 ON public.conversation_participants;

-- Simple, recursion-free: a user can read their own participant rows.
-- The conversations policy (which queries this table) still works fine
-- because it lives on a DIFFERENT table.
CREATE POLICY "cp_select_self"
  ON public.conversation_participants FOR SELECT
  USING (profile_id = auth.uid());

-- =====================================================================
-- Also fix the conversations SELECT policy to be safe
-- (queries conversation_participants — OK, different table, no recursion)
-- =====================================================================
DROP POLICY IF EXISTS "conversations: participants can view"    ON public.conversations;
DROP POLICY IF EXISTS "conversations_select_participant"        ON public.conversations;

CREATE POLICY "conversations_select_participant"
  ON public.conversations FOR SELECT
  USING (
    id IN (
      SELECT conversation_id
      FROM   public.conversation_participants
      WHERE  profile_id = auth.uid()
    )
  );

-- =====================================================================
-- Also fix messages SELECT policy (same pattern, safe — different table)
-- =====================================================================
DROP POLICY IF EXISTS "messages: participants can read"    ON public.messages;
DROP POLICY IF EXISTS "messages_select_participant"        ON public.messages;

CREATE POLICY "messages_select_participant"
  ON public.messages FOR SELECT
  USING (
    conversation_id IN (
      SELECT conversation_id
      FROM   public.conversation_participants
      WHERE  profile_id = auth.uid()
    )
  );

-- DONE: recursion fixed.
-- Each policy now queries a DIFFERENT table than the one it guards.
