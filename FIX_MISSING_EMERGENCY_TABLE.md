# 🛠️ IMMEDIATE FIX 1: Create Missing emergency_notifications Table

## Issue Confirmed
Your database check shows:
```
⚠️ Error: Could not find the table 'emergency_notifications'
```

This table is needed as a fallback/secondary storage for SOS records.

---

## Fix: Run This SQL in Supabase

### Step 1: Go to Supabase Dashboard
1. https://supabase.com
2. Select your project
3. **SQL Editor** (on left sidebar)

### Step 2: Paste This SQL

```sql
-- Create emergency_notifications table
CREATE TABLE IF NOT EXISTS emergency_notifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  user_name TEXT NOT NULL,
  user_phone TEXT,
  user_email TEXT,
  emergency_type TEXT,
  description TEXT,
  latitude FLOAT DEFAULT 0.0,
  longitude FLOAT DEFAULT 0.0,
  address TEXT,
  emoji TEXT DEFAULT '🚨',
  notified_to TEXT,
  is_resolved BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Create indexes for performance
CREATE INDEX IF NOT EXISTS idx_emergency_notifications_user_id 
  ON emergency_notifications(user_id);

CREATE INDEX IF NOT EXISTS idx_emergency_notifications_created_at 
  ON emergency_notifications(created_at DESC);

-- Enable RLS
ALTER TABLE emergency_notifications ENABLE ROW LEVEL SECURITY;

-- Create RLS policies
CREATE POLICY "Users can insert own emergency_notifications"
ON emergency_notifications FOR INSERT
WITH CHECK (auth.uid()::text = user_id::text);

CREATE POLICY "Users can read own emergency_notifications"
ON emergency_notifications FOR SELECT
USING (auth.uid()::text = user_id::text);

CREATE POLICY "Users can update own emergency_notifications"
ON emergency_notifications FOR UPDATE
USING (auth.uid()::text = user_id::text)
WITH CHECK (auth.uid()::text = user_id::text);

-- Verify table created
SELECT COUNT(*) as table_exists FROM information_schema.tables 
WHERE table_name = 'emergency_notifications';
```

### Step 3: Click "Run"
- Should complete without errors
- Last result should show: `table_exists: 1`

---

## Verify It Worked

```sql
-- Check the table exists
SELECT table_name FROM information_schema.tables 
WHERE table_name = 'emergency_notifications';

-- Check RLS policies
SELECT policyname, permissive, roles 
FROM pg_policies 
WHERE tablename = 'emergency_notifications';

-- Check columns
\d emergency_notifications
```

---

## After Fixing Table

1. **Save the SQL file** as `supabase/create_emergency_notifications_table.sql`
2. **Go back to app**
3. **Re-run the SOS test** (trigger SOS again)
4. **Check database again** with debug button
5. **Report back** with new debug info

---

## Timeline
- SQL execution: **< 5 seconds**
- Verification: **< 1 second**
- Ready to test: **Immediately**

**Do this first, then trigger SOS and report back!**

