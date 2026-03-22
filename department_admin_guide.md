-- =====================================================
-- DEPARTMENT ADMIN LOGIN CREDENTIALS
-- =====================================================
-- After running setup_department_admins.sql, use these credentials to login:

-- GENERAL ADMIN (can approve requests)
-- Email: admin@gmail.com
-- Password: (use whatever password was set during registration)

-- SPECIFIC DEPARTMENT ADMINS
-- Email: health.admin@civic.gov
-- Password: admin123 (default, or register with your own password)

-- Email: roads.admin@civic.gov  
-- Password: admin123 (default, or register with your own password)

-- Email: water.admin@civic.gov
-- Password: admin123 (default, or register with your own password)

-- =====================================================
-- WHAT DEPARTMENT ADMINS CAN DO:
-- =====================================================
-- ✅ Approve/reject admin requests from regular users
-- ✅ Manage reports in their department
-- ✅ View department-specific analytics
-- ✅ Update report statuses (pending → in_progress → resolved)
-- ✅ Add admin comments to reports
-- ✅ Create notifications for users

-- =====================================================
-- NEXT STEPS:
-- =====================================================
-- 1. Run setup_department_admins.sql in Supabase SQL Editor
-- 2. Register one of the admin accounts in your Flutter app (or use existing admin@gmail.com)
-- 3. Login with department admin credentials
-- 4. Test admin request approval workflow
-- 5. Test report management features