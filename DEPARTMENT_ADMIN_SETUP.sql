-- ===================================================================
-- CIVIC VOICE - DEPARTMENT ADMIN SETUP SCRIPT
-- ===================================================================
-- Run this script AFTER creating auth users in Supabase Auth
-- This sets up the department_admins table records intelligently
-- ===================================================================

-- ==============================================================
-- STEP 1: Create Department Admin Records
-- ==============================================================
-- Note: Users must first be created in Supabase Auth
-- Then run the SQL below to link them as department admins

-- Insert Water Resources Admin
INSERT INTO public.department_admins (user_id, email, full_name, department, status)
SELECT 
  id,
  email,
  COALESCE(raw_user_meta_data->>'full_name', 'Water Admin'),
  'Water Resources',
  'active'
FROM auth.users
WHERE email = 'water@civicvoice.com'
ON CONFLICT (email) DO UPDATE SET status = 'active'
RETURNING *;

-- Insert Transport & Traffic Admin
INSERT INTO public.department_admins (user_id, email, full_name, department, status)
SELECT 
  id,
  email,
  COALESCE(raw_user_meta_data->>'full_name', 'Traffic Admin'),
  'Transport & Traffic',
  'active'
FROM auth.users
WHERE email = 'traffic@civicvoice.com'
ON CONFLICT (email) DO UPDATE SET status = 'active'
RETURNING *;

-- Insert Health & Sanitation Admin
INSERT INTO public.department_admins (user_id, email, full_name, department, status)
SELECT 
  id,
  email,
  COALESCE(raw_user_meta_data->>'full_name', 'Health Admin'),
  'Health & Sanitation',
  'active'
FROM auth.users
WHERE email = 'health@civicvoice.com'
ON CONFLICT (email) DO UPDATE SET status = 'active'
RETURNING *;

-- Insert Power & Energy Admin
INSERT INTO public.department_admins (user_id, email, full_name, department, status)
SELECT 
  id,
  email,
  COALESCE(raw_user_meta_data->>'full_name', 'Power Admin'),
  'Power & Energy',
  'active'
FROM auth.users
WHERE email = 'power@civicvoice.com'
ON CONFLICT (email) DO UPDATE SET status = 'active'
RETURNING *;

-- Insert Law & Order Admin
INSERT INTO public.department_admins (user_id, email, full_name, department, status)
SELECT 
  id,
  email,
  COALESCE(raw_user_meta_data->>'full_name', 'Law Admin'),
  'Law & Order',
  'active'
FROM auth.users
WHERE email = 'law@civicvoice.com'
ON CONFLICT (email) DO UPDATE SET status = 'active'
RETURNING *;

-- Insert Environment Admin
INSERT INTO public.department_admins (user_id, email, full_name, department, status)
SELECT 
  id,
  email,
  COALESCE(raw_user_meta_data->>'full_name', 'Environment Admin'),
  'Environment',
  'active'
FROM auth.users
WHERE email = 'environment@civicvoice.com'
ON CONFLICT (email) DO UPDATE SET status = 'active'
RETURNING *;

-- Insert Public Works Admin
INSERT INTO public.department_admins (user_id, email, full_name, department, status)
SELECT 
  id,
  email,
  COALESCE(raw_user_meta_data->>'full_name', 'Works Admin'),
  'Public Works',
  'active'
FROM auth.users
WHERE email = 'works@civicvoice.com'
ON CONFLICT (email) DO UPDATE SET status = 'active'
RETURNING *;

-- Insert Rural & Urban Development Admin
INSERT INTO public.department_admins (user_id, email, full_name, department, status)
SELECT 
  id,
  email,
  COALESCE(raw_user_meta_data->>'full_name', 'Development Admin'),
  'Rural & Urban Development',
  'active'
FROM auth.users
WHERE email = 'development@civicvoice.com'
ON CONFLICT (email) DO UPDATE SET status = 'active'
RETURNING *;

