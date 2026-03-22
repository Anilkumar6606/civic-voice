-- Fix SOS resolve permissions for department admins and platform admins
-- Run this in Supabase SQL Editor.

ALTER TABLE IF EXISTS public.emergency_notifications ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Admins can update any emergency notification" ON public.emergency_notifications;
DROP POLICY IF EXISTS "Department and admins can update emergency notification" ON public.emergency_notifications;

CREATE POLICY "Department and admins can update emergency notification"
ON public.emergency_notifications
FOR UPDATE
TO authenticated
USING (
  auth.uid() = user_id
  OR EXISTS (
    SELECT 1
    FROM public.department_admins da
    WHERE da.user_id = auth.uid()
      AND da.status = 'active'
  )
  OR EXISTS (
    SELECT 1
    FROM public.users u
    WHERE u.id = auth.uid()
      AND u.role IN ('admin', 'super_admin')
  )
)
WITH CHECK (
  auth.uid() = user_id
  OR EXISTS (
    SELECT 1
    FROM public.department_admins da
    WHERE da.user_id = auth.uid()
      AND da.status = 'active'
  )
  OR EXISTS (
    SELECT 1
    FROM public.users u
    WHERE u.id = auth.uid()
      AND u.role IN ('admin', 'super_admin')
  )
);

-- Optional verification query (expect true for a department admin account)
-- SELECT EXISTS (
--   SELECT 1 FROM public.department_admins
--   WHERE user_id = auth.uid() AND status = 'active'
-- ) AS is_active_department_admin;
