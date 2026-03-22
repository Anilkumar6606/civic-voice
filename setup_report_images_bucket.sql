-- Supabase Storage setup for CivicVoice report image uploads
-- Run this in Supabase SQL Editor with a project owner/admin account.

-- 1) Create bucket if it does not exist
INSERT INTO storage.buckets (id, name, public)
SELECT 'report-images', 'report-images', true
WHERE NOT EXISTS (
  SELECT 1 FROM storage.buckets WHERE id = 'report-images'
);

-- 2) Allow authenticated users to upload images
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_policies
    WHERE schemaname = 'storage'
      AND tablename = 'objects'
      AND policyname = 'report_images_authenticated_insert'
  ) THEN
    CREATE POLICY report_images_authenticated_insert
    ON storage.objects
    FOR INSERT
    TO authenticated
    WITH CHECK (bucket_id = 'report-images');
  END IF;
END
$$;

-- 3) Allow public read for report images
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_policies
    WHERE schemaname = 'storage'
      AND tablename = 'objects'
      AND policyname = 'report_images_public_select'
  ) THEN
    CREATE POLICY report_images_public_select
    ON storage.objects
    FOR SELECT
    TO public
    USING (bucket_id = 'report-images');
  END IF;
END
$$;

-- 4) Optional: allow owners to update/delete their own files
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_policies
    WHERE schemaname = 'storage'
      AND tablename = 'objects'
      AND policyname = 'report_images_owner_update'
  ) THEN
    CREATE POLICY report_images_owner_update
    ON storage.objects
    FOR UPDATE
    TO authenticated
    USING (bucket_id = 'report-images' AND owner = auth.uid())
    WITH CHECK (bucket_id = 'report-images' AND owner = auth.uid());
  END IF;
END
$$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_policies
    WHERE schemaname = 'storage'
      AND tablename = 'objects'
      AND policyname = 'report_images_owner_delete'
  ) THEN
    CREATE POLICY report_images_owner_delete
    ON storage.objects
    FOR DELETE
    TO authenticated
    USING (bucket_id = 'report-images' AND owner = auth.uid());
  END IF;
END
$$;
