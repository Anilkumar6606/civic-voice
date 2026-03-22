-- ===================================================================
-- CIVIC VOICE - COMPLETE DATABASE SETUP
-- ===================================================================
-- Run this script in Supabase SQL Editor to set up all required tables
-- This fixes the leaderboard error and ensures all features work
-- ===================================================================

-- Enable UUID extension if not already enabled
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ===================================================================
-- 1. PROFILES TABLE (for user profiles and reward points)
-- ===================================================================

CREATE TABLE IF NOT EXISTS public.profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name TEXT,
  email TEXT,
  phone_number TEXT,
  address TEXT,
  reward_points INTEGER DEFAULT 0 NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Create index for faster leaderboard queries
CREATE INDEX IF NOT EXISTS idx_profiles_reward_points 
ON public.profiles(reward_points DESC);

-- Add comment
COMMENT ON TABLE public.profiles IS 'User profiles with reward points for gamification';
COMMENT ON COLUMN public.profiles.reward_points IS 'Total points earned from completed reports';

-- ===================================================================
-- 2. ROW LEVEL SECURITY FOR PROFILES
-- ===================================================================

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

-- Drop existing policies if they exist
DROP POLICY IF EXISTS "Public profiles are viewable by everyone" ON public.profiles;
DROP POLICY IF EXISTS "Users can update own profile" ON public.profiles;
DROP POLICY IF EXISTS "Users can insert own profile" ON public.profiles;

-- Policy: Users can read all profiles (for leaderboard)
CREATE POLICY "Public profiles are viewable by everyone"
ON public.profiles FOR SELECT
USING (true);

-- Policy: Users can update their own profile
CREATE POLICY "Users can update own profile"
ON public.profiles FOR UPDATE
USING (auth.uid() = id);

-- Policy: Users can insert their own profile
CREATE POLICY "Users can insert own profile"
ON public.profiles FOR INSERT
WITH CHECK (auth.uid() = id);

-- ===================================================================
-- 3. DEPARTMENT ADMINS TABLE
-- ===================================================================

CREATE TABLE IF NOT EXISTS public.department_admins (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  email TEXT NOT NULL UNIQUE,
  full_name TEXT,
  department TEXT NOT NULL,
  status TEXT DEFAULT 'pending' CHECK (status IN ('pending', 'active', 'inactive')),
  created_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(user_id, department)
);

-- Create indexes
CREATE INDEX IF NOT EXISTS idx_department_admins_department ON public.department_admins(department);
CREATE INDEX IF NOT EXISTS idx_department_admins_status ON public.department_admins(status);
CREATE INDEX IF NOT EXISTS idx_department_admins_user_id ON public.department_admins(user_id);

-- Add comment
COMMENT ON TABLE public.department_admins IS 'Department administrators who can manage reports';

-- ===================================================================
-- 4. ROW LEVEL SECURITY FOR DEPARTMENT ADMINS
-- ===================================================================

ALTER TABLE public.department_admins ENABLE ROW LEVEL SECURITY;

-- Drop existing policies if they exist
DROP POLICY IF EXISTS "Department admins can view all admins" ON public.department_admins;
DROP POLICY IF EXISTS "Super admins can manage department admins" ON public.department_admins;

-- Policy: Active admins can view all department admins
CREATE POLICY "Department admins can view all admins"
ON public.department_admins FOR SELECT
USING (
  auth.uid() = user_id 
  OR EXISTS (
    SELECT 1 FROM public.department_admins 
    WHERE user_id = auth.uid() AND status = 'active'
  )
);

-- Policy: Allow inserts for new admin registrations
CREATE POLICY "Allow admin registration"
ON public.department_admins FOR INSERT
WITH CHECK (auth.uid() = user_id);

-- ===================================================================
-- 5. REPORTS TABLE RLS (Ensure users can view their own reports)
-- ===================================================================

-- Only add if reports table exists
DO $$ 
BEGIN
  IF EXISTS (SELECT FROM pg_tables WHERE schemaname = 'public' AND tablename = 'reports') THEN
    -- Enable RLS
    ALTER TABLE public.reports ENABLE ROW LEVEL SECURITY;
    
    -- Drop conflicting policies if they exist
    DROP POLICY IF EXISTS "Users can view own reports" ON public.reports;
    DROP POLICY IF EXISTS "Users can insert own reports" ON public.reports;
    DROP POLICY IF EXISTS "Users can view all reports" ON public.reports;
    DROP POLICY IF EXISTS "Department admins can view assigned reports" ON public.reports;
    
    -- Policy: Users can view all reports (for feed)
    CREATE POLICY "Users can view all reports"
    ON public.reports FOR SELECT
    USING (auth.uid() IS NOT NULL);
    
    -- Policy: Users can insert their own reports
    CREATE POLICY "Users can insert own reports"
    ON public.reports FOR INSERT
    WITH CHECK (auth.uid() = user_id);
    
    -- Policy: Department admins can update only reports in their own department
    -- Enforces: reports.category == department_admins.department (case/spacing-insensitive)
    CREATE POLICY "Department admins can update reports"
    ON public.reports FOR UPDATE
    USING (
      EXISTS (
        SELECT 1
        FROM public.department_admins da
        WHERE da.user_id = auth.uid()
          AND da.status = 'active'
          AND lower(trim(da.department)) = lower(trim(public.reports.category))
      )
    )
    WITH CHECK (
      EXISTS (
        SELECT 1
        FROM public.department_admins da
        WHERE da.user_id = auth.uid()
          AND da.status = 'active'
          AND lower(trim(da.department)) = lower(trim(public.reports.category))
      )
    );
    
    RAISE NOTICE 'Reports table RLS policies updated successfully';
  ELSE
    RAISE NOTICE 'Reports table does not exist yet - skipping RLS setup';
  END IF;
