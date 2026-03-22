-- =====================================================
-- SIMPLIFIED DEPARTMENT ADMIN SETUP
-- =====================================================
-- This script sets up the system for department admin only (no super admin)

-- Step 1: Update users table role constraint (remove super_admin option)
ALTER TABLE public.users 
DROP CONSTRAINT IF EXISTS users_role_check;

ALTER TABLE public.users 
ADD CONSTRAINT users_role_check 
CHECK (role IN ('user', 'department_admin'));

-- Step 2: Update existing super_admin users to department_admin
UPDATE public.users 
SET role = 'department_admin' 
WHERE role = 'super_admin';

-- Step 3: Drop super_admins table (we don't need it anymore)
DROP TABLE IF EXISTS public.super_admins CASCADE;

-- Step 4: Verify setup
SELECT 
    'Setup completed - Only department admin system active' as status,
    COUNT(*) as total_users,
    COUNT(CASE WHEN role = 'department_admin' THEN 1 END) as department_admins,
    COUNT(CASE WHEN role = 'user' THEN 1 END) as regular_users
FROM public.users;