-- ===================================================================
-- VERIFY AND TEST THE NOTIFICATION SYSTEM
-- ===================================================================
-- Run this after COMPLETE_NOTIFICATION_SYSTEM.sql to verify everything
-- ===================================================================

-- Check 1: Verify all tables exist
SELECT 
  schemaname,
  tablename,
  TRUE as exists_check
FROM pg_tables
WHERE schemaname = 'public'
  AND tablename IN ('reports', 'notifications', 'department_admins', 'profiles')
ORDER BY tablename;

-- Check 2: Verify trigger is active
SELECT 
  trigger_name,
  action_timing,
  event_manipulation,
  event_object_table,
  CASE WHEN trigger_name = 'trigger_notify_admins_on_report' THEN '✅ ACTIVE'
       ELSE '❌ NOT ACTIVE'
  END as status
FROM information_schema.triggers
WHERE event_object_table = 'reports'
  AND event_object_schema = 'public';

-- Check 3: Show RLS policies on reports (Feed visibility)
RAISE NOTICE '';
RAISE NOTICE '📋 FEED VISIBILITY POLICIES:';
SELECT 
  ROW_NUMBER() OVER() as "#",
  policyname,
  cmd as operation,
  CASE 
    WHEN qual LIKE '%true%' THEN '✅ PUBLIC ACCESS'
    WHEN qual LIKE '%auth.uid()%' THEN '🔐 AUTHENTICATED'
    ELSE '🔒 RESTRICTED'
  END as access_level
FROM pg_policies
WHERE tablename = 'reports'
ORDER BY cmd, policyname;

-- Check 4: Show notification policies
RAISE NOTICE '';
RAISE NOTICE '🔔 NOTIFICATION VISIBILITY POLICIES:';
SELECT 
  ROW_NUMBER() OVER() as "#",
  policyname,
  cmd as operation
FROM pg_policies
WHERE tablename = 'notifications'
ORDER BY policyname;

-- Check 5: Count active department admins
RAISE NOTICE '';
RAISE NOTICE '👥 ACTIVE DEPARTMENT ADMINS:';
SELECT 
  department,
  COUNT(*) as admin_count,
  STRING_AGG(email, ', ') as emails
FROM public.department_admins
WHERE status = 'active'
GROUP BY department
ORDER BY department;

-- Check 6: Show recent reports
RAISE NOTICE '';
RAISE NOTICE '📝 RECENT REPORTS (Last 10):';
SELECT 
  title,
  category,
  status,
  user_name,
  to_char(created_at, 'YYYY-MM-DD HH24:MI') as submitted
FROM public.reports
ORDER BY created_at DESC
LIMIT 10;

-- Check 7: Show notifications sent to admins
RAISE NOTICE '';
RAISE NOTICE '📬 NOTIFICATIONS SENT (Last 10):';
SELECT 
  n.title,
  u.email as recipient,
  n.type,
  n.is_read,
  to_char(n.created_at, 'YYYY-MM-DD HH24:MI') as sent_at
FROM public.notifications n
LEFT JOIN auth.users u ON n.user_id = u.id
ORDER BY n.created_at DESC
LIMIT 10;

-- Check 8: Summary Report
DO $$
DECLARE
  total_reports INTEGER;
  total_notifications INTEGER;
  active_admins INTEGER;
  unread_notifications INTEGER;
BEGIN
  SELECT COUNT(*) INTO total_reports FROM public.reports;
  SELECT COUNT(*) INTO total_notifications FROM public.notifications;
  SELECT COUNT(*) INTO active_admins FROM public.department_admins WHERE status = 'active';
  SELECT COUNT(*) INTO unread_notifications FROM public.notifications WHERE is_read = FALSE;
  
  RAISE NOTICE '';
  RAISE NOTICE '════════════════════════════════════════════════════════';
  RAISE NOTICE '📊 NOTIFICATION SYSTEM SUMMARY';
  RAISE NOTICE '════════════════════════════════════════════════════════';
  RAISE NOTICE '';
  RAISE NOTICE 'Total Reports: %', total_reports;
  RAISE NOTICE 'Total Notifications Sent: %', total_notifications;
  RAISE NOTICE 'Unread Notifications: %', unread_notifications;
  RAISE NOTICE 'Active Department Admins: %', active_admins;
  RAISE NOTICE '';
  
  IF active_admins > 0 THEN
    RAISE NOTICE '✅ System is ready!';
    RAISE NOTICE '';
    RAISE NOTICE 'TEST IT:';
    RAISE NOTICE '1. Create a new report (Category: Water Resources)';
    RAISE NOTICE '2. Login as water@civicvoice.com';
    RAISE NOTICE '3. Check NOTIFICATIONS tab';
    RAISE NOTICE '4. Should see "New Report - Water Resources"';
    RAISE NOTICE '';
  ELSE
    RAISE NOTICE '⚠️  No active department admins found!';
    RAISE NOTICE 'Please run DEPARTMENT_ADMIN_SETUP.sql first';
    RAISE NOTICE '';
  END IF;
  
  RAISE NOTICE '════════════════════════════════════════════════════════';
  
END $$;

-- ==============================================================
-- DIAGNOSTIC: If notifications aren't working
-- ==============================================================

/*

If reports aren't triggering notifications, check:

1. Is the trigger active?
   → SELECT * FROM information_schema.triggers WHERE event_object_table = 'reports';

2. Do department admins exist?
   → SELECT * FROM public.department_admins WHERE status = 'active';

3. Does category match department name exactly?
   → SELECT DISTINCT category FROM public.reports;
   → SELECT DISTINCT department FROM public.department_admins;
   → They must match (case-insensitive)!

4. Test manually:
   → INSERT INTO public.notifications (user_id, title, message, type)
      VALUES ((SELECT id FROM auth.users LIMIT 1), 'Test', 'Test notification', 'report');

*/
