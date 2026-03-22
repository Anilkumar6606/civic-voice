# 🔍 SOS History Debug Guide

## Issue Summary
SOS Emergency History screen shows "No Emergency Alerts" even after triggering SOS and seeing the green toast notification.

## What Was Enhanced

### 1. **Database Debug Dialog** ✅
- Added `_showDebugDialog()` method to display database debug info
- Enhanced `_debugCheckSOSHistory()` to show results in a user-visible popup
- Added ability to copy debug info to clipboard

### 2. **Detailed Logging** ✅
Added comprehensive print statements throughout the data flow:
- **SOS Service** (`recordEmergencyNotification`):
  - Logs user ID when SOS is recorded
  - Logs record ID created
  - Logs when data is inserted to `sos_history` table
  - Logs any errors with the attempted record

- **History Screen** (`_fetchEmergencies`):
  - Logs user ID being queried
  - Logs when queries are executed
  - Logs number of records returned
  - Shows sample record data
  - Logs conversion process

## Step-by-Step Debugging

### Step 1: Verify User is Authenticated
1. Go to **SOS Functions** screen (via home feed menu)
2. Open the menu (⋮ button)
3. Select **"Check Database"**
4. Look for the User ID line

**Expected:**
```
👤 User ID: abc123def456xyz
📧 Email: user@example.com
```

**Problem if:**
```
❌ User not authenticated - Cannot check database
```
→ User needs to log in again

---

### Step 2: Check if Data Exists in Database

After checking that user is authenticated:

**In the same "Check Database" popup:**

Look for these sections:

#### SOS History Table
```
=== sos_history Table ===
✅ Table exists
📊 Records found: 0  ← THIS IS THE PROBLEM!
```

**If Records Found > 0:**
```
📊 Records found: 3
--- Latest Record ---
ID: 550e8400-e29b-41d4-a716-446655440000
Name: John Doe
Message: Emergency! Help needed!
Created: 2024-01-15T10:30:45.123Z
Location: https://maps.google.com/?q=...
```
→ Data IS in database, but history screen can't fetch it. Check Step 4.

**If Records Found = 0:**
→ Data is NOT being saved. Check Step 3.

#### Emergency Notifications Table
```
=== emergency_notifications Table ===
✅ Table exists
📊 Records found: 3
```
→ Fallback table has data. Should appear in history.

---

### Step 3: Verify SOS Button Actually Saves Data

When you trigger SOS:

1. **Watch the Console** (if using Android Studio, VSCode, or XCode):
   - Look for: `✅ SOS history recorded to sos_history table`
   - Should appear 1-2 seconds after SOS is triggered

2. **Lines to expect in console after SOS trigger:**
   ```
   📝 Recording SOS with ID: 550e8400-e29b-41d4-a716-446655440000
   👤 User: abc123def456xyz (user@example.com)
   📝 Message: Help! I'm in emergency!
   ✅ SOS history recorded to sos_history table
      Record ID: 550e8400-e29b-41d4-a716-446655440000
      User ID: abc123def456xyz
      Created at: 2024-01-15T10:30:45.123Z
   ✅ Also saved to emergency_notifications table
   ✅ SOS history recorded successfully
   ```

3. **If you see ERROR instead:**
   ```
   ⚠️ Error recording to sos_history: PostgrestException(message: new row violates row level security policy)
   ```
   → **RLS Policy Issue** - See Solutions below

   ```
   ⚠️ Error recording to sos_history: Not authenticated
   ```
   → **Authentication Lost** - User session expired

   ```
   ⚠️ Error recording to sos_history: relation "sos_history" does not exist
   ```
   → **Database Schema Issue** - Table doesn't exist in Supabase

---

### Step 4: Verify History Screen Queries the Data

After triggering SOS, go back to SOS Functions screen:

1. **Look at console** for query logs:
   ```
   🔍 Fetching emergencies for user: abc123def456xyz
   ✅ sos_history query completed - Records returned: 1
   📊 Sample record: {id: 550e8400..., user_id: abc123..., message: Help...}
   ✅ Fetched 1 SOS alerts from sos_history
   ✅ Converted 1 records successfully
   ```

2. **If you see:**
   ```
   🔍 Fetching emergencies for user: abc123def456xyz
   ✅ sos_history query completed - Records returned: 0
   ⚠️ No records found in either table
   ```
   → Records exist in database but query returned 0. Check:
   - Does user_id match?
   - Are timestamps parsing correctly?

