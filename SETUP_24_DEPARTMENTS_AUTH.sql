-- =====================================================
-- SETUP 24 DEPARTMENT ADMIN ACCOUNTS - SUPABASE AUTH
-- =====================================================
-- 
-- Instructions:
-- 1. Go to Supabase →  Project Dashboard → SQL Editor
-- 2. Copy and paste this entire script
-- 3. Run it to create all 24 auth users
--
-- Password for all: Anil@6606.
-- =====================================================

-- Note: In Supabase, auth users need to be created through the Auth interface
-- OR via SQL using auth.users table. Below is the recommended approach using
-- the Supabase Auth API during app registration/setup.
--
-- For immediate setup, use the GUI: Authentication → Users → Add User
-- and create each account manually, OR run via backend API.
--
-- These are the credentials to create:

-- 1. Roads & Highways Department
-- Email: roads@civicvoice.com
-- Password: Anil@6606.

-- 2. Police Department
-- Email: police@civicvoice.com
-- Password: Anil@6606.

-- 3. Fire & Emergency Services
-- Email: fire@civicvoice.com
-- Password: Anil@6606.

-- 4. Disaster Management Authority
-- Email: disaster@civicvoice.com
-- Password: Anil@6606.

-- 5. Municipal Corporation
-- Email: municipal@civicvoice.com
-- Password: Anil@6606.

-- 6. Education Department
-- Email: education@civicvoice.com
-- Password: Anil@6606.

-- 7. Social Welfare Department
-- Email: social@civicvoice.com
-- Password: Anil@6606.

-- 8. Women & Child Development
-- Email: womenchild@civicvoice.com
-- Password: Anil@6606.

-- 9. Food & Civil Supplies
-- Email: food@civicvoice.com
-- Password: Anil@6606.

-- 10. Housing Board
-- Email: housing@civicvoice.com
-- Password: Anil@6606.

-- 11. Urban Planning Department
-- Email: urbanplanning@civicvoice.com
-- Password: Anil@6606.

-- 12. Revenue Department
-- Email: revenue@civicvoice.com
-- Password: Anil@6606.

-- 13. Transport Authority
-- Email: transport@civicvoice.com
-- Password: Anil@6606.

-- 14. Pollution Control Board
-- Email: pollution@civicvoice.com
-- Password: Anil@6606.

-- 15. Animal Husbandry Department
-- Email: animal@civicvoice.com
-- Password: Anil@6606.

-- 16. Agriculture Department
-- Email: agriculture@civicvoice.com
-- Password: Anil@6606.

-- 17. Tourism Department
-- Email: tourism@civicvoice.com
-- Password: Anil@6606.

-- 18. Water Supply & Sewerage Board
-- Email: watersupply@civicvoice.com
-- Password: Anil@6606.

-- 19. Cyber Crime Department
-- Email: cybercrime@civicvoice.com
-- Password: Anil@6606.

-- 20. Traffic Police
-- Email: trafficpolice@civicvoice.com
-- Password: Anil@6606.

-- 21. Electricity Board
-- Email: electricity@civicvoice.com
-- Password: Anil@6606.

-- 22. Skill Development Department
-- Email: skill@civicvoice.com
-- Password: Anil@6606.

-- 23. Public Grievance Cell
-- Email: grievance@civicvoice.com
-- Password: Anil@6606.

-- 24. Consumer Protection Department
-- Email: consumer@civicvoice.com
-- Password: Anil@6606.

-- =====================================================
-- ALTERNATIVE: Create via Auth GUI
-- =====================================================
--
-- Steps:
-- 1. Go to Supabase Dashboard → Authentication → Users
-- 2. Click "Add user" (+ icon)
-- 3. Enter email and password
-- 4. Click "Save" 
-- 5. Repeat for all 24 accounts
--
-- This ensures proper hashing and security settings.

-- =====================================================
-- THEN: Run INSERT into department_admins table
-- =====================================================
-- See: SETUP_24_DEPARTMENTS_ADMINS.sql