-- ==============================================================
-- STEP 2: Update User Metadata with Department Admin Role
-- ==============================================================

UPDATE auth.users
SET raw_user_meta_data = raw_user_meta_data || '{"role": "department_admin"}'::jsonb
WHERE email IN (
  'water@civicvoice.com',
  'traffic@civicvoice.com',
  'health@civicvoice.com',
  'power@civicvoice.com',
  'law@civicvoice.com',
  'environment@civicvoice.com',
  'works@civicvoice.com',
  'development@civicvoice.com'
);

-- ==============================================================
-- STEP 3: Verify Setup
-- ==============================================================

-- Check all department admins are set up correctly
SELECT 
  da.email,
  da.full_name,
  da.department,
  da.status,
  da.created_at,
  CASE 
    WHEN au.id IS NOT NULL THEN '✅ Auth User Found'
    ELSE '❌ Auth User Missing'
  END as auth_status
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
-- STEP 4: Create Test Reports (Optional)
-- ==============================================================
-- Uncomment to create sample reports for testing

-- Water Report
-- INSERT INTO public.reports (user_id, title, description, category, priority, status)
-- VALUES (
--   (SELECT id FROM auth.users WHERE email = 'water@civicvoice.com' LIMIT 1),
--   'Water Pipeline Leak',
--   'Detected leak on Main Street',
--   'Water Resources',
--   'high',
--   'submitted'
-- );

-- Traffic Report
-- INSERT INTO public.reports (user_id, title, description, category, priority, status)
-- VALUES (
--   (SELECT id FROM auth.users WHERE email = 'traffic@civicvoice.com' LIMIT 1),
--   'Traffic Congestion',
--   'Heavy traffic at Central Junction',
--   'Transport & Traffic',
--   'medium',
--   'submitted'
-- );

-- ==============================================================
-- NOTES & SETUP INSTRUCTIONS
-- ==============================================================
/*

📌 IMPORTANT: Before running this script:

1. CREATE AUTH USERS FIRST:
   - Go to Supabase Dashboard → Authentication → Users
   - Add these 8 users with password: Anil@6606.
     * water@civicvoice.com
     * traffic@civicvoice.com
     * health@civicvoice.com
     * power@civicvoice.com
     * law@civicvoice.com
     * environment@civicvoice.com
     * works@civicvoice.com
     * development@civicvoice.com

2. RUN THIS SCRIPT:
   - Copy entire script to Supabase SQL Editor
   - Click RUN

3. VERIFY SETUP:
   - Scroll to the "Verify Setup" section output
   - All entries should show ✅ Auth User Found

4. TEST LOGIN:
   - Open app → Department Login
   - Enter: water@civicvoice.com / Anil@6606.
   - Select: Water Resources
   - Should navigate to Water Resources dashboard

5. IF ERRORS OCCUR:
   - Check auth users exist in Supabase
   - Verify email addresses match exactly
   - Check department_admins table has RLS policies enabled
   - Ensure reports table exists with correct structure

*/

-- ==============================================================
-- CATEGORY TO DEPARTMENT MAPPING (for report filtering)
-- ==============================================================
/*

Reports are filtered by matching the 'category' field in the reports table
with the 'department' field in the department_admins table.

Make sure your report categories exactly match department names:

Category (in reports) ←→ Department (in department_admins)
'Water Resources'     ←→ 'Water Resources'
'Power & Energy'      ←→ 'Power & Energy'
'Health & Sanitation' ←→ 'Health & Sanitation'
'Transport & Traffic' ←→ 'Transport & Traffic'
'Law & Order'         ←→ 'Law & Order'
'Environment'         ←→ 'Environment'
'Public Works'        ←→ 'Public Works'
'Rural & Urban Development' ←→ 'Rural & Urban Development'

If reports are not appearing, check that the category in reports matches
these department names exactly (case-sensitive).

*/
