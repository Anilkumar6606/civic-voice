-- ===================================================================
-- DIAGNOSTIC: DETECT AND FIX REPORTS FEED ISSUES
-- ===================================================================
-- This script DETECTS the specific issue and applies targeted fix
-- Run this to understand exactly what's wrong
-- ===================================================================

-- ==============================================================
-- SECTION 1: DIAGNOSE THE PROBLEM
-- ==============================================================

DO $$
DECLARE
  total_reports INTEGER;
  select_policies INTEGER;
  rls_enabled BOOLEAN;
  anyone_view_policy BOOLEAN;
BEGIN
  -- Count reports in system
  SELECT COUNT(*) INTO total_reports FROM public.reports;
  
  -- Count SELECT policies that allow all reads
  SELECT COUNT(*) INTO select_policies 
  FROM pg_policies 
  WHERE tablename = 'reports' 
    AND cmd = 'SELECT' 
    AND qual LIKE '%true%';
  
  -- Check if RLS is enabled
  SELECT relrowsecurity INTO rls_enabled 
  FROM pg_class 
  WHERE relname = 'reports';
  
  -- Check specifically for "Anyone can view" policy
  SELECT COUNT(*) > 0 INTO anyone_view_policy
  FROM pg_policies
  WHERE tablename = 'reports' 
    AND policyname ILIKE '%anyone%view%';
  
  RAISE NOTICE '';
  RAISE NOTICE '╔════════════════════════════════════════════════════════╗';
  RAISE NOTICE '║        REPORTS FEED DIAGNOSTIC REPORT                  ║';
  RAISE NOTICE '╚════════════════════════════════════════════════════════╝';
  RAISE NOTICE '';
  
  -- Report 1: Is the table populated?
  RAISE NOTICE '📊 DATA CHECK:';
  RAISE NOTICE '   Reports in database: %', total_reports;
  IF total_reports > 0 THEN
    RAISE NOTICE '   ✅ Reports exist in database';
  ELSIF total_reports = 0 THEN
    RAISE NOTICE '   ⚠️  No reports yet - users must create them first';
  END IF;
  RAISE NOTICE '';
  
  -- Report 2: Is RLS enabled?
  RAISE NOTICE '🔒 RLS STATUS:';
  RAISE NOTICE '   RLS Enabled: %', rls_enabled;
  IF rls_enabled THEN
    RAISE NOTICE '   ✅ RLS is enabled';
  ELSE
    RAISE NOTICE '   ❌ RLS is DISABLED - query can see all data';
  END IF;
  RAISE NOTICE '';
  
  -- Report 3: Do we have READ policies?
  RAISE NOTICE '📋 READ POLICIES:';
  RAISE NOTICE '   Policies allowing public reads: %', select_policies;
  RAISE NOTICE '   "Anyone can view" policy exists: %', anyone_view_policy;
  IF select_policies > 0 THEN
    RAISE NOTICE '   ✅ Read access is allowed';
  ELSE
    RAISE NOTICE '   ❌ NO READ POLICIES - Users cannot see any reports!';
  END IF;
  RAISE NOTICE '';
  
  -- DIAGNOSIS
  RAISE NOTICE '╔════════════════════════════════════════════════════════╗';
  RAISE NOTICE '║                    DIAGNOSIS                          ║';
  RAISE NOTICE '╚════════════════════════════════════════════════════════╝';
  RAISE NOTICE '';
  
  IF NOT rls_enabled THEN
    RAISE NOTICE '⚠️  ISSUE #1: RLS IS DISABLED';
    RAISE NOTICE '   → Feed works, but no security. This is risky!';
    RAISE NOTICE '   → FIX: Enable RLS and create proper policies';
    RAISE NOTICE '';
  END IF;
  
  IF rls_enabled AND select_policies = 0 THEN
    RAISE NOTICE '❌ ISSUE #2: RLS IS TOO RESTRICTIVE (MAIN CAUSE)';
    RAISE NOTICE '   → RLS is enabled but NO read policy exists';
    RAISE NOTICE '   → Users CANNOT read ANY reports';
    RAISE NOTICE '   → Feed shows "No reports found"';
    RAISE NOTICE '   → FIX: Create "Anyone can view reports" policy';
    RAISE NOTICE '';
  END IF;
  
  IF rls_enabled AND select_policies > 0 AND total_reports = 0 THEN
    RAISE NOTICE '⚠️  ISSUE #3: SETUP IS CORRECT, NO DATA YET';
    RAISE NOTICE '   → RLS policies are fine';
    RAISE NOTICE '   → Read permissions are set';
    RAISE NOTICE '   → Reports table is empty';
    RAISE NOTICE '   → FIX: Create a report through the app';
    RAISE NOTICE '';
  END IF;
  
  IF rls_enabled AND select_policies > 0 AND total_reports > 0 THEN
    RAISE NOTICE '✅ EVERYTHING LOOKS CORRECT!';
    RAISE NOTICE '   → RLS is enabled';
    RAISE NOTICE '   → Read policy exists';
    RAISE NOTICE '   → Reports exist';
    RAISE NOTICE '   → Feed SHOULD work';
    RAISE NOTICE '   → If still broken, issue is app-side (stream issue)';
    RAISE NOTICE '';
  END IF;
  
  RAISE NOTICE '╔════════════════════════════════════════════════════════╗';
  RAISE NOTICE '║                 RECOMMENDED ACTION                     ║';
  RAISE NOTICE '╚════════════════════════════════════════════════════════╝';
  RAISE NOTICE '';
  RAISE NOTICE '→ Run: FIX_REPORTS_FEED.sql (comprehensive fix)';
  RAISE NOTICE '→ Then test report creation and feed display';
  RAISE NOTICE '';
  
