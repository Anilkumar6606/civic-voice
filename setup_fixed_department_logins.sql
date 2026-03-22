-- ===================================================================
-- FIXED DEPARTMENT LOGIN SETUP (8 departments)
-- ===================================================================
-- Purpose:
-- 1) Map fixed department emails to fixed department names
-- 2) Ensure department_admins has active row with correct user_id
-- 3) Ensure public.users role is department_admin
-- 4) Ensure auth.users metadata has role + department
--
-- Run this in Supabase SQL Editor after creating Auth users.
-- ===================================================================

-- Fixed mapping used by app login screen
WITH department_map AS (
  SELECT *
  FROM (
    VALUES
      ('pwddept@gmail.com', 'Public Works Department (PWD)', 'Public Works Admin'),
      ('waterdept@gmail.com', 'Water Supply & Sewerage Department', 'Water Department Admin'),
      ('electricitydept@gmail.com', 'Electricity Department', 'Electricity Department Admin'),
      ('sanitationdept@gmail.com', 'Sanitation & Waste Management Department', 'Sanitation Department Admin'),
      ('trafficdept@gmail.com', 'Traffic Department', 'Traffic Department Admin'),
      ('policedept@gmail.com', 'Law & Order (Police) Department', 'Police Department Admin'),
      ('environmentdept@gmail.com', 'Environment & Parks Department', 'Environment Department Admin'),
      ('healthdept@gmail.com', 'Public Health Department', 'Public Health Department Admin')
  ) AS t(email, department, full_name)
)

-- Update existing rows by email and link correct auth user_id
UPDATE public.department_admins da
SET
  user_id = au.id,
  department = dm.department,
  full_name = COALESCE(NULLIF(da.full_name, ''), dm.full_name),
  status = 'active'
FROM auth.users au
JOIN department_map dm ON lower(au.email) = lower(dm.email)
WHERE lower(da.email) = lower(dm.email);

-- Insert rows that do not exist yet
WITH department_map AS (
  SELECT *
  FROM (
    VALUES
      ('pwddept@gmail.com', 'Public Works Department (PWD)', 'Public Works Admin'),
      ('waterdept@gmail.com', 'Water Supply & Sewerage Department', 'Water Department Admin'),
      ('electricitydept@gmail.com', 'Electricity Department', 'Electricity Department Admin'),
      ('sanitationdept@gmail.com', 'Sanitation & Waste Management Department', 'Sanitation Department Admin'),
      ('trafficdept@gmail.com', 'Traffic Department', 'Traffic Department Admin'),
      ('policedept@gmail.com', 'Law & Order (Police) Department', 'Police Department Admin'),
      ('environmentdept@gmail.com', 'Environment & Parks Department', 'Environment Department Admin'),
      ('healthdept@gmail.com', 'Public Health Department', 'Public Health Department Admin')
  ) AS t(email, department, full_name)
)
INSERT INTO public.department_admins (user_id, email, full_name, department, status)
SELECT
  au.id,
  au.email,
  COALESCE(au.raw_user_meta_data->>'full_name', dm.full_name),
  dm.department,
  'active'
FROM auth.users au
JOIN department_map dm ON lower(au.email) = lower(dm.email)
LEFT JOIN public.department_admins da ON lower(da.email) = lower(dm.email)
WHERE da.email IS NULL;

-- Ensure app role in public.users
UPDATE public.users u
SET role = 'department_admin'
FROM auth.users au
WHERE u.id = au.id
  AND lower(au.email) IN (
    'pwddept@gmail.com',
    'waterdept@gmail.com',
    'electricitydept@gmail.com',
    'sanitationdept@gmail.com',
    'trafficdept@gmail.com',
    'policedept@gmail.com',
    'environmentdept@gmail.com',
    'healthdept@gmail.com'
  );

-- Ensure auth metadata has role + exact department
UPDATE auth.users au
SET raw_user_meta_data =
  COALESCE(au.raw_user_meta_data, '{}'::jsonb) ||
  jsonb_build_object('role', 'department_admin', 'department', da.department)
FROM public.department_admins da
WHERE au.id = da.user_id
  AND lower(da.email) IN (
    'pwddept@gmail.com',
    'waterdept@gmail.com',
    'electricitydept@gmail.com',
    'sanitationdept@gmail.com',
    'trafficdept@gmail.com',
    'policedept@gmail.com',
    'environmentdept@gmail.com',
    'healthdept@gmail.com'
  )
  AND da.status = 'active';

-- Verification
SELECT
  da.email,
  da.user_id,
  da.department,
  da.status,
  u.role AS public_role,
  au.raw_user_meta_data->>'role' AS auth_role,
  au.raw_user_meta_data->>'department' AS auth_department
FROM public.department_admins da
LEFT JOIN public.users u ON u.id = da.user_id
LEFT JOIN auth.users au ON au.id = da.user_id
WHERE lower(da.email) IN (
  'pwddept@gmail.com',
  'waterdept@gmail.com',
  'electricitydept@gmail.com',
  'sanitationdept@gmail.com',
  'trafficdept@gmail.com',
  'policedept@gmail.com',
  'environmentdept@gmail.com',
  'healthdept@gmail.com'
)
ORDER BY da.department, da.email;
