# 🚀 SOS History - Pre-Prepared Fixes for Common Issues

## Ready-to-Deploy Solutions

Based on the enhanced debugging system, here are the exact fixes for each likely issue:

---

## Fix 1: RLS Policies Not Allowing Database Access

**Symptom:**
- Check Database shows error: `new row violates row level security policy`
- Or: `permission denied for schema public`

**Root Cause:**
Supabase security policies prevent authenticated users from reading/writing their own SOS history

**Solution:**

### Option A: Fix in Supabase Dashboard (Manual)

1. Go to **supabase.com** → Your project
2. Navigate to **Tables → sos_history**
3. Click **RLS** button
4. Delete any existing policies
5. Create NEW policies:

**Policy 1: Allow INSERT**
```sql
CREATE POLICY "Users can insert own SOS history"
ON sos_history
FOR INSERT
WITH CHECK (auth.uid()::text = user_id::text);
```

**Policy 2: Allow SELECT**
```sql
CREATE POLICY "Users can read own SOS history"  
ON sos_history
FOR SELECT
USING (auth.uid()::text = user_id::text);
```

**Policy 3: Allow UPDATE (for future use)**
```sql
CREATE POLICY "Users can update own SOS history"
ON sos_history
FOR UPDATE
USING (auth.uid()::text = user_id::text)
WITH CHECK (auth.uid()::text = user_id::text);
```

### Option B: Fix via SQL File (Automated)

Create file `supabase/sos_history_rls_fix.sql`:

```sql
-- Drop existing policies if they exist
DROP POLICY IF EXISTS "Users can insert own SOS history" ON sos_history;
DROP POLICY IF EXISTS "Users can read own SOS history" ON sos_history;
DROP POLICY IF EXISTS "Users can update own SOS history" ON sos_history;

-- Ensure RLS is enabled
ALTER TABLE sos_history ENABLE ROW LEVEL SECURITY;

-- Create new policies that match user_id correctly
CREATE POLICY "Users can insert own SOS history"
ON sos_history
FOR INSERT
WITH CHECK (auth.uid()::text = user_id::text);

CREATE POLICY "Users can read own SOS history"  
ON sos_history
FOR SELECT
USING (auth.uid()::text = user_id::text);

CREATE POLICY "Users can update own SOS history"
ON sos_history
FOR UPDATE
USING (auth.uid()::text = user_id::text)
WITH CHECK (auth.uid()::text = user_id::text);

-- Verify policies are in place
SELECT 
    schemaname, 
    tablename, 
    policyname, 
    permissive, 
    roles, 
    qual, 
    with_check
FROM pg_policies
WHERE tablename = 'sos_history';
```

---

## Fix 2: Table Doesn't Exist or Has Wrong Schema

**Symptom:**
- Check Database shows error: `relation "sos_history" does not exist`
- Or: `column "created_at" does not exist`

**Root Cause:**
The sos_history table hasn't been created yet, or it's missing required columns

**Solution:**

Create file `supabase/create_sos_history_tables.sql`:

```sql
-- Create sos_history table if it doesn't exist
CREATE TABLE IF NOT EXISTS sos_history (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  user_name TEXT NOT NULL,
  user_phone TEXT,
  message TEXT NOT NULL,
  recipients TEXT,
  location_url TEXT,
  timestamp TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Create emergency_notifications table if it doesn't exist  
CREATE TABLE IF NOT EXISTS emergency_notifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  user_name TEXT NOT NULL,
  user_phone TEXT,
  user_email TEXT,
  emergency_type TEXT,
  description TEXT,
  latitude FLOAT,
  longitude FLOAT,
  address TEXT,
  emoji TEXT,
  notified_to TEXT,
  is_resolved BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Create indexes for performance
CREATE INDEX IF NOT EXISTS idx_sos_history_user_id ON sos_history(user_id);
CREATE INDEX IF NOT EXISTS idx_sos_history_created_at ON sos_history(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_emergency_notifications_user_id ON emergency_notifications(user_id);
CREATE INDEX IF NOT EXISTS idx_emergency_notifications_created_at ON emergency_notifications(created_at DESC);

-- Enable RLS on both tables
ALTER TABLE sos_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE emergency_notifications ENABLE ROW LEVEL SECURITY;

-- Add RLS policies for sos_history
CREATE POLICY "Users can insert own sos_history"
ON sos_history FOR INSERT
WITH CHECK (auth.uid()::text = user_id::text);

CREATE POLICY "Users can read own sos_history"
ON sos_history FOR SELECT
USING (auth.uid()::text = user_id::text);

CREATE POLICY "Users can update own sos_history"
ON sos_history FOR UPDATE
USING (auth.uid()::text = user_id::text)
WITH CHECK (auth.uid()::text = user_id::text);

-- Add RLS policies for emergency_notifications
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

-- Verify tables exist
SELECT table_name FROM information_schema.tables 
WHERE table_name IN ('sos_history', 'emergency_notifications');
```

**How to Apply:**
1. Go to Supabase Dashboard
2. SQL Editor
3. Paste the above SQL
4. Click "Run"
5. Check results - should show both tables exist

---

## Fix 3: DateTime Parsing Issue

**Symptom:**
- Check Database shows records exist
- But history screen still shows "No Emergency Alerts"
- Or some records missing from history

**Root Cause:**
DateTime format from database doesn't match parsing in `_fetchEmergencies()`

**Solution - Update DateTime Parsing:**

File: `lib/screens/sos_emergency_history_screen.dart`

