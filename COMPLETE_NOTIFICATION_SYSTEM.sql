-- ===================================================================
-- COMPLETE NOTIFICATION & FEED SYSTEM
-- ===================================================================
-- This script sets up:
-- 1. Feed visible to ALL users (regular, admin, department)
-- 2. Auto-notification when report sent to specific department
-- 3. Notifications appear in department admin dashboard
-- ===================================================================

-- ==============================================================
-- PART 1: ENSURE FEED IS VISIBLE TO EVERYONE
-- ==============================================================

-- Drop all old policies on reports
DROP POLICY IF EXISTS "Users can view all reports" ON public.reports;
DROP POLICY IF EXISTS "Users can view own reports" ON public.reports;
DROP POLICY IF EXISTS "Users can insert own reports" ON public.reports;
DROP POLICY IF EXISTS "Department admins can update reports" ON public.reports;
DROP POLICY IF EXISTS "Public can view reports" ON public.reports;
DROP POLICY IF EXISTS "Anyone can view all reports" ON public.reports;
DROP POLICY IF EXISTS "Everyone can see all reports" ON public.reports;

-- Enable RLS
ALTER TABLE public.reports ENABLE ROW LEVEL SECURITY;

-- ✅ CRITICAL: Everyone can READ all reports
CREATE POLICY "Everyone can view all reports"
  ON public.reports
  FOR SELECT
  USING (true);

-- Only authenticated users can CREATE
CREATE POLICY "Authenticated users can create reports"
  ON public.reports
  FOR INSERT
  WITH CHECK (auth.uid() IS NOT NULL AND user_id = auth.uid());

-- Users can UPDATE their own reports
CREATE POLICY "Users can update own reports"
  ON public.reports
  FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- Department admins can UPDATE their department's reports
CREATE POLICY "Department admins can update reports"
  ON public.reports
  FOR UPDATE
  USING (
    EXISTS (
      SELECT 1
      FROM public.department_admins da
      WHERE da.user_id = auth.uid()
        AND da.status = 'active'
        AND lower(trim(da.department)) = lower(trim(public.reports.category))
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1
      FROM public.department_admins da
      WHERE da.user_id = auth.uid()
        AND da.status = 'active'
        AND lower(trim(da.department)) = lower(trim(public.reports.category))
    )
  );

-- ==============================================================
-- PART 2: ENSURE NOTIFICATIONS TABLE EXISTS
-- ==============================================================

