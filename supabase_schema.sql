-- =====================================================
-- CIVIC VOICE SUPABASE DATABASE SCHEMA
-- =====================================================
-- Run these SQL commands in your Supabase SQL Editor
-- to create the database structure for the Civic Voice app

-- Enable necessary extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- =====================================================
-- USERS TABLE (Enhanced Auth Users)
-- =====================================================
CREATE TABLE public.users (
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

-- Enable RLS
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;

-- =====================================================
-- SUPER ADMINS TABLE
-- =====================================================
CREATE TABLE public.super_admins (
    id UUID REFERENCES public.users(id) ON DELETE CASCADE PRIMARY KEY,
    email TEXT NOT NULL,
    name TEXT NOT NULL,
    status TEXT DEFAULT 'active' CHECK (status IN ('active', 'inactive')),
    created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

-- Enable RLS
ALTER TABLE public.super_admins ENABLE ROW LEVEL SECURITY;

-- =====================================================
-- ADMIN REQUESTS TABLE
-- =====================================================
CREATE TABLE public.admin_requests (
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

-- Enable RLS
ALTER TABLE public.admin_requests ENABLE ROW LEVEL SECURITY;

-- =====================================================
-- DEPARTMENT ADMINS TABLE
-- =====================================================
CREATE TABLE public.department_admins (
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

-- Enable RLS
ALTER TABLE public.department_admins ENABLE ROW LEVEL SECURITY;

-- =====================================================
-- REPORTS TABLE
-- =====================================================
CREATE TABLE public.reports (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    title TEXT NOT NULL,
    description TEXT NOT NULL,
    category TEXT NOT NULL, -- This maps to department for admin access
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

-- Enable RLS
ALTER TABLE public.reports ENABLE ROW LEVEL SECURITY;

-- =====================================================
-- COMMENTS TABLE
-- =====================================================
CREATE TABLE public.comments (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    report_id UUID REFERENCES public.reports(id) ON DELETE CASCADE NOT NULL,
    user_id UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    content TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
    is_admin_comment BOOLEAN DEFAULT FALSE
);

-- Enable RLS
ALTER TABLE public.comments ENABLE ROW LEVEL SECURITY;

-- =====================================================
-- NOTIFICATIONS TABLE
-- =====================================================
CREATE TABLE public.notifications (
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

-- Enable RLS
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;

-- =====================================================
-- FEEDBACK TABLE
-- =====================================================
CREATE TABLE public.feedback (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    user_id UUID REFERENCES public.users(id) ON DELETE CASCADE NOT NULL,
    report_id UUID REFERENCES public.reports(id) ON DELETE CASCADE,
    rating INTEGER CHECK (rating >= 1 AND rating <= 5),
    comment TEXT,
    category TEXT DEFAULT 'general',
    status TEXT DEFAULT 'pending' CHECK (status IN ('pending', 'reviewed', 'addressed')),
    created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

-- Enable RLS
ALTER TABLE public.feedback ENABLE ROW LEVEL SECURITY;

-- =====================================================
-- CATEGORIES TABLE (Reference Data)
-- =====================================================
CREATE TABLE public.categories (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    name TEXT NOT NULL UNIQUE,
    description TEXT,
    icon TEXT,
    color TEXT,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

-- Enable RLS
ALTER TABLE public.categories ENABLE ROW LEVEL SECURITY;

-- Insert default categories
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
('Revenue & Taxation', 'Tax services, municipal revenue', 'account_balance', '#82E0AA');

-- =====================================================
-- SETTINGS TABLE
-- =====================================================
CREATE TABLE public.settings (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    key TEXT NOT NULL UNIQUE,
    value JSONB NOT NULL,
    description TEXT,
    is_public BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

-- Enable RLS
ALTER TABLE public.settings ENABLE ROW LEVEL SECURITY;

-- =====================================================
-- ANALYTICS TABLE
-- =====================================================
CREATE TABLE public.analytics (
    id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
    date DATE NOT NULL,
    department TEXT,
    metric_name TEXT NOT NULL,
    metric_value NUMERIC NOT NULL,
    metadata JSONB,
    created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

-- Enable RLS
ALTER TABLE public.analytics ENABLE ROW LEVEL SECURITY;

-- =====================================================
-- INDEXES FOR PERFORMANCE
-- =====================================================

-- Users table indexes
CREATE INDEX idx_users_email ON public.users(email);
CREATE INDEX idx_users_role ON public.users(role);

-- Reports table indexes
CREATE INDEX idx_reports_user_id ON public.reports(user_id);
CREATE INDEX idx_reports_category ON public.reports(category);
CREATE INDEX idx_reports_status ON public.reports(status);
CREATE INDEX idx_reports_created_at ON public.reports(created_at DESC);
CREATE INDEX idx_reports_location ON public.reports(latitude, longitude);

-- Admin requests indexes
CREATE INDEX idx_admin_requests_user_id ON public.admin_requests(user_id);
CREATE INDEX idx_admin_requests_status ON public.admin_requests(status);
CREATE INDEX idx_admin_requests_department ON public.admin_requests(department);

-- Department admins indexes
CREATE INDEX idx_department_admins_user_id ON public.department_admins(user_id);
CREATE INDEX idx_department_admins_department ON public.department_admins(department);
CREATE INDEX idx_department_admins_status ON public.department_admins(status);

-- Comments table indexes
CREATE INDEX idx_comments_report_id ON public.comments(report_id);
CREATE INDEX idx_comments_user_id ON public.comments(user_id);

-- Notifications table indexes
CREATE INDEX idx_notifications_user_id ON public.notifications(user_id);
CREATE INDEX idx_notifications_is_read ON public.notifications(is_read);
CREATE INDEX idx_notifications_created_at ON public.notifications(created_at DESC);

-- =====================================================
-- FUNCTIONS AND TRIGGERS
-- =====================================================

-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION public.handle_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Add updated_at triggers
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

CREATE TRIGGER trigger_settings_updated_at
    BEFORE UPDATE ON public.settings
    FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

-- =====================================================
-- ROW LEVEL SECURITY POLICIES
-- =====================================================

-- Users policies
CREATE POLICY "Users can read their own profile" ON public.users
    FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update their own profile" ON public.users
    FOR UPDATE USING (auth.uid() = id);

CREATE POLICY "Admins can read all users" ON public.users
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.super_admins WHERE id = auth.uid()
        ) OR
        EXISTS (
            SELECT 1 FROM public.department_admins WHERE user_id = auth.uid() AND status = 'active'
        )
    );

-- Super admins policies
CREATE POLICY "Super admins can read super admin data" ON public.super_admins
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.super_admins WHERE id = auth.uid()
        )
    );

-- Admin requests policies
CREATE POLICY "Users can read their own requests" ON public.admin_requests
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can create admin requests" ON public.admin_requests
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Super admins can read all requests" ON public.admin_requests
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.super_admins WHERE id = auth.uid()
        )
    );

CREATE POLICY "Super admins can update requests" ON public.admin_requests
    FOR UPDATE USING (
        EXISTS (
            SELECT 1 FROM public.super_admins WHERE id = auth.uid()
        )
    );

-- Department admins policies
CREATE POLICY "Department admins can read their own data" ON public.department_admins
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Super admins can manage department admins" ON public.department_admins
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM public.super_admins WHERE id = auth.uid()
        )
    );

-- Reports policies
CREATE POLICY "Anyone can read reports" ON public.reports
    FOR SELECT USING (true);

CREATE POLICY "Authenticated users can create reports" ON public.reports
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own reports" ON public.reports
    FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Admins can update any report" ON public.reports
    FOR UPDATE USING (
        EXISTS (
            SELECT 1 FROM public.super_admins WHERE id = auth.uid()
        ) OR
        EXISTS (
            SELECT 1 FROM public.department_admins 
            WHERE user_id = auth.uid() 
            AND status = 'active' 
            AND department = category
        )
    );

-- Comments policies
CREATE POLICY "Anyone can read comments" ON public.comments
    FOR SELECT USING (true);

CREATE POLICY "Authenticated users can create comments" ON public.comments
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own comments" ON public.comments
    FOR UPDATE USING (auth.uid() = user_id);

-- Notifications policies
CREATE POLICY "Users can read their own notifications" ON public.notifications
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can update their own notifications" ON public.notifications
    FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "System can create notifications" ON public.notifications
    FOR INSERT WITH CHECK (true);

-- Categories policies
CREATE POLICY "Anyone can read categories" ON public.categories
    FOR SELECT USING (true);

CREATE POLICY "Admins can manage categories" ON public.categories
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM public.super_admins WHERE id = auth.uid()
        ) OR
        EXISTS (
            SELECT 1 FROM public.department_admins WHERE user_id = auth.uid() AND status = 'active'
        )
    );

