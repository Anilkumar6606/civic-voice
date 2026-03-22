-- =====================================================
-- CREATE SUPER ADMIN ACCOUNT
-- =====================================================
-- Run this in Supabase SQL Editor after creating a user account

-- First, update the user's role to super_admin
-- Replace 'admin@gmail.com' with your desired admin email
UPDATE public.users 
SET role = 'super_admin' 
WHERE email = 'admin@gmail.com';

-- Then create the super_admin record
-- Replace 'admin@gmail.com' and 'Super Admin' with your details
INSERT INTO public.super_admins (id, email, name, status)
SELECT 
    id,
    'admin@gmail.com',
    'Super Admin',
    'active'
FROM public.users 
WHERE email = 'admin@gmail.com'
ON CONFLICT (id) DO NOTHING;

-- Verify the super admin was created
SELECT 
    u.id,
    u.email,
    u.role,
    sa.name,
    sa.status
FROM public.users u
LEFT JOIN public.super_admins sa ON u.id = sa.id
WHERE u.email = 'admin@gmail.com';