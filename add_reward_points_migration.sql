-- Add reward_points column to profiles table
-- This migration adds the reward points system to track user achievements

-- Add reward_points column if it doesn't exist
DO $$ 
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'profiles' 
        AND column_name = 'reward_points'
    ) THEN
        ALTER TABLE profiles 
        ADD COLUMN reward_points INTEGER DEFAULT 0 NOT NULL;
        
        -- Add index for faster leaderboard queries
        CREATE INDEX idx_profiles_reward_points ON profiles(reward_points DESC);
        
        RAISE NOTICE 'reward_points column added to profiles table';
    ELSE
        RAISE NOTICE 'reward_points column already exists';
    END IF;
END $$;

-- Update existing profiles to have 0 points if null
UPDATE profiles SET reward_points = 0 WHERE reward_points IS NULL;

-- Add comment to the column
COMMENT ON COLUMN profiles.reward_points IS 'Total reward points earned by completing resolved reports';

-- Sample data: Award some points to existing users based on their resolved reports
-- This is optional and can be run separately if needed
/*
UPDATE profiles p
SET reward_points = (
    SELECT COUNT(*) * 250
    FROM reports r
    WHERE r.user_id = p.id 
    AND r.status = 'ReportStatus.resolved'
)
WHERE EXISTS (
    SELECT 1 FROM reports r 
    WHERE r.user_id = p.id 
    AND r.status = 'ReportStatus.resolved'
);
*/