---

## Common Issues & Solutions

### Issue 1: User Not Authenticated
**Error in debug popup:**
```
❌ User not authenticated - Cannot check database
```

**Solution:**
1. Tap profile picture → tap Logout
2. Log in again with correct credentials
3. Try SOS again

---

### Issue 2: RLS Policy Blocking Inserts
**Error in console after SOS trigger:**
```
⚠️ Error recording to sos_history: new row violates row level security policy
```

**Solution - Check Database RLS Policies:**
1. Go to Supabase Dashboard
2. Navigate to: Authentication → Policies
3. Check `sos_history` table policies
4. Verify authenticated users can INSERT their own records

**Required RLS Policies:**
```sql
-- Allow authenticated users to insert their own SOS records
CREATE POLICY "Users can insert own SOS history"
ON sos_history
FOR INSERT
WITH CHECK (auth.uid() = user_id);

-- Allow authenticated users to read their own SOS records
CREATE POLICY "Users can read own SOS history"
ON sos_history
FOR SELECT
USING (auth.uid() = user_id);
```

---

### Issue 3: Data Exists But Not Showing in History
**Debug popup shows:**
```
📊 Records found: 3
```
**But history screen shows:**
```
No Emergency Alerts Yet
```

**Possible Causes:**
1. **DateTime parsing fails** - `created_at` field in wrong format
2. **User ID mismatch** - Record has different user_id than current user
3. **Query limit reached** - Limit(50) but trying to fetch more

**Solutions:**
1. Check record format in debug popup
2. Verify `user_id` in records matches your authenticated user ID
3. Try clicking refresh button in SOS Functions screen

---

### Issue 4: Table Doesn't Exist
**Error in debug popup:**
```
⚠️ Error: PostgrestException(message: relation "sos_history" does not exist)
```

**Solution - Create the tables:**
Run this in Supabase SQL Editor:

```sql
-- Create sos_history table
CREATE TABLE sos_history (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  user_name TEXT NOT NULL,
  user_phone TEXT,
  message TEXT NOT NULL,
  recipients TEXT,
  location_url TEXT,
  timestamp TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Create indexes for performance
CREATE INDEX idx_sos_history_user_id ON sos_history(user_id);
CREATE INDEX idx_sos_history_created_at ON sos_history(created_at DESC);

-- Enable RLS
ALTER TABLE sos_history ENABLE ROW LEVEL SECURITY;

-- Create RLS policies
CREATE POLICY "Users can insert own SOS history"
ON sos_history FOR INSERT
WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can read own SOS history"
ON sos_history FOR SELECT
USING (auth.uid() = user_id);
```

---

## Testing the Fix

### Test 1: Basic Recording
1. Go to home feed
2. Tap SOS button twice within 2 seconds
3. See green toast: "✅ Emergency Alert Sent!"
4. Go to SOS Functions screen
5. Try "Check Database" - should show 1 record

### Test 2: Multiple Records
1. Trigger SOS 3 times (with delays between)
2. Run "Check Database" - should show 3 records
3. History screen should list all 3 with latest first

### Test 3: After Logout/Login
1. Trigger SOS
2. Go to SOS Functions and check database
3. Logout from profile screen
4. Log in with different account
5. Trigger SOS from new account
6. Check database - should show only new account's SOS

---

## How to Share Debug Info

1. **Trigger SOS**
2. **Go to SOS Functions**
3. **Tap menu (⋮) → "Check Database"**
4. **Tap "Copy"** button
5. **Share the copied text**

This will include:
- Your User ID
- Number of records in both tables
- Latest record details
- Any error messages

---

## Next Steps to Fix

After determining the issue using steps above:

**If Issue 1 (User Not Authenticated):**
- ✅ Just log in again

**If Issue 2 (RLS Policy Blocking):**
- Need to update RLS policies in Supabase
- Will provide exact SQL

**If Issue 3 (Data Exists But Not Showing):**
- May need to check DateTime parsing in `_fetchEmergencies()`
- Or verify user_id format consistency

**If Issue 4 (Table Doesn't Exist):**
- Need to create tables in Supabase
- Will run SQL migrations

---

**Report back with:**
1. What you see in the "Check Database" popup
2. What console logs appear after triggering SOS
3. What error messages appear (if any)

This info will help us identify the exact cause!
