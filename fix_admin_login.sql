-- =====================================================
-- FIX ADMIN LOGIN - Create Super Admin Account
-- =====================================================
-- Run this in Supabase SQL Editor to fix the admin login issue

-- Step 1: Check if superadmin@gmail.com exists
SELECT id, email, role FROM public.users WHERE email = 'superadmin@gmail.com';

-- Step 2: Update the user role to super_admin
UPDATE public.users 
SET role = 'super_admin' 
WHERE email = 'superadmin@gmail.com';

-- Step 3: Create the super_admin record
INSERT INTO public.super_admins (id, email, name, status)
SELECT 
    id,
    email,
    'Super Administrator',
    'active'
FROM public.users 
WHERE email = 'superadmin@gmail.com'
ON CONFLICT (id) DO UPDATE SET
    email = EXCLUDED.email,
    name = EXCLUDED.name,
    status = EXCLUDED.status;

-- Step 4: Verify the super admin was created
SELECT 
    u.id,
    u.email,
    u.role,
    sa.name,
    sa.status,
    'SUCCESS: Super admin created!' as result
FROM public.users u
JOIN public.super_admins sa ON u.id = sa.id
WHERE u.email = 'superadmin@gmail.com';