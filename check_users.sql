-- =====================================================
-- CHECK EXISTING USERS AND ADMIN STATUS
-- =====================================================
-- Run this to see all current users and their roles

-- Check all users
SELECT 
    id,
    email,
    display_name,
    role,
    created_at,
    is_banned
FROM public.users
ORDER BY created_at DESC;

-- Check super admins
SELECT 
    sa.id,
    sa.email,
    sa.name,
    sa.status,
    u.role as user_role
FROM public.super_admins sa
LEFT JOIN public.users u ON sa.id = u.id;

-- Check admin requests
SELECT 
    ar.id,
    ar.email,
    ar.full_name,
    ar.department,
    ar.status,
    u.role as current_user_role
FROM public.admin_requests ar
LEFT JOIN public.users u ON ar.user_id = u.id
ORDER BY ar.created_at DESC;