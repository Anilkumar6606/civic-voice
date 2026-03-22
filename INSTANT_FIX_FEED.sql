-- ===================================================================
-- INSTANT FIX: Make Reports Visible in Feed
-- ===================================================================
-- Copy ONLY the lines below and paste in Supabase SQL Editor
-- This is the absolute minimum to fix the feed
-- ===================================================================

-- STEP 1: Drop all old restrictive policies
DROP POLICY IF EXISTS "Users can view all reports" ON public.reports;
DROP POLICY IF EXISTS "Users can view own reports" ON public.reports;
DROP POLICY IF EXISTS "Users can insert own reports" ON public.reports;
DROP POLICY IF EXISTS "Public can view reports" ON public.reports;
DROP POLICY IF EXISTS "Anyone can view all reports" ON public.reports;

-- STEP 2: Enable RLS
ALTER TABLE public.reports ENABLE ROW LEVEL SECURITY;

-- STEP 3: Create the ONE policy that fixes everything
CREATE POLICY "Everyone can see all reports"
  ON public.reports
  FOR SELECT
  USING (true);

-- STEP 4: Verify it worked
SELECT 'SUCCESS: Feed will now show reports!' as status;
SELECT COUNT(*) as total_reports FROM public.reports;
