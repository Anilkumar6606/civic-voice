-- =====================================================
-- CHECK IF SUPERADMIN ACCOUNT EXISTS
-- =====================================================
-- Run this first to see what accounts exist

-- Check if superadmin@gmail.com exists
SELECT 
    id, 
    email, 
    display_name, 
    role, 
    created_at,
    'Account exists in users table' as status
FROM public.users 
WHERE email = 'superadmin@gmail.com';

-- Check all existing users (to see what's in the database)
SELECT 
    id, 
    email, 
    display_name, 
    role, 
    created_at
FROM public.users 
ORDER BY created_at DESC
LIMIT 10;

-- Check existing super admins
SELECT 
    sa.id,
    sa.email,
    sa.name,
    sa.status,
    u.role as user_role
FROM public.super_admins sa
LEFT JOIN public.users u ON sa.id = u.id;