Find this line in `_fetchEmergencies()`:
```dart
createdAt: item['created_at'] != null
    ? (DateTime.tryParse(item['created_at']) ?? DateTime.now())
    : DateTime.now(),
```

**Option A: Robust DateTime Parsing**
Replace with:
```dart
createdAt: _parseDateTime(item['created_at']),
```

Then add this helper method to the class:
```dart
DateTime _parseDateTime(dynamic dateValue) {
  if (dateValue == null) return DateTime.now();
  
  if (dateValue is DateTime) {
    return dateValue;
  }
  
  if (dateValue is String) {
    // Try standard ISO 8601 format first
    var parsed = DateTime.tryParse(dateValue);
    if (parsed != null) return parsed;
    
    // Try other common formats
    try {
      // Remove 'Z' suffix if present
      var normalized = dateValue.replaceAll('Z', '+00:00');
      parsed = DateTime.tryParse(normalized);
      if (parsed != null) return parsed;
    } catch (_) {}
  }
  
  // Fallback to current time if parsing fails
  return DateTime.now();
}
```

---

## Fix 4: User ID Type Mismatch

**Symptom:**
- Check Database shows records
- But queries return "Records: 0"  
- Console shows: records found but SOS converted zero

**Root Cause:**
UUID type mismatch - database has string userID, code expects UUID

**Solution - Update user_id Comparison:**

File: `lib/services/sos_service.dart`

In `recordEmergencyNotification()`, change:
```dart
'user_id': user.id,
```

To:
```dart
'user_id': user.id.toString(),
```

Also update `sos_emergency_history_screen.dart` in `_fetchEmergencies()`:

Change:
```dart
final userId = supabase.auth.currentUser?.id;
```

To:
```dart
final userId = supabase.auth.currentUser?.id?.toString();
```

---

## Fix 5: Authentication Lost Between Operations

**Symptom:**
- SOS triggers successfully (sees toast)
- But database shows error: "Not authenticated"
- Or: records aren't saved even though no error shown

**Root Cause:**
Session expires between SOS trigger and database write

**Solution - Ensure Session Validity:**

File: `lib/widgets/sos_button_widget.dart`

In `_recordSOSHistory()`, before calling service:

```dart
Future<void> _recordSOSHistory(
    String message,
    List<String> recipients,
    String userName,
    String userPhone,
    String locationUrl,
    String timeString,
  ) async {
    try {
      // Ensure user is still authenticated
      final currentUser = Supabase.instance.client.auth.currentUser;
      if (currentUser == null) {
        print('❌ User session expired - cannot record SOS');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('❌ Session expired. Please log in again.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      print('🔄 Recording SOS to database...');
      print('📋 Name: $userName');
      print('📍 Location: $locationUrl');
      print('⏰ Time: $timeString');
      print('📞 Recipients: ${recipients.join(",")}');

      await SOSService.recordEmergencyNotification(
        message: message,
        recipients: recipients,
        userName: userName,
        userPhone: userPhone,
        locationUrl: locationUrl,
        timestamp: timeString,
      );
      print('✅ SOS history recorded successfully to database');
    } catch (e) {
      print('❌ ERROR: Could not record SOS history: $e');
    }
  }
```

---

## Fix 6: Enable Immediate Refresh After SOS

**Symptom:**
- SOS is recorded  
- But history screen shows old data
- Need to manually refresh

**Solution:**

File: `lib/screens/sos_emergency_history_screen.dart`

Modify the menu callback for SOS button:

```dart
// In home_screen_glassmorphism.dart or wherever SOS callback is defined
widget.onSOSTriggered?.call();

// Also refresh SOS history if screen is open
Future.delayed(Duration(seconds: 2), () {
  // Refresh history after SOS completes
  // This can be done via Provider or other state management
});
```

Or add this to history screen:

```dart
@override
void didChangeAppLifecycleState(AppLifecycleState state) {
  if (state == AppLifecycleState.resumed) {
    // Refresh SOS history when app comes to foreground
    setState(() {
      _loadEmergencies();
    });
  }
}
```

---

## Deployment Checklist

Before deploying fixes:

- [ ] Test each fix in isolation
- [ ] Run "Check Database" after each fix
- [ ] Trigger SOS and verify it appears
- [ ] Log out and log back in
- [ ] Trigger SOS from different account
- [ ] Verify all records appear in history
- [ ] Test with 5+ SOS triggers
- [ ] Verify latest appears first
- [ ] Test refresh button works
- [ ] Verify phone/SMS fallback works

---

## Quick Fix Decision Tree

**Check Database shows:**

```
❌ User not authenticated
  → Fix: Have user log in again
    
✅ Records found: 0 after SOS
  → Fix 2 or 3: Create tables or fix RLS policies
    
✅ Records found: 5, but history shows 0
  → Fix 1: RLS policy blocks reads
  
✅ Records found: 2, history shows 1
  → Fix 4: User ID type mismatch
  
✅ Records found: 3, history shows all 3
  → ✅ WORKING! Issue elsewhere
```

---

## Validation After Fixes

```sql
-- Check table structure
\d sos_history

-- Check RLS policies
SELECT * FROM pg_policies WHERE tablename = 'sos_history';

-- Check sample data
SELECT id, user_id, user_name, created_at FROM sos_history LIMIT 1;

-- Check data for specific user
SELECT id, user_id, user_name, message, created_at 
FROM sos_history 
WHERE user_id = 'YOUR-USER-ID'
ORDER BY created_at DESC
LIMIT 10;
```

---

**Ready to implement based on debug results!**
