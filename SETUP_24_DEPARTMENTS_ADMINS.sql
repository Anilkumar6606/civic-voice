-- =====================================================
-- SETUP 24 DEPARTMENT ADMIN RECORDS - DATABASE
-- =====================================================
--
-- Prerequisites:
-- 1. Create all 24 auth users first using Supabase Auth GUI
--    (See: SETUP_24_DEPARTMENTS_AUTH.sql)
--
-- 2. Auth users created in Supabase project
--
-- Then run this script in Supabase SQL Editor to:
-- - Create profiles for each department admin
-- - Insert department_admins records
--
-- =====================================================

-- Step 1: Create profiles for all 24 department admins
-- (Profiles auto-created on signup, but we can ensure they exist)

INSERT INTO public.profiles (
  id, email, full_name, designation, is_banned, created_at
) VALUES
('dept-roads-uuid', 'roads@civicvoice.com', 'Roads & Highways Department', 'Department Admin', false, now()),
('dept-police-uuid', 'police@civicvoice.com', 'Police Department', 'Department Admin', false, now()),
('dept-fire-uuid', 'fire@civicvoice.com', 'Fire & Emergency Services', 'Department Admin', false, now()),
('dept-disaster-uuid', 'disaster@civicvoice.com', 'Disaster Management', 'Department Admin', false, now()),
('dept-municipal-uuid', 'municipal@civicvoice.com', 'Municipal Corporation', 'Department Admin', false, now()),
('dept-education-uuid', 'education@civicvoice.com', 'Education Department', 'Department Admin', false, now()),
('dept-social-uuid', 'social@civicvoice.com', 'Social Welfare', 'Department Admin', false, now()),
('dept-womenchild-uuid', 'womenchild@civicvoice.com', 'Women & Child Development', 'Department Admin', false, now()),
('dept-food-uuid', 'food@civicvoice.com', 'Food & Civil Supplies', 'Department Admin', false, now()),
('dept-housing-uuid', 'housing@civicvoice.com', 'Housing Board', 'Department Admin', false, now()),
('dept-urbanplanning-uuid', 'urbanplanning@civicvoice.com', 'Urban Planning', 'Department Admin', false, now()),
('dept-revenue-uuid', 'revenue@civicvoice.com', 'Revenue Department', 'Department Admin', false, now()),
('dept-transport-uuid', 'transport@civicvoice.com', 'Transport Authority', 'Department Admin', false, now()),
('dept-pollution-uuid', 'pollution@civicvoice.com', 'Pollution Control', 'Department Admin', false, now()),
('dept-animal-uuid', 'animal@civicvoice.com', 'Animal Husbandry', 'Department Admin', false, now()),
('dept-agriculture-uuid', 'agriculture@civicvoice.com', 'Agriculture Department', 'Department Admin', false, now()),
('dept-tourism-uuid', 'tourism@civicvoice.com', 'Tourism Department', 'Department Admin', false, now()),
('dept-watersupply-uuid', 'watersupply@civicvoice.com', 'Water Supply & Sewerage', 'Department Admin', false, now()),
('dept-cybercrime-uuid', 'cybercrime@civicvoice.com', 'Cyber Crime Department', 'Department Admin', false, now()),
('dept-trafficpolice-uuid', 'trafficpolice@civicvoice.com', 'Traffic Police', 'Department Admin', false, now()),
('dept-electricity-uuid', 'electricity@civicvoice.com', 'Electricity Board', 'Department Admin', false, now()),
('dept-skill-uuid', 'skill@civicvoice.com', 'Skill Development', 'Department Admin', false, now()),
('dept-grievance-uuid', 'grievance@civicvoice.com', 'Public Grievance Cell', 'Department Admin', false, now()),
('dept-consumer-uuid', 'consumer@civicvoice.com', 'Consumer Protection', 'Department Admin', false, now())
ON CONFLICT (email) DO NOTHING;

-- =====================================================
-- Step 2: Insert department_admins records
-- =====================================================
-- Maps each email to its corresponding department

