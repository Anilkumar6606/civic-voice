-- Add reporter visibility fields for feed/report display control.
-- Run this in Supabase SQL Editor.

ALTER TABLE public.reports
ADD COLUMN IF NOT EXISTS user_email text;

ALTER TABLE public.reports
ADD COLUMN IF NOT EXISTS is_anonymous boolean NOT NULL DEFAULT false;

CREATE INDEX IF NOT EXISTS idx_reports_is_anonymous
ON public.reports (is_anonymous);
