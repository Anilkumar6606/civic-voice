-- ===================================================================
-- CIVIC VOICE DATABASE SCHEMA - COMPLETE SETUP
-- ===================================================================
-- This script creates all missing tables and columns for the social features
-- Run this in your Supabase SQL Editor

-- Enable Row Level Security on all tables
-- ===================================================================

-- 1. CREATE PROFILES TABLE (if not exists)
-- ===================================================================
CREATE TABLE IF NOT EXISTS public.profiles (
    id UUID REFERENCES auth.users(id) ON DELETE CASCADE PRIMARY KEY,
    email TEXT,
    full_name TEXT,
    avatar_url TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Enable RLS on profiles
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

-- Profiles policies
CREATE POLICY "Users can view all profiles" ON public.profiles
    FOR SELECT USING (true);

CREATE POLICY "Users can update their own profile" ON public.profiles
    FOR UPDATE USING (auth.uid() = id);

CREATE POLICY "Users can insert their own profile" ON public.profiles
    FOR INSERT WITH CHECK (auth.uid() = id);

-- ===================================================================
-- 2. CREATE LIKES TABLE
-- ===================================================================
CREATE TABLE IF NOT EXISTS public.likes (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
    report_id UUID REFERENCES public.reports(id) ON DELETE CASCADE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(user_id, report_id)
);

-- Enable RLS on likes
ALTER TABLE public.likes ENABLE ROW LEVEL SECURITY;

-- Likes policies
CREATE POLICY "Users can view all likes" ON public.likes
    FOR SELECT USING (true);

CREATE POLICY "Users can manage their own likes" ON public.likes
    FOR ALL USING (auth.uid() = user_id);

-- ===================================================================
-- 3. CREATE COMMENTS TABLE
-- ===================================================================
CREATE TABLE IF NOT EXISTS public.comments (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    report_id UUID REFERENCES public.reports(id) ON DELETE CASCADE NOT NULL,
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
    content TEXT NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    liked_by UUID[] DEFAULT '{}'
);

-- Add parent_comment_id column after table creation (for self-reference)
DO $$ 
BEGIN
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'comments' AND column_name = 'parent_comment_id') THEN
        ALTER TABLE public.comments ADD COLUMN parent_comment_id UUID REFERENCES public.comments(id) ON DELETE CASCADE;
    END IF;
END $$;

-- Enable RLS on comments
ALTER TABLE public.comments ENABLE ROW LEVEL SECURITY;

-- Comments policies
CREATE POLICY "Users can view all comments" ON public.comments
    FOR SELECT USING (true);

CREATE POLICY "Users can create comments" ON public.comments
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own comments" ON public.comments
    FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Users can delete their own comments" ON public.comments
    FOR DELETE USING (auth.uid() = user_id);

-- ===================================================================
-- 4. ADD MISSING COLUMNS TO REPORTS TABLE
-- ===================================================================
-- Add comments_count column if it doesn't exist
DO $$ 
BEGIN
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'reports' AND column_name = 'comments_count') THEN
        ALTER TABLE public.reports ADD COLUMN comments_count INTEGER DEFAULT 0;
    END IF;
END $$;

-- Add likes_count column if it doesn't exist
DO $$ 
BEGIN
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'reports' AND column_name = 'likes_count') THEN
        ALTER TABLE public.reports ADD COLUMN likes_count INTEGER DEFAULT 0;
    END IF;
END $$;

-- ===================================================================
-- 5. CREATE FUNCTIONS FOR AUTOMATIC COUNT UPDATES
-- ===================================================================

-- Function to update likes count
CREATE OR REPLACE FUNCTION update_likes_count()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        UPDATE public.reports 
        SET likes_count = (
            SELECT COUNT(*) FROM public.likes 
            WHERE report_id = NEW.report_id
        )
        WHERE id = NEW.report_id;
        RETURN NEW;
    ELSIF TG_OP = 'DELETE' THEN
        UPDATE public.reports 
        SET likes_count = (
            SELECT COUNT(*) FROM public.likes 
            WHERE report_id = OLD.report_id
        )
        WHERE id = OLD.report_id;
        RETURN OLD;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- Function to update comments count
CREATE OR REPLACE FUNCTION update_comments_count()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        UPDATE public.reports 
        SET comments_count = (
            SELECT COUNT(*) FROM public.comments 
            WHERE report_id = NEW.report_id
        )
        WHERE id = NEW.report_id;
        RETURN NEW;
    ELSIF TG_OP = 'DELETE' THEN
        UPDATE public.reports 
        SET comments_count = (
            SELECT COUNT(*) FROM public.comments 
            WHERE report_id = OLD.report_id
        )
        WHERE id = OLD.report_id;
        RETURN OLD;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- ===================================================================