INSERT INTO public.department_admins (
  email, full_name, department, status, user_id, created_at
) VALUES
('roads@civicvoice.com', 'Roads & Highways Department', 'Roads & Highways', 'active', 'dept-roads-uuid', now()),
('police@civicvoice.com', 'Police Department', 'Police', 'active', 'dept-police-uuid', now()),
('fire@civicvoice.com', 'Fire & Emergency Services', 'Fire & Emergency Services', 'active', 'dept-fire-uuid', now()),
('disaster@civicvoice.com', 'Disaster Management', 'Disaster Management', 'active', 'dept-disaster-uuid', now()),
('municipal@civicvoice.com', 'Municipal Corporation', 'Municipal Corporation', 'active', 'dept-municipal-uuid', now()),
('education@civicvoice.com', 'Education Department', 'Education', 'active', 'dept-education-uuid', now()),
('social@civicvoice.com', 'Social Welfare Department', 'Social Welfare', 'active', 'dept-social-uuid', now()),
('womenchild@civicvoice.com', 'Women & Child Development', 'Women & Child Development', 'active', 'dept-womenchild-uuid', now()),
('food@civicvoice.com', 'Food & Civil Supplies', 'Food & Civil Supplies', 'active', 'dept-food-uuid', now()),
('housing@civicvoice.com', 'Housing Board', 'Housing', 'active', 'dept-housing-uuid', now()),
('urbanplanning@civicvoice.com', 'Urban Planning Department', 'Urban Planning', 'active', 'dept-urbanplanning-uuid', now()),
('revenue@civicvoice.com', 'Revenue Department', 'Revenue', 'active', 'dept-revenue-uuid', now()),
('transport@civicvoice.com', 'Transport Authority', 'Transport Authority', 'active', 'dept-transport-uuid', now()),
('pollution@civicvoice.com', 'Pollution Control Board', 'Pollution Control', 'active', 'dept-pollution-uuid', now()),
('animal@civicvoice.com', 'Animal Husbandry Department', 'Animal Husbandry', 'active', 'dept-animal-uuid', now()),
('agriculture@civicvoice.com', 'Agriculture Department', 'Agriculture', 'active', 'dept-agriculture-uuid', now()),
('tourism@civicvoice.com', 'Tourism Department', 'Tourism', 'active', 'dept-tourism-uuid', now()),
('watersupply@civicvoice.com', 'Water Supply & Sewerage Board', 'Water Supply & Sewerage', 'active', 'dept-watersupply-uuid', now()),
('cybercrime@civicvoice.com', 'Cyber Crime Department', 'Cyber Crime', 'active', 'dept-cybercrime-uuid', now()),
('trafficpolice@civicvoice.com', 'Traffic Police', 'Traffic Police', 'active', 'dept-trafficpolice-uuid', now()),
('electricity@civicvoice.com', 'Electricity Board', 'Electricity Board', 'active', 'dept-electricity-uuid', now()),
('skill@civicvoice.com', 'Skill Development Department', 'Skill Development', 'active', 'dept-skill-uuid', now()),
('grievance@civicvoice.com', 'Public Grievance Cell', 'Public Grievance Cell', 'active', 'dept-grievance-uuid', now()),
('consumer@civicvoice.com', 'Consumer Protection Department', 'Consumer Protection', 'active', 'dept-consumer-uuid', now())
ON CONFLICT (email) DO UPDATE SET
  status = 'active',
  updated_at = now();

-- =====================================================
-- Step 3: Verify insertion
-- =====================================================
-- Run these queries to verify:

-- Check total department admins
SELECT COUNT(*) as total_admins FROM public.department_admins;

-- Check all 24 departments
SELECT email, department, status FROM public.department_admins 
ORDER BY created_at DESC;

-- =====================================================
-- NOTES
-- =====================================================
-- * All 24 admins created with status = 'active'
-- * Department names MUST MATCH exactly with displayName in constants.dart
-- * Auto-notifications will route reports by department name match
-- * Each admin can login with their email + password (Anil@6606.)