END $$;

-- ===================================================================
-- 6. NOTIFICATIONS TABLE (if not exists)
-- ===================================================================

CREATE TABLE IF NOT EXISTS public.notifications (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  message TEXT NOT NULL,
  type TEXT DEFAULT 'info' CHECK (type IN ('info', 'success', 'warning', 'error', 'reward')),
  is_read BOOLEAN DEFAULT FALSE,
  metadata JSONB DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Create indexes
CREATE INDEX IF NOT EXISTS idx_notifications_user_id ON public.notifications(user_id);
CREATE INDEX IF NOT EXISTS idx_notifications_created_at ON public.notifications(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_notifications_is_read ON public.notifications(is_read);

-- Add comment
COMMENT ON TABLE public.notifications IS 'User notifications for report updates and rewards';

-- ===================================================================
-- 7. ROW LEVEL SECURITY FOR NOTIFICATIONS
-- ===================================================================

ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;

-- Drop existing policies if they exist
DROP POLICY IF EXISTS "Users can view own notifications" ON public.notifications;
DROP POLICY IF EXISTS "System can create notifications" ON public.notifications;
DROP POLICY IF EXISTS "Users can update own notifications" ON public.notifications;

-- Policy: Users can view their own notifications
CREATE POLICY "Users can view own notifications"
ON public.notifications FOR SELECT
USING (auth.uid() = user_id);

-- Policy: Allow system to create notifications (authenticated users can create)
CREATE POLICY "System can create notifications"
ON public.notifications FOR INSERT
WITH CHECK (auth.uid() IS NOT NULL);

-- Policy: Users can update their own notifications (e.g., mark as read)
CREATE POLICY "Users can update own notifications"
ON public.notifications FOR UPDATE
USING (auth.uid() = user_id);

-- ===================================================================
-- 8. SYNC EXISTING USERS TO PROFILES TABLE
-- ===================================================================

-- Create profiles for existing auth users who don't have one
INSERT INTO public.profiles (id, email, full_name, reward_points, created_at, updated_at)
SELECT 
  au.id,
  au.email,
  COALESCE(au.raw_user_meta_data->>'full_name', au.raw_user_meta_data->>'display_name', 'User'),
  0, -- Starting points
  au.created_at,
  NOW()
FROM auth.users au
WHERE NOT EXISTS (
  SELECT 1 FROM public.profiles p WHERE p.id = au.id
)
ON CONFLICT (id) DO NOTHING;

-- ===================================================================
-- 9. CREATE FUNCTION TO AUTO-CREATE PROFILE ON USER SIGNUP
-- ===================================================================

-- Drop function if exists
DROP FUNCTION IF EXISTS public.handle_new_user() CASCADE;

-- Create function to automatically create profile when user signs up
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (id, email, full_name, reward_points)
  VALUES (
    NEW.id,
    NEW.email,
    COALESCE(NEW.raw_user_meta_data->>'full_name', NEW.raw_user_meta_data->>'display_name', 'User'),
    0
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Drop trigger if exists
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;

-- Create trigger to run function on new user creation
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- ===================================================================
-- 10. VERIFICATION QUERIES
-- ===================================================================

-- Check that all tables exist
DO $$
DECLARE
  profile_count INTEGER;
  admin_count INTEGER;
  notification_count INTEGER;
BEGIN
  SELECT COUNT(*) INTO profile_count FROM public.profiles;
  SELECT COUNT(*) INTO admin_count FROM public.department_admins;
  SELECT COUNT(*) INTO notification_count FROM public.notifications;
  
  RAISE NOTICE '✅ Setup Complete!';
  RAISE NOTICE '📊 Profiles: % rows', profile_count;
  RAISE NOTICE '👤 Department Admins: % rows', admin_count;
  RAISE NOTICE '🔔 Notifications: % rows', notification_count;
  RAISE NOTICE '';
  RAISE NOTICE '🎉 Database is ready! You can now:';
  RAISE NOTICE '   1. View the leaderboard without errors';
  RAISE NOTICE '   2. Earn and track reward points';
  RAISE NOTICE '   3. Manage department admin access';
  RAISE NOTICE '   4. Receive notifications for report updates';
END $$;

-- ===================================================================
-- 11. SAMPLE DATA (Optional - Uncomment to add test admin)
-- ===================================================================

-- EXAMPLE: Add a department admin
-- Replace 'admin@example.com' with actual admin email
-- The user must first sign up through the app, then run this:

/*
INSERT INTO public.department_admins (user_id, email, full_name, department, status)
SELECT 
  id,
  email,
  COALESCE(raw_user_meta_data->>'full_name', 'Admin'),
  'Law & Order', -- Choose department
  'active'
FROM auth.users
WHERE email = 'admin@example.com' -- Replace with actual admin email
ON CONFLICT (email) DO UPDATE
SET status = 'active';

-- Also set role in user metadata
UPDATE auth.users
SET raw_user_meta_data = raw_user_meta_data || '{"role": "department_admin"}'::jsonb
WHERE email = 'admin@example.com';
*/

-- ===================================================================
-- END OF SETUP
-- ===================================================================

RAISE NOTICE '========================';
RAISE NOTICE 'SETUP COMPLETE! ✅';
RAISE NOTICE 'Refresh your app and test the leaderboard.';
RAISE NOTICE '========================';
