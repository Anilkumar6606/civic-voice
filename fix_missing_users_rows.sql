-- Backfill missing rows in public.users for existing auth accounts
-- Run this once in Supabase SQL Editor.

INSERT INTO public.users (id, email, display_name, role, created_at)
SELECT
  au.id,
  au.email,
  COALESCE(au.raw_user_meta_data->>'display_name', split_part(au.email, '@', 1), ''),
  'user',
  NOW()
FROM auth.users au
LEFT JOIN public.users pu ON pu.id = au.id
WHERE pu.id IS NULL;

-- Quick verification
SELECT COUNT(*) AS missing_user_rows_after_backfill
FROM auth.users au
LEFT JOIN public.users pu ON pu.id = au.id
WHERE pu.id IS NULL;
