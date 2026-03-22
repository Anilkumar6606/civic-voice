-- =====================================================
-- CIVIC VOICE SUPABASE DATABASE SCHEMA (CLEAN INSTALL)
-- =====================================================
-- This version safely handles existing policies and tables

-- Enable necessary extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- =====================================================
-- DROP ALL EXISTING POLICIES FIRST
-- =====================================================

-- Drop all existing policies to avoid conflicts
DO $$ 
BEGIN
    -- Users policies
    DROP POLICY IF EXISTS "Users can read their own profile" ON public.users;
    DROP POLICY IF EXISTS "Users can update their own profile" ON public.users;
    DROP POLICY IF EXISTS "Users can be created during registration" ON public.users;
    DROP POLICY IF EXISTS "Admins can read all users" ON public.users;
    
    -- Super admins policies
    DROP POLICY IF EXISTS "Super admins can read super admin data" ON public.super_admins;
    DROP POLICY IF EXISTS "Super admins can be created" ON public.super_admins;
    
    -- Admin requests policies
    DROP POLICY IF EXISTS "Users can read their own requests" ON public.admin_requests;
    DROP POLICY IF EXISTS "Users can create admin requests" ON public.admin_requests;
    DROP POLICY IF EXISTS "Allow reading admin requests" ON public.admin_requests;
    DROP POLICY IF EXISTS "Allow updating admin requests" ON public.admin_requests;
    DROP POLICY IF EXISTS "Super admins can read all requests" ON public.admin_requests;
    DROP POLICY IF EXISTS "Super admins can update requests" ON public.admin_requests;
    
    -- Department admins policies
    DROP POLICY IF EXISTS "Department admins can read their own data" ON public.department_admins;
    DROP POLICY IF EXISTS "Allow department admin creation" ON public.department_admins;
    DROP POLICY IF EXISTS "Super admins can manage department admins" ON public.department_admins;
    
    -- Reports policies
    DROP POLICY IF EXISTS "Anyone can read reports" ON public.reports;
    DROP POLICY IF EXISTS "Authenticated users can create reports" ON public.reports;
    DROP POLICY IF EXISTS "Users can update their own reports" ON public.reports;
    DROP POLICY IF EXISTS "Admins can update any report" ON public.reports;
    
    -- Comments policies
    DROP POLICY IF EXISTS "Anyone can read comments" ON public.comments;
    DROP POLICY IF EXISTS "Authenticated users can create comments" ON public.comments;
    DROP POLICY IF EXISTS "Users can update their own comments" ON public.comments;
    
    -- Notifications policies
    DROP POLICY IF EXISTS "Users can read their own notifications" ON public.notifications;
    DROP POLICY IF EXISTS "Users can update their own notifications" ON public.notifications;
    DROP POLICY IF EXISTS "System can create notifications" ON public.notifications;
    
    -- Categories policies
    DROP POLICY IF EXISTS "Anyone can read categories" ON public.categories;
    DROP POLICY IF EXISTS "Admins can manage categories" ON public.categories;
    
EXCEPTION WHEN OTHERS THEN
    NULL; -- Ignore errors if policies don't exist
END $$;

-- =====================================================
-- CREATE TABLES (IF NOT EXISTS)
-- =====================================================

CREATE TABLE IF NOT EXISTS public.users (
    id UUID REFERENCES auth.users(id) ON DELETE CASCADE PRIMARY KEY,
    email TEXT NOT NULL UNIQUE,
    display_name TEXT,
    role TEXT DEFAULT 'user' CHECK (role IN ('user', 'department_admin', 'super_admin')),
    created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
    last_login TIMESTAMPTZ,
    is_banned BOOLEAN DEFAULT FALSE,
    avatar_url TEXT,
    phone_number TEXT
);

