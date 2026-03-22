-- SOS Emergency Feature Database Schema
-- Add these tables to your Supabase database

-- 1. Emergency Notifications Table
CREATE TABLE IF NOT EXISTS emergency_notifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  user_name TEXT NOT NULL,
  user_photo_url TEXT,
  user_phone TEXT NOT NULL,
  user_email TEXT NOT NULL,
  emergency_type VARCHAR(50) NOT NULL CHECK (
    emergency_type IN ('accident', 'medical', 'fire', 'crime', 'other')
  ),
  description TEXT,
  latitude DECIMAL(10, 8) NOT NULL,
  longitude DECIMAL(11, 8) NOT NULL,
  address TEXT NOT NULL,
  emoji TEXT NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  resolved_at TIMESTAMP WITH TIME ZONE,
  notified_to TEXT[] NOT NULL DEFAULT ARRAY['police', 'hospital', 'admin', 'nearby_users'],
  is_resolved BOOLEAN DEFAULT FALSE,
  responses_count INTEGER DEFAULT 0,
  respondent_ids UUID[] DEFAULT ARRAY[]::UUID[],
  
  -- Indexes for performance
  CONSTRAINT valid_coordinates CHECK (
    latitude >= -90 AND latitude <= 90 AND
    longitude >= -180 AND longitude <= 180
  )
);

CREATE INDEX idx_emergency_notifications_user_id ON emergency_notifications(user_id);
CREATE INDEX idx_emergency_notifications_created_at ON emergency_notifications(created_at DESC);
CREATE INDEX idx_emergency_notifications_is_resolved ON emergency_notifications(is_resolved);
CREATE INDEX idx_emergency_notifications_location ON emergency_notifications USING GIST(
  ll_to_earth(latitude, longitude)
);

-- 2. SOS Notifications Table (for role-based recipients)
CREATE TABLE IF NOT EXISTS sos_notifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  emergency_id UUID NOT NULL REFERENCES emergency_notifications(id) ON DELETE CASCADE,
  recipient_type VARCHAR(50) NOT NULL CHECK (
    recipient_type IN ('police', 'hospital', 'news_reporter', 'admin', 'nearby_users')
  ),
  recipient_email TEXT,
  sender_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  sender_name TEXT NOT NULL,
  emergency_type VARCHAR(50) NOT NULL,
  message TEXT NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  read BOOLEAN DEFAULT FALSE,
  read_at TIMESTAMP WITH TIME ZONE
);

CREATE INDEX idx_sos_notifications_emergency_id ON sos_notifications(emergency_id);
CREATE INDEX idx_sos_notifications_recipient_type ON sos_notifications(recipient_type);
CREATE INDEX idx_sos_notifications_recipient_email ON sos_notifications(recipient_email);
CREATE INDEX idx_sos_notifications_created_at ON sos_notifications(created_at DESC);
CREATE INDEX idx_sos_notifications_read ON sos_notifications(read);

-- 3. User SOS Notifications Table (for nearby users)
CREATE TABLE IF NOT EXISTS user_sos_notifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  emergency_id UUID NOT NULL REFERENCES emergency_notifications(id) ON DELETE CASCADE,
  recipient_user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  sender_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  sender_name TEXT NOT NULL,
  emergency_type VARCHAR(50) NOT NULL,
  distance_km DECIMAL(5, 2),
  message TEXT NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  read BOOLEAN DEFAULT FALSE,
  read_at TIMESTAMP WITH TIME ZONE,
  responded BOOLEAN DEFAULT FALSE
);

CREATE INDEX idx_user_sos_notifications_recipient_user_id 
  ON user_sos_notifications(recipient_user_id);
CREATE INDEX idx_user_sos_notifications_emergency_id 
  ON user_sos_notifications(emergency_id);
CREATE INDEX idx_user_sos_notifications_created_at 
  ON user_sos_notifications(created_at DESC);
CREATE INDEX idx_user_sos_notifications_read 
  ON user_sos_notifications(read);

-- 4. Update users table to include SOS-related fields if not already present
ALTER TABLE users
ADD COLUMN IF NOT EXISTS last_location_lat DECIMAL(10, 8),
ADD COLUMN IF NOT EXISTS last_location_lon DECIMAL(11, 8),
ADD COLUMN IF NOT EXISTS phone_number TEXT,
ADD COLUMN IF NOT EXISTS sos_contact_1_name TEXT,
ADD COLUMN IF NOT EXISTS sos_contact_1_phone TEXT,
ADD COLUMN IF NOT EXISTS sos_contact_2_name TEXT,
ADD COLUMN IF NOT EXISTS sos_contact_2_phone TEXT;

-- 5. Enable Real-time for emergency notifications
ALTER PUBLICATION supabase_realtime ADD TABLE emergency_notifications;
ALTER PUBLICATION supabase_realtime ADD TABLE sos_notifications;
ALTER PUBLICATION supabase_realtime ADD TABLE user_sos_notifications;

-- 6. Enable RLS Policies

-- RLS for emergency_notifications
ALTER TABLE emergency_notifications ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view all emergency notifications"
  ON emergency_notifications
  FOR SELECT
  TO authenticated, anon
  USING (true);

CREATE POLICY "Users can insert their own emergency notifications"
  ON emergency_notifications
  FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Admins can update any emergency notification"
  ON emergency_notifications
  FOR UPDATE
  TO authenticated
  USING (
    (SELECT role FROM admin WHERE admin.user_id = auth.uid()) = 'super_admin'
    OR (SELECT role FROM admin WHERE admin.user_id = auth.uid()) = 'admin'
  );

-- RLS for sos_notifications
ALTER TABLE sos_notifications ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Recipients can view their SOS notifications"
  ON sos_notifications
  FOR SELECT
  TO authenticated
  USING (
    recipient_email = (SELECT email FROM auth.users WHERE id = auth.uid())
    OR sender_id = auth.uid()
  );

CREATE POLICY "System can insert SOS notifications"
  ON sos_notifications
  FOR INSERT
  TO authenticated
  WITH CHECK (true);

-- RLS for user_sos_notifications
ALTER TABLE user_sos_notifications ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Users can view their own SOS notifications"
  ON user_sos_notifications
  FOR SELECT
  TO authenticated
  USING (
    recipient_user_id = auth.uid()
    OR sender_id = auth.uid()
  );

CREATE POLICY "System can insert user SOS notifications"
  ON user_sos_notifications
  FOR INSERT
  TO authenticated
  WITH CHECK (true);

-- 7. Grant permissions to authenticated users
GRANT ALL ON emergency_notifications TO authenticated;
GRANT ALL ON sos_notifications TO authenticated;
GRANT ALL ON user_sos_notifications TO authenticated;

-- Anon can read public emergency notifications
GRANT SELECT ON emergency_notifications TO anon;
