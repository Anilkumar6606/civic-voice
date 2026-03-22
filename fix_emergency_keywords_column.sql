-- Fix Emergency Keywords Column
-- Run this in your Supabase SQL Editor to add the missing emergency_keywords column

-- Add the missing emergency_keywords column to reports table
ALTER TABLE reports ADD COLUMN IF NOT EXISTS emergency_keywords TEXT[];

-- Update any existing emergency reports to have their keywords populated (optional)
-- This is safe to run even if there are no existing emergency reports
UPDATE reports 
SET emergency_keywords = ARRAY[]::TEXT[] 
WHERE emergency_keywords IS NULL;

-- Verify the column was added successfully
SELECT column_name, data_type, is_nullable 
FROM information_schema.columns 
WHERE table_name = 'reports' 
AND column_name IN ('emergency_keywords', 'emergency_analysis', 'is_emergency');