-- 6. CREATE TRIGGERS
-- ===================================================================

-- Drop existing triggers if they exist
DROP TRIGGER IF EXISTS likes_count_trigger ON public.likes;
DROP TRIGGER IF EXISTS comments_count_trigger ON public.comments;

-- Create triggers for automatic count updates
CREATE TRIGGER likes_count_trigger
    AFTER INSERT OR DELETE ON public.likes
    FOR EACH ROW EXECUTE FUNCTION update_likes_count();

CREATE TRIGGER comments_count_trigger
    AFTER INSERT OR DELETE ON public.comments
    FOR EACH ROW EXECUTE FUNCTION update_comments_count();

-- ===================================================================
-- 7. CREATE INDEXES FOR PERFORMANCE
-- ===================================================================

-- Indexes for likes table
CREATE INDEX IF NOT EXISTS idx_likes_user_id ON public.likes(user_id);
CREATE INDEX IF NOT EXISTS idx_likes_report_id ON public.likes(report_id);
CREATE INDEX IF NOT EXISTS idx_likes_created_at ON public.likes(created_at);

-- Indexes for comments table
CREATE INDEX IF NOT EXISTS idx_comments_report_id ON public.comments(report_id);
CREATE INDEX IF NOT EXISTS idx_comments_user_id ON public.comments(user_id);
CREATE INDEX IF NOT EXISTS idx_comments_created_at ON public.comments(created_at);
CREATE INDEX IF NOT EXISTS idx_comments_parent_id ON public.comments(parent_comment_id);

-- ===================================================================
-- 8. ENABLE REAL-TIME SUBSCRIPTIONS
-- ===================================================================

-- Enable real-time for likes
ALTER PUBLICATION supabase_realtime ADD TABLE public.likes;

-- Enable real-time for comments
ALTER PUBLICATION supabase_realtime ADD TABLE public.comments;

-- Enable real-time for profiles
ALTER PUBLICATION supabase_realtime ADD TABLE public.profiles;

-- ===================================================================
-- 9. CREATE HELPER FUNCTIONS
-- ===================================================================

-- Function to get like count for a report
CREATE OR REPLACE FUNCTION get_like_count(report_uuid UUID)
RETURNS TABLE(
    report_id UUID,
    count BIGINT,
    is_liked_by_user BOOLEAN
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        report_uuid as report_id,
        COALESCE((SELECT COUNT(*) FROM public.likes WHERE report_id = report_uuid), 0) as count,
        COALESCE((SELECT EXISTS(SELECT 1 FROM public.likes WHERE report_id = report_uuid AND user_id = auth.uid())), false) as is_liked_by_user;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to toggle like
CREATE OR REPLACE FUNCTION toggle_like(report_uuid UUID)
RETURNS BOOLEAN AS $$
DECLARE
    user_uuid UUID := auth.uid();
    like_exists BOOLEAN;
BEGIN
    -- Check if like exists
    SELECT EXISTS(
        SELECT 1 FROM public.likes 
        WHERE report_id = report_uuid AND user_id = user_uuid
    ) INTO like_exists;
    
    IF like_exists THEN
        -- Remove like
        DELETE FROM public.likes 
        WHERE report_id = report_uuid AND user_id = user_uuid;
        RETURN FALSE;
    ELSE
        -- Add like
        INSERT INTO public.likes (report_id, user_id) 
        VALUES (report_uuid, user_uuid);
        RETURN TRUE;
    END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ===================================================================
-- 10. UPDATE EXISTING REPORTS COUNT COLUMNS
-- ===================================================================

-- Update existing reports with current counts
UPDATE public.reports SET 
    likes_count = COALESCE((
        SELECT COUNT(*) FROM public.likes 
        WHERE report_id = reports.id
    ), 0),
    comments_count = COALESCE((
        SELECT COUNT(*) FROM public.comments 
        WHERE report_id = reports.id
    ), 0);

-- ===================================================================
-- SCHEMA SETUP COMPLETE!
-- ===================================================================

-- Create a sample profile for testing (optional)
-- INSERT INTO public.profiles (id, email, full_name) 
-- SELECT id, email, COALESCE(raw_user_meta_data->>'full_name', email) 
-- FROM auth.users 
-- WHERE NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.users.id);

COMMIT;