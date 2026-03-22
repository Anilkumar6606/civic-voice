-- Add missing report columns used by department workflow and visibility features.
-- Run in Supabase SQL Editor.

ALTER TABLE public.reports
ADD COLUMN IF NOT EXISTS department text;

ALTER TABLE public.reports
ADD COLUMN IF NOT EXISTS assigned_department text;

ALTER TABLE public.reports
ADD COLUMN IF NOT EXISTS assigned_to text;

ALTER TABLE public.reports
ADD COLUMN IF NOT EXISTS user_name text;

ALTER TABLE public.reports
ADD COLUMN IF NOT EXISTS user_email text;

ALTER TABLE public.reports
ADD COLUMN IF NOT EXISTS is_anonymous boolean NOT NULL DEFAULT false;

ALTER TABLE public.reports
ADD COLUMN IF NOT EXISTS address text;

ALTER TABLE public.reports
ADD COLUMN IF NOT EXISTS image_urls text[];

ALTER TABLE public.reports
ADD COLUMN IF NOT EXISTS location jsonb;

ALTER TABLE public.reports
ADD COLUMN IF NOT EXISTS latitude double precision;

ALTER TABLE public.reports
ADD COLUMN IF NOT EXISTS longitude double precision;

CREATE INDEX IF NOT EXISTS idx_reports_department
ON public.reports (department);

CREATE INDEX IF NOT EXISTS idx_reports_assigned_department
ON public.reports (assigned_department);

CREATE INDEX IF NOT EXISTS idx_reports_created_at
ON public.reports (created_at DESC);