CREATE TABLE IF NOT EXISTS public.super_admins (
    id UUID REFERENCES public.users(id) ON DELETE CASCADE PRIMARY KEY,
    email TEXT NOT NULL,
    name TEXT NOT NULL,
    status TEXT DEFAULT 'active' CHECK (status IN ('active', 'inactive')),
    created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.admin_requests (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    email TEXT NOT NULL,
    full_name TEXT NOT NULL,
    department TEXT NOT NULL,
    requested_role TEXT DEFAULT 'department_admin',
    status TEXT DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected')),
    created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
    reviewed_at TIMESTAMPTZ,
    reviewed_by UUID REFERENCES public.users(id),
    review_notes TEXT,
    phone_number TEXT,
    employee_id TEXT,
    qualification TEXT,
    experience TEXT
);

CREATE TABLE IF NOT EXISTS public.department_admins (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL UNIQUE,
    email TEXT NOT NULL,
    full_name TEXT NOT NULL,
    department TEXT NOT NULL,
    role TEXT DEFAULT 'department_admin',
    permissions TEXT[] DEFAULT ARRAY['read', 'update', 'delete'],
    status TEXT DEFAULT 'active' CHECK (status IN ('active', 'inactive', 'suspended')),
    created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
    created_by UUID REFERENCES public.users(id),
    updated_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.reports (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    title TEXT NOT NULL,
    description TEXT NOT NULL,
    category TEXT NOT NULL,
    status TEXT DEFAULT 'pending' CHECK (status IN ('pending', 'in_progress', 'resolved', 'rejected')),
    priority TEXT DEFAULT 'medium' CHECK (priority IN ('low', 'medium', 'high', 'critical')),
    location_name TEXT,
    latitude FLOAT,
    longitude FLOAT,
    address TEXT,
    image_urls TEXT[],
    created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
    resolved_at TIMESTAMPTZ,
    assigned_to UUID REFERENCES public.users(id),
    votes_count INTEGER DEFAULT 0,
    views_count INTEGER DEFAULT 0
);

CREATE TABLE IF NOT EXISTS public.comments (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    report_id UUID REFERENCES public.reports(id) ON DELETE CASCADE NOT NULL,
    user_id UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    content TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
    is_admin_comment BOOLEAN DEFAULT FALSE
);

CREATE TABLE IF NOT EXISTS public.notifications (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    title TEXT NOT NULL,
    message TEXT NOT NULL,
    type TEXT DEFAULT 'info' CHECK (type IN ('info', 'success', 'warning', 'error')),
    is_read BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
    read_at TIMESTAMPTZ,
    action_url TEXT,
    metadata JSONB
);

CREATE TABLE IF NOT EXISTS public.categories (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    name TEXT NOT NULL UNIQUE,
    description TEXT,
    icon TEXT,
    color TEXT,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

-- =====================================================
-- ENABLE RLS ON ALL TABLES
-- =====================================================

ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.super_admins ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.admin_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.department_admins ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reports ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.comments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.categories ENABLE ROW LEVEL SECURITY;

-- =====================================================
-- CREATE NEW POLICIES (SIMPLIFIED & WORKING)
-- =====================================================

-- Users policies
CREATE POLICY "users_select_own" ON public.users
    FOR SELECT USING (auth.uid() = id);

CREATE POLICY "users_update_own" ON public.users
    FOR UPDATE USING (auth.uid() = id);

CREATE POLICY "users_insert_own" ON public.users
    FOR INSERT WITH CHECK (auth.uid() = id);

-- Super admins policies
CREATE POLICY "super_admins_select_own" ON public.super_admins
    FOR SELECT USING (auth.uid() = id);

CREATE POLICY "super_admins_insert_own" ON public.super_admins
    FOR INSERT WITH CHECK (auth.uid() = id);

-- Admin requests policies
CREATE POLICY "admin_requests_select_own" ON public.admin_requests
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "admin_requests_insert_own" ON public.admin_requests
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "admin_requests_select_all" ON public.admin_requests
    FOR SELECT USING (true);

CREATE POLICY "admin_requests_update_all" ON public.admin_requests
    FOR UPDATE USING (true);

-- Department admins policies
CREATE POLICY "department_admins_select_own" ON public.department_admins
    FOR SELECT USING (
        auth.uid() = user_id
        OR status = 'active'
    );

CREATE POLICY "department_admins_insert_all" ON public.department_admins
    FOR INSERT WITH CHECK (true);

-- Reports policies
CREATE POLICY "reports_select_all" ON public.reports
    FOR SELECT USING (true);

CREATE POLICY "reports_insert_own" ON public.reports
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "reports_update_own" ON public.reports
    FOR UPDATE USING (auth.uid() = user_id);

-- Comments policies
CREATE POLICY "comments_select_all" ON public.comments
    FOR SELECT USING (true);

CREATE POLICY "comments_insert_own" ON public.comments
    FOR INSERT WITH CHECK (auth.uid() = user_id);

-- Notifications policies
CREATE POLICY "notifications_select_own" ON public.notifications
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "notifications_update_own" ON public.notifications
    FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "notifications_insert_all" ON public.notifications
    FOR INSERT WITH CHECK (true);

-- Categories policies
CREATE POLICY "categories_select_all" ON public.categories
    FOR SELECT USING (true);

-- =====================================================
-- DROP EXISTING TRIGGERS AND FUNCTIONS FIRST
-- =====================================================

-- Drop existing triggers first (they depend on functions)
DROP TRIGGER IF EXISTS trigger_users_updated_at ON public.users;
DROP TRIGGER IF EXISTS trigger_department_admins_updated_at ON public.department_admins;
DROP TRIGGER IF EXISTS trigger_reports_updated_at ON public.reports;
DROP TRIGGER IF EXISTS trigger_comments_updated_at ON public.comments;
DO $$
BEGIN
    IF to_regclass('public.settings') IS NOT NULL THEN
        DROP TRIGGER IF EXISTS trigger_settings_updated_at ON public.settings;
    END IF;

    IF to_regclass('public.feedback') IS NOT NULL THEN
        DROP TRIGGER IF EXISTS trigger_feedback_updated_at ON public.feedback;
    END IF;

    IF to_regclass('public.analytics') IS NOT NULL THEN
        DROP TRIGGER IF EXISTS trigger_analytics_updated_at ON public.analytics;
    END IF;
END $$;

-- Now drop existing functions
DROP FUNCTION IF EXISTS public.is_super_admin(UUID);
DROP FUNCTION IF EXISTS public.is_department_admin(UUID);
DROP FUNCTION IF EXISTS public.get_user_department(UUID);
DROP FUNCTION IF EXISTS public.handle_updated_at();

-- =====================================================
-- CREATE HELPER FUNCTIONS
-- =====================================================

CREATE OR REPLACE FUNCTION public.handle_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE FUNCTION public.is_super_admin(input_user_id UUID)
RETURNS BOOLEAN AS $$
DECLARE
    result BOOLEAN := FALSE;
BEGIN
    SELECT EXISTS (
        SELECT 1 FROM public.super_admins 
        WHERE id = input_user_id AND status = 'active'
    ) INTO result;
    
    RETURN result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE FUNCTION public.is_department_admin(input_user_id UUID)
RETURNS BOOLEAN AS $$
DECLARE
    result BOOLEAN := FALSE;
BEGIN
    SELECT EXISTS (
        SELECT 1 FROM public.department_admins 
        WHERE user_id = input_user_id AND status = 'active'
    ) INTO result;
    
    RETURN result;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- CREATE INDEXES
-- =====================================================

CREATE INDEX IF NOT EXISTS idx_users_email ON public.users(email);
CREATE INDEX IF NOT EXISTS idx_users_role ON public.users(role);
CREATE INDEX IF NOT EXISTS idx_reports_user_id ON public.reports(user_id);
CREATE INDEX IF NOT EXISTS idx_reports_category ON public.reports(category);
CREATE INDEX IF NOT EXISTS idx_reports_status ON public.reports(status);
CREATE INDEX IF NOT EXISTS idx_admin_requests_user_id ON public.admin_requests(user_id);
CREATE INDEX IF NOT EXISTS idx_admin_requests_status ON public.admin_requests(status);
CREATE INDEX IF NOT EXISTS idx_department_admins_user_id ON public.department_admins(user_id);
CREATE INDEX IF NOT EXISTS idx_comments_report_id ON public.comments(report_id);
CREATE INDEX IF NOT EXISTS idx_notifications_user_id ON public.notifications(user_id);

-- =====================================================
-- CREATE TRIGGERS (AFTER FUNCTIONS ARE READY)
-- =====================================================

-- Create triggers using the newly created functions
CREATE TRIGGER trigger_users_updated_at
    BEFORE UPDATE ON public.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

CREATE TRIGGER trigger_department_admins_updated_at
    BEFORE UPDATE ON public.department_admins
    FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

CREATE TRIGGER trigger_reports_updated_at
    BEFORE UPDATE ON public.reports
    FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

CREATE TRIGGER trigger_comments_updated_at
    BEFORE UPDATE ON public.comments
    FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

-- =====================================================
-- INSERT DEFAULT CATEGORIES
-- =====================================================

INSERT INTO public.categories (name, description, icon, color) VALUES
('Roads & Infrastructure', 'Road repairs, streetlights, drainage', 'road', '#FF6B6B'),
('Water & Sanitation', 'Water supply, sewage, waste water', 'water_drop', '#4ECDC4'),
('Electricity & Power', 'Power outages, electrical issues', 'electrical_services', '#45B7D1'),
('Healthcare', 'Public health facilities, medical services', 'local_hospital', '#96CEB4'),
('Education', 'Schools, educational facilities', 'school', '#FFEAA7'),
('Environment & Pollution', 'Air quality, noise, environmental issues', 'eco', '#DDA0DD'),
('Traffic & Transportation', 'Traffic signals, public transport', 'traffic', '#98D8C8'),
('Public Safety', 'Security, crime, emergency services', 'security', '#F7DC6F'),
('Waste Management', 'Garbage collection, recycling', 'delete', '#BB8FCE'),
('Social Welfare', 'Community services, social programs', 'groups', '#85C1E9'),
('Housing & Urban Development', 'Housing, urban planning', 'home', '#F8C471'),
('Revenue & Taxation', 'Tax services, municipal revenue', 'account_balance', '#82E0AA')
ON CONFLICT (name) DO NOTHING;