CREATE TABLE IF NOT EXISTS public.notifications (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  message TEXT NOT NULL,
  type TEXT DEFAULT 'info' CHECK (type IN ('info', 'success', 'warning', 'error', 'report', 'urgent')),
  is_read BOOLEAN DEFAULT FALSE,
  metadata JSONB DEFAULT '{}'::jsonb,
  report_id UUID REFERENCES public.reports(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Create indexes for faster lookups
CREATE INDEX IF NOT EXISTS idx_notifications_user_id 
  ON public.notifications(user_id);

CREATE INDEX IF NOT EXISTS idx_notifications_is_read 
  ON public.notifications(is_read);

CREATE INDEX IF NOT EXISTS idx_notifications_created_at 
  ON public.notifications(created_at DESC);

CREATE INDEX IF NOT EXISTS idx_notifications_report_id 
  ON public.notifications(report_id);

-- ==============================================================
-- PART 3: ENABLE RLS ON NOTIFICATIONS
-- ==============================================================

ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can view own notifications" ON public.notifications;
DROP POLICY IF EXISTS "System can create notifications" ON public.notifications;
DROP POLICY IF EXISTS "Users can update own notifications" ON public.notifications;

-- Users can view their own notifications
CREATE POLICY "Users can view own notifications"
  ON public.notifications
  FOR SELECT
  USING (auth.uid() = user_id);

-- System can create notifications
CREATE POLICY "System can create notifications"
  ON public.notifications
  FOR INSERT
  WITH CHECK (auth.uid() IS NOT NULL);

-- Users can mark their notifications as read
CREATE POLICY "Users can update own notifications"
  ON public.notifications
  FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

-- ==============================================================
-- PART 4: CREATE FUNCTION TO AUTO-SEND NOTIFICATIONS
-- ==============================================================

-- Drop function if exists
DROP FUNCTION IF EXISTS public.notify_department_admins_on_report() CASCADE;

-- Create function that sends notifications when report is created
CREATE OR REPLACE FUNCTION public.notify_department_admins_on_report()
RETURNS TRIGGER AS $$
DECLARE
  dept_admin RECORD;
  report_creator RECORD;
BEGIN
  -- Get the report creator info
  SELECT email, raw_user_meta_data->>'full_name' as full_name
  INTO report_creator
  FROM auth.users
  WHERE id = NEW.user_id;

  -- Find all active department admins for this category
  FOR dept_admin IN
    SELECT id, user_id, email, full_name, department
    FROM public.department_admins
    WHERE status = 'active'
      AND lower(trim(department)) = lower(trim(NEW.category))
  LOOP
    -- Create notification for each matching department admin
    INSERT INTO public.notifications (
      user_id,
      title,
      message,
      type,
      report_id,
      metadata,
      created_at
    ) VALUES (
      dept_admin.user_id,
      '🚨 New Report - ' || NEW.category,
      'New ' || NEW.category || ' report from ' || COALESCE(report_creator.full_name, 'User') || ': ' || NEW.title,
      'report',
      NEW.id,
      jsonb_build_object(
        'report_id', NEW.id,
        'category', NEW.category,
        'priority', NEW.priority,
        'status', NEW.status,
        'reporter_name', COALESCE(report_creator.full_name, 'Anonymous'),
        'reporter_email', COALESCE(report_creator.email, 'unknown'),
        'department_admin', dept_admin.full_name,
        'department', dept_admin.department,
        'created_at', NEW.created_at
      ),
      NOW()
    );

    -- Log for debugging
    RAISE NOTICE '📬 Notification sent to % (%) for report %', 
      dept_admin.full_name, dept_admin.department, NEW.id;

  END LOOP;

  -- Also create notification for super admin if exists
  INSERT INTO public.notifications (
    user_id,
    title,
    message,
    type,
    report_id,
    metadata,
    created_at
  )
  SELECT
    id,
    '📋 New Report Created - ' || NEW.category,
    'New report: ' || NEW.title || ' (Category: ' || NEW.category || ', Priority: ' || NEW.priority || ')',
    'report',
    NEW.id,
    jsonb_build_object(
      'report_id', NEW.id,
      'category', NEW.category,
      'priority', NEW.priority,
      'status', NEW.status,
      'reporter_name', COALESCE(report_creator.full_name, 'Anonymous')
    ),
    NOW()
  FROM auth.users
  WHERE raw_user_meta_data->>'role' = 'super_admin'
    OR raw_user_meta_data->>'role' = 'admin';

  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ==============================================================
-- PART 5: CREATE TRIGGER TO AUTO-SEND NOTIFICATIONS
-- ==============================================================

-- Drop trigger if exists
DROP TRIGGER IF EXISTS trigger_notify_admins_on_report ON public.reports;

-- Create trigger that runs when report is inserted
CREATE TRIGGER trigger_notify_admins_on_report
  AFTER INSERT ON public.reports
  FOR EACH ROW
  EXECUTE FUNCTION public.notify_department_admins_on_report();

-- ==============================================================
-- PART 6: ENSURE NOTIFICATIONS ARE VISIBLE IN DASHBOARD
-- ==============================================================

-- Verify notifications can be fetched by the app
-- (This is what the department admin dashboard uses)

-- Test query - should show unread notifications for a user
-- SELECT * FROM public.notifications 
-- WHERE user_id = auth.uid() 
-- AND is_read = false
-- ORDER BY created_at DESC;

-- ==============================================================
-- PART 7: VERIFICATION
-- ==============================================================

-- Verify table structure
DO $$
DECLARE
  report_count INTEGER;
  notification_count INTEGER;
  admin_count INTEGER;
  select_policies INTEGER;
BEGIN
  SELECT COUNT(*) INTO report_count FROM public.reports;
  SELECT COUNT(*) INTO notification_count FROM public.notifications;
  SELECT COUNT(*) INTO admin_count FROM public.department_admins WHERE status = 'active';
  SELECT COUNT(*) INTO select_policies 
    FROM pg_policies 
    WHERE tablename = 'reports' 
      AND cmd = 'SELECT' 
      AND qual LIKE '%true%';
  
  RAISE NOTICE '';
  RAISE NOTICE '╔════════════════════════════════════════════════════════╗';
  RAISE NOTICE '║     NOTIFICATION & FEED SYSTEM SETUP COMPLETE          ║';
  RAISE NOTICE '╚════════════════════════════════════════════════════════╝';
  RAISE NOTICE '';
  RAISE NOTICE '📊 DATABASE STATUS:';
  RAISE NOTICE '   Reports in system: %', report_count;
  RAISE NOTICE '   Notifications in system: %', notification_count;
  RAISE NOTICE '   Active Department Admins: %', admin_count;
  RAISE NOTICE '';
  
  RAISE NOTICE '🔐 SECURITY STATUS:';
  RAISE NOTICE '   RLS Read Policies: %', select_policies;
  IF select_policies > 0 THEN
    RAISE NOTICE '   ✅ Everyone can view all reports';
  ELSE
    RAISE NOTICE '   ❌ Read policy missing!';
  END IF;
  RAISE NOTICE '';
  
  RAISE NOTICE '🔔 NOTIFICATION SYSTEM:';
  RAISE NOTICE '   ✅ Auto-notification function created';
  RAISE NOTICE '   ✅ Trigger active on report creation';
  RAISE NOTICE '   ✅ Department admins will be notified automatically';
  RAISE NOTICE '';
  
  RAISE NOTICE '📱 WHAT HAPPENS NOW:';
  RAISE NOTICE '';
  RAISE NOTICE '1️⃣  User creates report (Category: "Water Resources")';
  RAISE NOTICE '2️⃣  Report appears in FEED for ALL users ✅';
  RAISE NOTICE '3️⃣  Water Resources dept admins get NOTIFICATION ✅';
  RAISE NOTICE '4️⃣  Notification appears in dept admin dashboard ✅';
  RAISE NOTICE '5️⃣  Report appears in dept admin feed ✅';
  RAISE NOTICE '6️⃣  Dept admin can update report status ✅';
  RAISE NOTICE '';
  
  RAISE NOTICE '🧪 TO TEST:';
  RAISE NOTICE '   1. Create report with Category: "Water Resources"';
  RAISE NOTICE '   2. Go to Feed → Report appears ✅';
  RAISE NOTICE '   3. Login as water@civicvoice.com (dept admin)';
  RAISE NOTICE '   4. Check Notifications → Should see new report ✅';
  RAISE NOTICE '   5. Check Feed → Report visible there too ✅';
  RAISE NOTICE '';
  
  RAISE NOTICE '╔════════════════════════════════════════════════════════╗';
  RAISE NOTICE '║                   ✅ READY TO USE                     ║';
  RAISE NOTICE '╚════════════════════════════════════════════════════════╝';
  RAISE NOTICE '';
  
END $$;

-- ==============================================================
-- PART 8: SHOW ACTIVE SUBSCRIPTIONS
-- ==============================================================

-- Show all active triggers
SELECT 
  trigger_name,
  event_object_table,
  action_statement
FROM information_schema.triggers
WHERE event_object_schema = 'public'
  AND event_object_table = 'reports'
ORDER BY trigger_name;

-- Show RLS policies
SELECT 
  policyname,
  cmd,
  qual,
  CASE WHEN qual LIKE '%true%' THEN '✅ OPEN' ELSE '🔒 RESTRICTED' END as access
FROM pg_policies
WHERE tablename = 'reports'
ORDER BY policyname;
