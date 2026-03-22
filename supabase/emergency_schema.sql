-- Emergency System Database Schema
-- Add this to your existing Supabase database

-- Add emergency priority to existing reports table
ALTER TABLE reports ADD COLUMN IF NOT EXISTS is_emergency BOOLEAN DEFAULT FALSE;
ALTER TABLE reports ADD COLUMN IF NOT EXISTS emergency_keywords TEXT[];
ALTER TABLE reports ADD COLUMN IF NOT EXISTS emergency_analysis JSONB;

-- Emergency contacts table for authorities
CREATE TABLE IF NOT EXISTS emergency_contacts (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  name TEXT NOT NULL,
  role TEXT NOT NULL, -- 'fire_department', 'police', 'medical', 'municipal', 'admin'
  phone_number TEXT,
  whatsapp_number TEXT,
  email TEXT,
  jurisdiction TEXT, -- Area or region they cover
  active BOOLEAN DEFAULT TRUE,
  priority INTEGER DEFAULT 1, -- 1 = highest priority
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Emergency logs table for tracking alerts and response times
CREATE TABLE IF NOT EXISTS emergency_logs (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  report_id UUID REFERENCES reports(id) ON DELETE CASCADE,
  alert_type TEXT NOT NULL, -- 'twilio_notification', 'push_notification', 'email'
  recipients_sms TEXT[],
  recipients_whatsapp TEXT[],
  recipients_email TEXT[],
  sms_results JSONB,
  whatsapp_results JSONB,
  email_results JSONB,
  push_results JSONB,
  message_content JSONB,
  triggered_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  acknowledged_at TIMESTAMP WITH TIME ZONE,
  acknowledged_by UUID REFERENCES auth.users(id),
  resolved_at TIMESTAMP WITH TIME ZONE,
  resolved_by UUID REFERENCES auth.users(id),
  success BOOLEAN DEFAULT FALSE,
  error_message TEXT,
  response_time_seconds INTEGER,
  resolution_time_seconds INTEGER,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Emergency response table for tracking official responses
CREATE TABLE IF NOT EXISTS emergency_responses (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  emergency_log_id UUID REFERENCES emergency_logs(id) ON DELETE CASCADE,
  responder_id UUID REFERENCES auth.users(id),
  responder_name TEXT NOT NULL,
  responder_role TEXT NOT NULL,
  response_type TEXT NOT NULL, -- 'acknowledged', 'dispatched', 'on_scene', 'resolved'
  response_message TEXT,
  location_lat DECIMAL,
  location_lng DECIMAL,
  estimated_arrival TIMESTAMP WITH TIME ZONE,
  actual_arrival TIMESTAMP WITH TIME ZONE,
  response_images TEXT[],
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Insert sample emergency contacts
INSERT INTO emergency_contacts (name, role, phone_number, whatsapp_number, email, jurisdiction, priority) VALUES
('Fire Department Central', 'fire_department', '+911012345678', '+911012345678', 'fire.central@city.gov', 'Central District', 1),
('Police Station Main', 'police', '+911098765432', '+911098765432', 'police.main@city.gov', 'Main Area', 1),
('Municipal Emergency', 'municipal', '+911087654321', '+911087654321', 'emergency@municipal.gov', 'City Wide', 2),
('Medical Emergency', 'medical', '+911076543210', '+911076543210', 'medical.emergency@hospital.gov', 'City Wide', 1),
('City Admin Emergency', 'admin', '+911065432109', '+911065432109', 'admin.emergency@city.gov', 'City Wide', 2);

-- Add indexes for better performance
CREATE INDEX IF NOT EXISTS idx_reports_is_emergency ON reports(is_emergency);
CREATE INDEX IF NOT EXISTS idx_reports_priority ON reports(priority);
CREATE INDEX IF NOT EXISTS idx_emergency_logs_report_id ON emergency_logs(report_id);
CREATE INDEX IF NOT EXISTS idx_emergency_logs_triggered_at ON emergency_logs(triggered_at);
CREATE INDEX IF NOT EXISTS idx_emergency_contacts_active ON emergency_contacts(active);
CREATE INDEX IF NOT EXISTS idx_emergency_contacts_role ON emergency_contacts(role);

-- Add RLS policies for emergency tables
ALTER TABLE emergency_contacts ENABLE ROW LEVEL SECURITY;
ALTER TABLE emergency_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE emergency_responses ENABLE ROW LEVEL SECURITY;

-- Policy for emergency_contacts (admins can manage, users can read active contacts)
CREATE POLICY "Users can view active emergency contacts" ON emergency_contacts
  FOR SELECT USING (active = true);

CREATE POLICY "Admins can manage emergency contacts" ON emergency_contacts
  FOR ALL USING (
    EXISTS (
      SELECT 1 FROM user_profiles 
      WHERE user_profiles.id = auth.uid() 
      AND user_profiles.role = 'admin'
    )
  );

-- Policy for emergency_logs (admins and responders can view, system can insert)
CREATE POLICY "Admins can view emergency logs" ON emergency_logs
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM user_profiles 
      WHERE user_profiles.id = auth.uid() 
      AND user_profiles.role IN ('admin', 'responder')
    )
  );

CREATE POLICY "System can insert emergency logs" ON emergency_logs
  FOR INSERT WITH CHECK (true);

CREATE POLICY "Responders can update emergency logs" ON emergency_logs
  FOR UPDATE USING (
    EXISTS (
      SELECT 1 FROM user_profiles 
      WHERE user_profiles.id = auth.uid() 
      AND user_profiles.role IN ('admin', 'responder')
    )
  );

-- Policy for emergency_responses (responders can manage their responses)
CREATE POLICY "Responders can manage emergency responses" ON emergency_responses
  FOR ALL USING (
    responder_id = auth.uid() OR
    EXISTS (
      SELECT 1 FROM user_profiles 
      WHERE user_profiles.id = auth.uid() 
      AND user_profiles.role = 'admin'
    )
  );

-- Function to automatically create emergency log when emergency report is created
CREATE OR REPLACE FUNCTION handle_emergency_report()
RETURNS TRIGGER AS $$
BEGIN
  -- Check if this is an emergency report
  IF NEW.is_emergency = true THEN
    -- Insert emergency log
    INSERT INTO emergency_logs (
      report_id,
      alert_type,
      message_content,
      triggered_at
    ) VALUES (
      NEW.id,
      'system_detection',
      jsonb_build_object(
        'title', NEW.title,
        'description', NEW.description,
        'priority', NEW.priority,
        'keywords', NEW.emergency_keywords
      ),
      NOW()
    );
  END IF;
  
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create trigger for emergency report handling
DROP TRIGGER IF EXISTS trigger_emergency_report ON reports;
CREATE TRIGGER trigger_emergency_report
  AFTER INSERT OR UPDATE ON reports
  FOR EACH ROW
  EXECUTE FUNCTION handle_emergency_report();

-- Function to calculate response times
CREATE OR REPLACE FUNCTION update_emergency_response_times()
RETURNS TRIGGER AS $$
BEGIN
  -- Update response time when acknowledged
  IF NEW.acknowledged_at IS NOT NULL AND OLD.acknowledged_at IS NULL THEN
    NEW.response_time_seconds = EXTRACT(EPOCH FROM (NEW.acknowledged_at - NEW.triggered_at));
  END IF;
  
  -- Update resolution time when resolved
  IF NEW.resolved_at IS NOT NULL AND OLD.resolved_at IS NULL THEN
    NEW.resolution_time_seconds = EXTRACT(EPOCH FROM (NEW.resolved_at - NEW.triggered_at));
  END IF;
  
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Create trigger for response time calculation
DROP TRIGGER IF EXISTS trigger_emergency_response_times ON emergency_logs;
CREATE TRIGGER trigger_emergency_response_times
  BEFORE UPDATE ON emergency_logs
  FOR EACH ROW
  EXECUTE FUNCTION update_emergency_response_times();

-- Create a view for emergency dashboard
CREATE OR REPLACE VIEW emergency_dashboard AS
SELECT 
  r.id as report_id,
  r.title,
  r.description,
  r.priority,
  r.is_emergency,
  r.emergency_keywords,
  r.address,
  r.latitude,
  r.longitude,
  r.created_at as reported_at,
  r.status,
  el.id as emergency_log_id,
  el.triggered_at,
  el.acknowledged_at,
  el.resolved_at,
  el.response_time_seconds,
  el.resolution_time_seconds,
  el.success as alert_success,
  up.display_name as reporter_name,
  up.email as reporter_email
FROM reports r
LEFT JOIN emergency_logs el ON r.id = el.report_id
LEFT JOIN user_profiles up ON r.user_id = up.id
WHERE r.is_emergency = true
ORDER BY r.created_at DESC;

COMMENT ON VIEW emergency_dashboard IS 'Comprehensive view for emergency reports and response tracking';