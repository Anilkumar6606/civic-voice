# 🔐 IMMEDIATE FIX 2: Check & Fix RLS Policies on sos_history

## Issue Possibility
The `sos_history` table exists but is empty (0 records after SOS trigger).

This is often caused by **RLS policies blocking inserts** even though the authenticated user should be able to insert their own records.

---

## Step 1: Check Current RLS Policies

Go to **Supabase SQL Editor** and run:

```sql
-- Check what policies exist on sos_history
SELECT 
    policyname,
    permissive,
    roles,
    qual,
    with_check
FROM pg_policies
WHERE tablename = 'sos_history'
ORDER BY policyname;

-- Also check if RLS is enabled
SELECT *
FROM information_schema.tables
WHERE table_name = 'sos_history';
```

### What to Look For:
- **Should see** 3 policies: INSERT, SELECT, UPDATE
- **Roles** should include `authenticated`
- **with_check** should reference `auth.uid() = user_id`

**If you see NO policies or empty result:**
→ Policies might be missing entirely. Go to Step 2.

**If policies exist but something looks wrong:**
→ Go to Step 3 to recreate them.

---

## Step 2: Recreate RLS Policies (If Missing)

Run this SQL:

```sql
-- Drop existing policies if any
DROP POLICY IF EXISTS "Users can insert own sos_history" ON sos_history;
DROP POLICY IF EXISTS "Users can read own sos_history" ON sos_history;
DROP POLICY IF EXISTS "Users can update own sos_history" ON sos_history;

-- Ensure RLS is enabled
ALTER TABLE sos_history ENABLE ROW LEVEL SECURITY;

-- Create INSERT policy
CREATE POLICY "Users can insert own sos_history"
ON sos_history
FOR INSERT
WITH CHECK (auth.uid()::text = user_id::text);

-- Create SELECT policy
CREATE POLICY "Users can read own sos_history"
ON sos_history
FOR SELECT
USING (auth.uid()::text = user_id::text);

-- Create UPDATE policy
CREATE POLICY "Users can update own sos_history"
ON sos_history
FOR UPDATE
USING (auth.uid()::text = user_id::text)
WITH CHECK (auth.uid()::text = user_id::text);

-- Verify policies created
SELECT policyname, permissive FROM pg_policies 
WHERE tablename = 'sos_history'
ORDER BY policyname;
```

**Expected output:**
```
policyname                              | permissive
----------------------------------------|----------
Users can insert own sos_history        | t
Users can read own sos_history          | t
Users can update own sos_history        | t
```

---

## Step 3: Fix Data Type Issues (If Policies Exist But Not Working)

Sometimes the issue is UUID vs TEXT mismatch. Run:

```sql
-- Check the data types
SELECT column_name, data_type 
FROM information_schema.columns
WHERE table_name = 'sos_history' 
AND column_name IN ('id', 'user_id', 'created_at');

-- Check what type auth.uid() returns
SELECT typeof(auth.uid()),auth.uid();

-- Update policies to ensure proper casting
DROP POLICY IF EXISTS "Users can insert own sos_history" ON sos_history;
DROP POLICY IF EXISTS "Users can read own sos_history" ON sos_history;
DROP POLICY IF EXISTS "Users can update own sos_history" ON sos_history;

CREATE POLICY "Users can insert own sos_history"
ON sos_history
FOR INSERT
WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can read own sos_history"
ON sos_history
FOR SELECT
USING (auth.uid() = user_id);

CREATE POLICY "Users can update own sos_history"
ON sos_history
FOR UPDATE
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);
```

---

## Step 4: Test If RLS Is Actually Blocking

Run this test query as authenticated user:

```sql
-- Test INSERT (this will fail if RLS blocks it)
INSERT INTO sos_history 
  (id, user_id, user_name, user_phone, message, recipients, location_url, timestamp, created_at)
VALUES 
  (gen_random_uuid(), auth.uid(), 'Test User', '+1234567890', 'Test message', 'Guardian', 'https://maps.google.com', '2024-01-15T10:30:00', now());

-- If insert worked, check it
SELECT COUNT(*) as records_found FROM sos_history WHERE user_id = auth.uid();

-- Clean up (delete test record)
DELETE FROM sos_history WHERE user_name = 'Test User';
```

**Possible Results:**
- ✅ Insert successful + query shows 1 = **RLS is working**
- ❌ Error: "violates row level security policy" = **RLS blocking**
- ❌ Error: "permission denied" = **Policies missing**

---

## What This Means

| Result | Cause | Next Step |
|--------|-------|-----------|
| Insert succeeds | RLS is working correctly | Issue is elsewhere (SOS not triggered) |
| RLS policy error | Policies blocking inserts | Recreate step 2 |
| Permission error | No policies | Set policies step 2 |

---

## After Running These Checks

1. **Send me the output** of the policy check query
2. **Apply the appropriate fix** (Step 2 or 3)
3. **Go back to app**
4. **Trigger SOS again**
5. **Run Check Database** again
6. **Records should now increase from 0 to 1**

---

## Summary

**Do This Now:**
1. ✅ Run SQL query to check current policies
2. ✅ Share output with me
3. ✅ Based on output, apply Step 2 or Step 3
4. ✅ Test SOS again
5. ✅ Verify records appear

**Time needed:** 5-10 minutes

**Let me know what the policy check shows!**
