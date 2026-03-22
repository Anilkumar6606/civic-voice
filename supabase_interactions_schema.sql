-- Create likes table for report likes
CREATE TABLE IF NOT EXISTS likes (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  report_id UUID NOT NULL REFERENCES reports(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  UNIQUE(report_id, user_id) -- Prevent duplicate likes
);

-- Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_likes_report_id ON likes(report_id);
CREATE INDEX IF NOT EXISTS idx_likes_user_id ON likes(user_id);
CREATE INDEX IF NOT EXISTS idx_likes_created_at ON likes(created_at);

-- Enable RLS (Row Level Security)
ALTER TABLE likes ENABLE ROW LEVEL SECURITY;

-- RLS Policies for likes table
CREATE POLICY "Users can view all likes" ON likes
  FOR SELECT USING (true);

CREATE POLICY "Users can insert their own likes" ON likes
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can delete their own likes" ON likes
  FOR DELETE USING (auth.uid() = user_id);

-- Update comments table if it doesn't exist or needs modification
CREATE TABLE IF NOT EXISTS comments (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  report_id UUID NOT NULL REFERENCES reports(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  content TEXT NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  parent_comment_id UUID REFERENCES comments(id) ON DELETE CASCADE,
  liked_by UUID[] DEFAULT '{}'
);

-- Create indexes for comments
CREATE INDEX IF NOT EXISTS idx_comments_report_id ON comments(report_id);
CREATE INDEX IF NOT EXISTS idx_comments_user_id ON comments(user_id);
CREATE INDEX IF NOT EXISTS idx_comments_created_at ON comments(created_at);
CREATE INDEX IF NOT EXISTS idx_comments_parent_id ON comments(parent_comment_id);

-- Enable RLS for comments
ALTER TABLE comments ENABLE ROW LEVEL SECURITY;

-- RLS Policies for comments table
CREATE POLICY "Users can view all comments" ON comments
  FOR SELECT USING (true);

CREATE POLICY "Users can insert comments" ON comments
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update their own comments" ON comments
  FOR UPDATE USING (auth.uid() = user_id);

CREATE POLICY "Users can delete their own comments" ON comments
  FOR DELETE USING (auth.uid() = user_id);

-- Function to automatically update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ language 'plpgsql';

-- Trigger to automatically update updated_at for comments
DROP TRIGGER IF EXISTS update_comments_updated_at ON comments;
CREATE TRIGGER update_comments_updated_at
  BEFORE UPDATE ON comments
  FOR EACH ROW
  EXECUTE FUNCTION update_updated_at_column();

-- Create a view for comment counts per report
CREATE OR REPLACE VIEW report_comment_counts AS
SELECT 
  r.id AS report_id,
  COALESCE(c.comment_count, 0) AS comment_count
FROM reports r
LEFT JOIN (
  SELECT 
    report_id,
    COUNT(*) AS comment_count
  FROM comments
  WHERE parent_comment_id IS NULL -- Only count top-level comments
  GROUP BY report_id
) c ON r.id = c.report_id;

-- Create a view for like counts per report
CREATE OR REPLACE VIEW report_like_counts AS
SELECT 
  r.id AS report_id,
  COALESCE(l.like_count, 0) AS like_count
FROM reports r
LEFT JOIN (
  SELECT 
    report_id,
    COUNT(*) AS like_count
  FROM likes
  GROUP BY report_id
) l ON r.id = l.report_id;

-- Function to get user's interaction status with a report
CREATE OR REPLACE FUNCTION get_user_report_interactions(
  user_uuid UUID,
  report_uuid UUID
)
RETURNS TABLE(
  is_liked BOOLEAN,
  like_count INTEGER,
  comment_count INTEGER
) AS $$
BEGIN
  RETURN QUERY
  SELECT 
    EXISTS(
      SELECT 1 FROM likes 
      WHERE report_id = report_uuid AND user_id = user_uuid
    ) AS is_liked,
    (
      SELECT COUNT(*)::INTEGER FROM likes 
      WHERE report_id = report_uuid
    ) AS like_count,
    (
      SELECT COUNT(*)::INTEGER FROM comments 
      WHERE report_id = report_uuid
    ) AS comment_count;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Grant permissions on the function
GRANT EXECUTE ON FUNCTION get_user_report_interactions TO authenticated;

-- Create notification triggers for real-time updates
CREATE OR REPLACE FUNCTION notify_interaction_changes()
RETURNS trigger AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    PERFORM pg_notify('interaction_changes', json_build_object(
      'operation', TG_OP,
      'table', TG_TABLE_NAME,
      'report_id', NEW.report_id,
      'user_id', NEW.user_id
    )::text);
    RETURN NEW;
  ELSIF TG_OP = 'DELETE' THEN
    PERFORM pg_notify('interaction_changes', json_build_object(
      'operation', TG_OP,
      'table', TG_TABLE_NAME,
      'report_id', OLD.report_id,
      'user_id', OLD.user_id
    )::text);
    RETURN OLD;
  END IF;
  RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- Create triggers for real-time notifications
DROP TRIGGER IF EXISTS trigger_likes_changes ON likes;
CREATE TRIGGER trigger_likes_changes
  AFTER INSERT OR DELETE ON likes
  FOR EACH ROW EXECUTE FUNCTION notify_interaction_changes();

DROP TRIGGER IF EXISTS trigger_comments_changes ON comments;
CREATE TRIGGER trigger_comments_changes
  AFTER INSERT OR DELETE ON comments
  FOR EACH ROW EXECUTE FUNCTION notify_interaction_changes();