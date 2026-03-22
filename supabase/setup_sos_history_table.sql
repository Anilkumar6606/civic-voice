-- SOS History Table Schema
-- Run this SQL in your Supabase dashboard to enable SOS alert history tracking
-- Navigate to: Supabase Dashboard > Your Project > SQL Editor > New Query
-- Copy and paste this entire script, then click "Run"

-- Create sos_history table if it doesn't exist
CREATE TABLE IF NOT EXISTS sos_history (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  user_name VARCHAR(255) NOT NULL,
  user_phone VARCHAR(20),
  message TEXT NOT NULL,
  recipients VARCHAR(255),
  location_url TEXT,
  timestamp VARCHAR(100),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create index on user_id for faster queries
CREATE INDEX IF NOT EXISTS idx_sos_history_user_id 
ON sos_history(user_id);

-- Create index on created_at for sorting
CREATE INDEX IF NOT EXISTS idx_sos_history_created_at 
ON sos_history(created_at DESC);

-- Enable Row Level Security (RLS)
ALTER TABLE sos_history ENABLE ROW LEVEL SECURITY;

-- Create RLS policy: Users can only see their own SOS history
CREATE POLICY "Users can view own SOS history" ON sos_history
  FOR SELECT
  USING (auth.uid() = user_id);

-- Create RLS policy: Users can only insert their own SOS records
CREATE POLICY "Users can insert own SOS records" ON sos_history
  FOR INSERT
  WITH CHECK (auth.uid() = user_id);

-- Create RLS policy: Users can only delete their own SOS records
CREATE POLICY "Users can delete own SOS records" ON sos_history
  FOR DELETE
  USING (auth.uid() = user_id);

-- Grant permissions
GRANT SELECT, INSERT, DELETE ON sos_history TO authenticated;

-- Add helpful comment to table
COMMENT ON TABLE sos_history IS 'Stores all SOS emergency alert history with emergency contact information and timestamps';

-- Confirm table creation
SELECT 'SOS History table setup complete!' AS setup_status;
