-- COMPLETE EMERGENCY DATABASE FIX
-- Run this in your Supabase SQL Editor to ensure all emergency columns exist

-- Add all missing emergency-related columns to reports table
ALTER TABLE reports ADD COLUMN IF NOT EXISTS is_emergency BOOLEAN DEFAULT FALSE;
ALTER TABLE reports ADD COLUMN IF NOT EXISTS emergency_keywords TEXT[];
ALTER TABLE reports ADD COLUMN IF NOT EXISTS emergency_analysis JSONB;

-- Update any existing rows to have empty arrays instead of null
UPDATE reports 
SET emergency_keywords = ARRAY[]::TEXT[] 
WHERE emergency_keywords IS NULL;

-- Verify all emergency columns exist
SELECT column_name, data_type, is_nullable 
FROM information_schema.columns 
WHERE table_name = 'reports' 
AND column_name IN ('emergency_keywords', 'emergency_analysis', 'is_emergency')
ORDER BY column_name;