END $$;

-- ==============================================================
-- SECTION 2: SHOW CURRENT POLICIES
-- ==============================================================

RAISE NOTICE '';
RAISE NOTICE '📋 CURRENT RLS POLICIES ON REPORTS TABLE:';
RAISE NOTICE '';

SELECT 
  ROW_NUMBER() OVER() as "#",
  policyname as "Policy Name",
  cmd as "Operation",
  CASE 
    WHEN qual LIKE '%true%' THEN '✅ PUBLIC'
    WHEN qual IS NULL THEN '✅ OPEN'
    WHEN qual LIKE '%auth.uid()%' THEN '🔐 AUTHENTICATED'
    ELSE '🔒 RESTRICTIVE'
  END as "Type",
  qual as "Condition"
FROM pg_policies
WHERE tablename = 'reports'
ORDER BY cmd, policyname;

-- ==============================================================
-- SECTION 3: SHOW RECENT REPORTS
-- ==============================================================

RAISE NOTICE '';
RAISE NOTICE '📄 RECENT REPORTS IN DATABASE:';
RAISE NOTICE '';

SELECT 
  id::text,
  title,
  category,
  status,
  to_char(created_at, 'YYYY-MM-DD HH24:MI') as created
FROM public.reports
ORDER BY created_at DESC
LIMIT 5;

-- Show count
SELECT 'Total: ' || COUNT(*) FROM public.reports;

-- ==============================================================
-- SECTION 4: SAMPLE QUERY (What the app runs)
-- ==============================================================

RAISE NOTICE '';
RAISE NOTICE '🔍 TEST QUERY (What app uses):';
RAISE NOTICE '';

-- This is the exact query the Flutter app runs
-- If this returns 0 rows, feed will be empty
SELECT 
  COUNT(*) as expected_feed_count
FROM public.reports
ORDER BY created_at DESC
LIMIT 50;

-- ==============================================================
-- SECTION 5: QUICK AUTO-FIX
-- ==============================================================

DO $$
DECLARE
  missing_policy_count INTEGER;
BEGIN
  SELECT COUNT(*) INTO missing_policy_count
  FROM pg_policies
  WHERE tablename = 'reports'
    AND cmd = 'SELECT'
    AND qual LIKE '%true%';
  
  IF missing_policy_count = 0 THEN
    RAISE NOTICE '';
    RAISE NOTICE '⚠️  APPLYING AUTO-FIX:';
    RAISE NOTICE 'Creating "Anyone can view all reports" policy...';
    RAISE NOTICE '';
    
    -- Drop old restrictive policies
    DROP POLICY IF EXISTS "Users can view all reports" ON public.reports;
    DROP POLICY IF EXISTS "Users can view own reports" ON public.reports;
    
    -- Create permissive read policy
    CREATE POLICY "Anyone can view all reports"
      ON public.reports
      FOR SELECT
      USING (true);
    
    RAISE NOTICE '✅ Policy created successfully!';
    RAISE NOTICE '';
  ELSE
    RAISE NOTICE '✅ Read policy already exists - no changes needed';
  END IF;
END $$;

-- ==============================================================
-- FINAL STATUS
-- ==============================================================

RAISE NOTICE '';
RAISE NOTICE '════════════════════════════════════════════════════════';
RAISE NOTICE '✅ DIAGNOSTIC COMPLETE';
RAISE NOTICE '════════════════════════════════════════════════════════';
RAISE NOTICE '';
RAISE NOTICE 'NEXT STEPS:';
RAISE NOTICE '1. Review the diagnostic output above';
RAISE NOTICE '2. If issue #2 (RLS too restrictive), auto-fix already applied';
RAISE NOTICE '3. Test the app:';
RAISE NOTICE '   - Create a report';
RAISE NOTICE '   - Go to feed';
RAISE NOTICE '   - Report should appear ✅';
RAISE NOTICE '';
RAISE NOTICE 'If reports STILL don''t appear:';
RAISE NOTICE '- Check app logs (F12 → Console)';
RAISE NOTICE '- Verify you''re logged in';
RAISE NOTICE '- Try pull-down refresh on feed';
RAISE NOTICE '- Restart the app';
RAISE NOTICE '';
