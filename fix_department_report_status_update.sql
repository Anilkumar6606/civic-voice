-- Fix department report status update permissions + provide RPC update path
-- Run this in Supabase SQL Editor.

ALTER TABLE IF EXISTS public.reports ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Department and admins can update reports" ON public.reports;
CREATE POLICY "Department and admins can update reports"
ON public.reports
FOR UPDATE
TO authenticated
USING (
  EXISTS (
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
  EXISTS (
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

CREATE OR REPLACE FUNCTION public.department_update_report_status(
  target_report_id uuid,
  new_status text,
  rejection_reason text DEFAULT NULL,
  reward_points integer DEFAULT NULL
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  actor_id uuid;
  is_department_admin boolean;
  is_platform_admin boolean;
  affected integer;
  target_user_id uuid;
  points_to_credit integer;
BEGIN
  actor_id := auth.uid();

  IF actor_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  SELECT EXISTS (
    SELECT 1
    FROM public.department_admins da
    WHERE da.user_id = actor_id
      AND da.status = 'active'
  ) INTO is_department_admin;

  SELECT EXISTS (
    SELECT 1
    FROM public.users u
    WHERE u.id = actor_id
      AND u.role IN ('admin', 'super_admin')
  ) INTO is_platform_admin;

  IF NOT is_department_admin AND NOT is_platform_admin THEN
    RAISE EXCEPTION 'Not authorized';
  END IF;

  SELECT user_id INTO target_user_id
  FROM public.reports
  WHERE id = target_report_id
  LIMIT 1;

  IF target_user_id IS NULL THEN
    RETURN false;
  END IF;

  points_to_credit := GREATEST(COALESCE(reward_points, 0), 0);

  UPDATE public.reports
  SET status = new_status,
      rejection_reason = CASE
        WHEN new_status = 'rejected' THEN COALESCE(department_update_report_status.rejection_reason, '')
        ELSE public.reports.rejection_reason
      END,
      updated_at = NOW()
  WHERE id = target_report_id;

  GET DIAGNOSTICS affected = ROW_COUNT;
  IF affected <= 0 THEN
    RETURN false;
  END IF;

  IF new_status = 'resolved' AND points_to_credit > 0 THEN
    UPDATE public.users
    SET reward_points = COALESCE(public.users.reward_points, 0) + points_to_credit,
        updated_at = NOW()
    WHERE id = target_user_id;

    BEGIN
      INSERT INTO public.profiles (id, reward_points, updated_at)
      VALUES (target_user_id, points_to_credit, NOW())
      ON CONFLICT (id)
      DO UPDATE SET
        reward_points = COALESCE(public.profiles.reward_points, 0) + EXCLUDED.reward_points,
        updated_at = NOW();
    EXCEPTION
      WHEN OTHERS THEN
        RAISE NOTICE 'Skipping profiles reward sync for %: %', target_user_id, SQLERRM;
    END;
  END IF;

  RETURN true;
END;
$$;

REVOKE ALL ON FUNCTION public.department_update_report_status(uuid, text, text, integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.department_update_report_status(uuid, text, text, integer) TO authenticated;