-- Settings policies
CREATE POLICY "Admins can read settings" ON public.settings
    FOR SELECT USING (
        is_public = true OR
        EXISTS (
            SELECT 1 FROM public.super_admins WHERE id = auth.uid()
        ) OR
        EXISTS (
            SELECT 1 FROM public.department_admins WHERE user_id = auth.uid() AND status = 'active'
        )
    );

CREATE POLICY "Super admins can manage settings" ON public.settings
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM public.super_admins WHERE id = auth.uid()
        )
    );

-- Analytics policies
CREATE POLICY "Admins can read analytics" ON public.analytics
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.super_admins WHERE id = auth.uid()
        ) OR
        EXISTS (
            SELECT 1 FROM public.department_admins 
            WHERE user_id = auth.uid() 
            AND status = 'active'
            AND (department IS NULL OR department = analytics.department)
        )
    );

-- Feedback policies
CREATE POLICY "Users can read their own feedback" ON public.feedback
    FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "Users can create feedback" ON public.feedback
    FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Admins can read all feedback" ON public.feedback
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM public.super_admins WHERE id = auth.uid()
        ) OR
        EXISTS (
            SELECT 1 FROM public.department_admins WHERE user_id = auth.uid() AND status = 'active'
        )
    );

-- =====================================================
-- ADDITIONAL HELPER FUNCTIONS
-- =====================================================

-- Function to check if user is super admin
CREATE OR REPLACE FUNCTION public.is_super_admin(user_id UUID)
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM public.super_admins 
        WHERE id = user_id AND status = 'active'
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to check if user is department admin
CREATE OR REPLACE FUNCTION public.is_department_admin(user_id UUID)
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM public.department_admins 
        WHERE user_id = user_id AND status = 'active'
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to get user department (for department admins)
CREATE OR REPLACE FUNCTION public.get_user_department(user_id UUID)
RETURNS TEXT AS $$
BEGIN
    RETURN (
        SELECT department FROM public.department_admins 
        WHERE user_id = user_id AND status = 'active'
        LIMIT 1
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;