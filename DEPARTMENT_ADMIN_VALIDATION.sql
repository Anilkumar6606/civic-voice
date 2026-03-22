-- ===================================================================
-- DEPARTMENT ADMIN VALIDATION & FIX SCRIPT
-- ===================================================================
-- Run this script to validate setup and automatic fix any issues
-- ===================================================================

-- ==============================================================
-- VALIDATION SECTION 1: Check Auth Users
-- ==============================================================

WITH auth_status AS (
  SELECT 
    email,
    COUNT(*) as user_count,
    CASE 
      WHEN COUNT(*) > 0 THEN '✅ Created'
      ELSE '❌ Missing'
    END as status
  FROM auth.users
  WHERE email LIKE '%civicvoice.com%'
  GROUP BY email
),
expected_emails AS (
  SELECT UNNEST(ARRAY[
    'water@civicvoice.com',
    'traffic@civicvoice.com',
    'health@civicvoice.com',
    'power@civicvoice.com',
    'law@civicvoice.com',
    'environment@civicvoice.com',
    'works@civicvoice.com',
    'development@civicvoice.com'
  ]) as email
)
SELECT 
  ee.email,
  COALESCE(as.status, '❌ Missing') as auth_status,
  COALESCE(as.user_count, 0) as exists_count
FROM expected_emails ee
LEFT JOIN auth_status as ON ee.email = as.email
ORDER BY ee.email;

-- ==============================================================
-- VALIDATION SECTION 2: Check Department Admin Records
-- ==============================================================

SELECT 
  da.email,
  da.department,
  da.status,
  CASE 
    WHEN au.id IS NOT NULL THEN '✅ Linked'
    ELSE '❌ Not Linked'
  END as link_status,
  CASE 
    WHEN da.status = 'active' THEN '✅ Active'
    WHEN da.status = 'pending' THEN '⏳ Pending'
    ELSE '❌ Inactive'
  END as admin_status
FROM public.department_admins da
LEFT JOIN auth.users au ON da.email = au.email
WHERE da.department IN (
  'Water Resources',
  'Transport & Traffic',
  'Health & Sanitation',
  'Power & Energy',
  'Law & Order',
  'Environment',
  'Public Works',
  'Rural & Urban Development'
)
ORDER BY da.department;

-- ==============================================================
-- VALIDATION SECTION 3: Check Report Categories
-- ==============================================================

WITH category_check AS (
  SELECT 
    category,
    COUNT(*) as report_count,
    CASE 
      WHEN category IN (
        'Water Resources', 'Transport & Traffic', 'Health & Sanitation',
        'Power & Energy', 'Law & Order', 'Environment', 
        'Public Works', 'Rural & Urban Development'
      ) THEN '✅ Valid'
      ELSE '⚠️ Unknown/Invalid'
    END as validity
  FROM public.reports
  WHERE category IS NOT NULL
  GROUP BY category
  ORDER BY report_count DESC
)
SELECT * FROM category_check;

-- ==============================================================
-- VALIDATION SECTION 4: Check RLS Policies
-- ==============================================================

SELECT 
  schemaname,
  tablename,
  policyname,
  permissive,
  roles,
  qual,
  CASE 
    WHEN policyname IS NOT NULL THEN '✅ Policy Exists'
    ELSE '⚠️ No Policy'
  END as policy_status
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename IN ('department_admins', 'profiles', 'reports')
ORDER BY tablename, policyname;

-- ==============================================================
-- AUTO-FIX SECTION 1: Activate Pending Admins
-- ==============================================================

-- Automatically activate any pending department admins
UPDATE public.department_admins 
SET status = 'active'
WHERE status = 'pending'
  AND email LIKE '%civicvoice.com%'
  AND department IN (
    'Water Resources', 'Transport & Traffic', 'Health & Sanitation',
    'Power & Energy', 'Law & Order', 'Environment', 
    'Public Works', 'Rural & Urban Development'
  );

-- Verify activation
SELECT email, status FROM public.department_admins 
WHERE email LIKE '%civicvoice.com%' AND status = 'active';

-- ==============================================================
-- AUTO-FIX SECTION 2: Fix Invalid Categories
-- ==============================================================

-- Create mapping for common category issues
UPDATE public.reports
SET category = 'Water Resources'
WHERE category IN ('Water', 'water', 'WATER', 'water_resources', 'Water Resources Department');

