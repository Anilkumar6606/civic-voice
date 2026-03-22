-- Enforce ONLY the approved 8 department admin accounts.
-- Run in Supabase SQL Editor.

DROP TABLE IF EXISTS tmp_allowed_depts;
CREATE TEMP TABLE tmp_allowed_depts (
  email TEXT,
  department TEXT,
  full_name TEXT
) ON COMMIT DROP;

INSERT INTO tmp_allowed_depts (email, department, full_name)
VALUES
  ('pwddept@gmail.com', 'Public Works Department (PWD)', 'Public Works Department (PWD) Admin'),
  ('waterdept@gmail.com', 'Water Supply & Sewerage Department', 'Water Supply & Sewerage Department Admin'),
  ('electricitydept@gmail.com', 'Electricity Department', 'Electricity Department Admin'),
  ('sanitationdept@gmail.com', 'Sanitation & Waste Management Department', 'Sanitation & Waste Management Department Admin'),
  ('trafficdept@gmail.com', 'Traffic Department', 'Traffic Department Admin'),
  ('policedept@gmail.com', 'Law & Order (Police) Department', 'Law & Order (Police) Department Admin'),
  ('environmentdept@gmail.com', 'Environment & Parks Department', 'Environment & Parks Department Admin'),
  ('healthdept@gmail.com', 'Public Health Department', 'Public Health Department Admin');

DROP TABLE IF EXISTS tmp_matched_auth;
CREATE TEMP TABLE tmp_matched_auth AS
SELECT
  au.id AS user_id,
  lower(au.email) AS email,
  ad.department,
  ad.full_name
FROM tmp_allowed_depts ad
JOIN auth.users au ON lower(au.email) = lower(ad.email);

-- Remove existing rows for approved 8, then reinsert clean active records.
DELETE FROM public.department_admins da
USING tmp_matched_auth ma
WHERE da.user_id = ma.user_id
   OR lower(da.email) = ma.email;

INSERT INTO public.department_admins (
  user_id,
  email,
  full_name,
  department,
  status,
  created_at
)
SELECT
  ma.user_id,
  ma.email,
  ma.full_name,
  ma.department,
  'active',
  NOW()
FROM tmp_matched_auth ma;

-- Keep ONLY approved 8 departments in department_admins.
DELETE FROM public.department_admins da
WHERE lower(da.email) NOT IN (
  SELECT email FROM tmp_allowed_depts
);

-- Fix department_admins RLS recursion (42P17):
-- remove old policies and recreate minimal non-recursive policies.
DO $$
DECLARE
  p RECORD;
BEGIN
  FOR p IN
    SELECT policyname
    FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename = 'department_admins'
  LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.department_admins;', p.policyname);
  END LOOP;
END $$;

ALTER TABLE public.department_admins ENABLE ROW LEVEL SECURITY;

CREATE POLICY "department_admins_select_own"
ON public.department_admins
FOR SELECT
USING (
  auth.uid() = user_id
  OR status = 'active'
);

CREATE POLICY "department_admins_insert_own"
ON public.department_admins
FOR INSERT
WITH CHECK (
  auth.role() = 'service_role'
  OR auth.uid() = user_id
);

CREATE POLICY "department_admins_update_own"
ON public.department_admins
FOR UPDATE
USING (
  auth.role() = 'service_role'
  OR auth.uid() = user_id
)
WITH CHECK (
  auth.role() = 'service_role'
  OR auth.uid() = user_id
);

CREATE POLICY "department_admins_delete_service"
ON public.department_admins
FOR DELETE
USING (auth.role() = 'service_role');

-- Verification output
SELECT email, department, status
FROM public.department_admins
ORDER BY status DESC, department;
