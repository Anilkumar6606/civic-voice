-- Quick verification for department report + notification visibility
-- Run in Supabase SQL Editor

-- 1) Department admins currently active
SELECT
  email,
  department,
  status,
  user_id
FROM public.department_admins
WHERE status = 'active'
ORDER BY department;

-- 2) Report counts by routed department fields
SELECT
  COALESCE(
    NULLIF(trim(COALESCE(department::text, '')), ''),
    NULLIF(trim(COALESCE(assigned_department::text, '')), ''),
    NULLIF(trim(COALESCE(assigned_to::text, '')), ''),
    'UNMAPPED'
  ) AS routed_department,
  COUNT(*) AS total_reports,
  COUNT(*) FILTER (WHERE lower(status::text) IN ('pending', 'reportstatus.submitted')) AS pending_reports,
  COUNT(*) FILTER (WHERE lower(status::text) IN ('in_progress', 'reportstatus.inprogress')) AS in_progress_reports,
  COUNT(*) FILTER (WHERE lower(status::text) IN ('resolved', 'reportstatus.resolved')) AS resolved_reports
FROM public.reports
GROUP BY 1
ORDER BY total_reports DESC;

-- 3) Notification counts by department metadata for last 7 days
SELECT
  COALESCE(metadata->>'department', 'NO_METADATA_DEPARTMENT') AS metadata_department,
  COUNT(*) AS notifications_last_7d
FROM public.notifications
WHERE created_at >= NOW() - INTERVAL '7 days'
GROUP BY 1
ORDER BY notifications_last_7d DESC;

-- 4) Electricity department sanity check
SELECT
  da.email AS dept_admin_email,
  da.user_id,
  da.department,
  (
    SELECT COUNT(*)
    FROM public.notifications n
    WHERE n.user_id = da.user_id
      AND COALESCE(n.metadata->>'department', '') ILIKE '%electric%'
      AND n.created_at >= NOW() - INTERVAL '7 days'
  ) AS electricity_notifications_last_7d,
  (
    SELECT COUNT(*)
    FROM public.reports r
    WHERE COALESCE(
            r.department::text,
            r.assigned_department::text,
            r.assigned_to::text,
            ''
          ) ILIKE '%electric%'
      AND r.created_at >= NOW() - INTERVAL '30 days'
  ) AS electricity_reports_last_30d
FROM public.department_admins da
WHERE da.status = 'active'
  AND da.department ILIKE '%electric%';

-- 5) SOS table availability + count (safe)
DO $$
DECLARE
  has_table BOOLEAN;
  sos_count BIGINT;
BEGIN
  SELECT to_regclass('public.emergency_notifications') IS NOT NULL INTO has_table;
  IF has_table THEN
    EXECUTE 'SELECT COUNT(*) FROM public.emergency_notifications WHERE is_resolved = false' INTO sos_count;
    RAISE NOTICE 'Active SOS alerts: %', sos_count;
  ELSE
    RAISE NOTICE 'Table public.emergency_notifications does not exist';
  END IF;
END $$;
