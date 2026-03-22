-- Secure reward points RPC for department/admin awarding
-- Run this in Supabase SQL Editor.

CREATE OR REPLACE FUNCTION public.award_reward_points(
  target_user_id uuid,
  points_to_add integer
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  actor_id uuid;
  actor_is_department_admin boolean;
  actor_is_platform_admin boolean;
BEGIN
  actor_id := auth.uid();

  IF actor_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  IF points_to_add IS NULL OR points_to_add < 0 THEN
    RAISE EXCEPTION 'Invalid points value';
  END IF;

  SELECT EXISTS (
    SELECT 1
    FROM public.department_admins da
    WHERE da.user_id = actor_id
      AND da.status = 'active'
  ) INTO actor_is_department_admin;

  SELECT EXISTS (
    SELECT 1
    FROM public.users u
    WHERE u.id = actor_id
      AND u.role IN ('admin', 'super_admin')
  ) INTO actor_is_platform_admin;

  IF NOT actor_is_department_admin AND NOT actor_is_platform_admin THEN
    RAISE EXCEPTION 'Not authorized to award points';
  END IF;

  -- Keep users and profiles in sync.
  UPDATE public.users
  SET reward_points = COALESCE(public.users.reward_points, 0) + points_to_add,
      updated_at = NOW()
  WHERE id = target_user_id;

  BEGIN
    INSERT INTO public.profiles (id, reward_points, updated_at)
    VALUES (target_user_id, points_to_add, NOW())
    ON CONFLICT (id)
    DO UPDATE SET
      reward_points = COALESCE(public.profiles.reward_points, 0) + EXCLUDED.reward_points,
      updated_at = NOW();
  EXCEPTION
    WHEN OTHERS THEN
      RAISE NOTICE 'Skipping profiles reward sync for %: %', target_user_id, SQLERRM;
  END;
END;
$$;

REVOKE ALL ON FUNCTION public.award_reward_points(uuid, integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.award_reward_points(uuid, integer) TO authenticated;