UPDATE public.reports
SET category = 'Transport & Traffic'
WHERE category IN ('Traffic', 'traffic', 'TRAFFIC', 'transport', 'Transport', 'Transport & Traffic Department');

UPDATE public.reports
SET category = 'Health & Sanitation'
WHERE category IN ('Health', 'health', 'HEALTH', 'sanitation', 'Sanitation', 'Health & Sanitation Department');

UPDATE public.reports
SET category = 'Power & Energy'
WHERE category IN ('Power', 'power', 'POWER', 'energy', 'Energy', 'Power & Energy Department');

UPDATE public.reports
SET category = 'Law & Order'
WHERE category IN ('Law', 'law', 'LAW', 'order', 'Order', 'Law & Order Department');

UPDATE public.reports
SET category = 'Environment'
WHERE category IN ('Environmental', 'Env', 'env', 'ENV', 'Environment Department');

UPDATE public.reports
SET category = 'Public Works'
WHERE category IN ('Works', 'works', 'infrastructure', 'Infrastructure', 'Public Works Department');

UPDATE public.reports
SET category = 'Rural & Urban Development'
WHERE category IN ('Development', 'development', 'Urban', 'urban', 'Rural', 'rural', 'Rural & Urban Development Department');

-- ==============================================================
-- AUTO-FIX SECTION 3: Ensure User Metadata
-- ==============================================================

-- Add department_admin role metadata if missing
UPDATE auth.users
SET raw_user_meta_data = COALESCE(raw_user_meta_data, '{}'::jsonb) || '{"role": "department_admin"}'::jsonb
WHERE email LIKE '%civicvoice.com%'
  AND (raw_user_meta_data ? 'role') = false;

-- ==============================================================
-- FINAL VALIDATION REPORT
-- ==============================================================

-- Summary statistics
SELECT 
  'Department Admin Setup Status' as check_name,
  COUNT(DISTINCT da.email) as configured_admins,
  COUNT(DISTINCT CASE WHEN da.status = 'active' THEN da.email END) as active_admins,
  COUNT(DISTINCT CASE WHEN au.id IS NOT NULL THEN au.id END) as linked_auth_users,
  COUNT(DISTINCT r.category) as valid_report_categories,
  COUNT(r.id) as total_reports,
  CASE 
    WHEN COUNT(DISTINCT da.email) = 8 
      AND COUNT(DISTINCT CASE WHEN da.status = 'active' THEN da.email END) = 8
      AND COUNT(DISTINCT CASE WHEN au.id IS NOT NULL THEN au.id END) = 8
    THEN '✅ SETUP COMPLETE & ERROR-FREE'
    ELSE '⚠️ ISSUES DETECTED - See tables above'
  END as overall_status
FROM public.department_admins da
LEFT JOIN auth.users au ON da.email = au.email AND au.email LIKE '%civicvoice.com%'
LEFT JOIN public.reports r ON r.category = da.department;

-- ==============================================================
-- DIAGNOSTIC QUERIES
-- ==============================================================

-- If auth users not linking, check this
-- SELECT id, email, email_confirmed_at, raw_user_meta_data 
-- FROM auth.users WHERE email LIKE '%civicvoice.com%';

-- If reports not showing, check
-- SELECT id, user_id, category, status, created_at FROM public.reports 
-- WHERE category IN ('Water Resources', 'Transport & Traffic', etc.) 
-- LIMIT 10;

-- If department_admins table missing
-- Run COMPLETE_DATABASE_SETUP.sql first!

-- ==============================================================
-- CLEANUP (Optional - Remove Test Data)
-- ==============================================================

-- WARNING: Uncomment ONLY if you want to reset everything
/*
-- Delete all department admin test records
DELETE FROM public.department_admins 
WHERE email LIKE '%civicvoice.com%';

-- Delete auth users (must be done in Supabase Auth UI, not here)
-- Go to: Supabase Dashboard → Authentication → Users → Delete each user

-- Delete test reports
DELETE FROM public.reports 
WHERE category IN (
  'Water Resources', 'Transport & Traffic', 'Health & Sanitation',
  'Power & Energy', 'Law & Order', 'Environment', 
  'Public Works', 'Rural & Urban Development'
);
*/
