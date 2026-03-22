-- FIX RLS POLICIES ON REPORTS TABLE
-- ===================================

-- 1. Drop the restrictive INSERT policy
DROP POLICY IF EXISTS "Users can insert own reports" ON public.reports;

-- 2. Create a more permissive INSERT policy that allows any authenticated user
CREATE POLICY "Authenticated users can insert reports"
ON public.reports FOR INSERT
TO authenticated
WITH CHECK (auth.uid() IS NOT NULL);

-- 3. Verify policies
SELECT tablename, policyname, permissive, cmd FROM pg_policies
WHERE tablename = 'reports'
ORDER BY policyname;
