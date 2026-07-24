-- =====================================================================
-- FIX: Supabase Storage Row-Level Security policy for uploads
-- Run this in: Supabase Dashboard → SQL Editor → New Query → Run
-- =====================================================================

-- Drop old storage policies to avoid conflicts
DROP POLICY IF EXISTS "avatar_upload_own"  ON storage.objects;
DROP POLICY IF EXISTS "avatar_update_own"  ON storage.objects;
DROP POLICY IF EXISTS "avatar_read_public" ON storage.objects;

-- 1. Insert/Upload policy: Ensures the file path starts with the user's authenticated UUID
CREATE POLICY "avatar_upload_own" ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'avatars'
    AND POSITION(auth.uid()::text IN name) = 1
  );

-- 2. Update/Replace policy: Ensures the user owns the existing file
CREATE POLICY "avatar_update_own" ON storage.objects
  FOR UPDATE TO authenticated
  USING (
    bucket_id = 'avatars'
    AND POSITION(auth.uid()::text IN name) = 1
  );

-- 3. Read policy: Public access to read all avatar images
CREATE POLICY "avatar_read_public" ON storage.objects
  FOR SELECT USING (bucket_id = 'avatars');

-- Make sure the bucket exists and is public
INSERT INTO storage.buckets (id, name, public)
VALUES ('avatars', 'avatars', true)
ON CONFLICT (id) DO NOTHING;
