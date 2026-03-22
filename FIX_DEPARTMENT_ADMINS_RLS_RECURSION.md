# 🔧 CRITICAL FIX: Infinite Recursion in department_admins RLS Policy

## 🚨 Problem
```
PostgrestException: infinite recursion detected in policy for relation "department_admins"
```

This error occurs when an RLS policy on `department_admins` tries to access or query the same table recursively, creating a circular reference.

---

## ✅ Solution

### Step 1: Drop the Problematic Policies

Go to **Supabase Dashboard** → **SQL Editor** → **New Query** and run:

```sql
-- Drop all existing policies on department_admins to clear recursion
DROP POLICY IF EXISTS "department_admins_select_policy" ON department_admins;
DROP POLICY IF EXISTS "department_admins_insert_policy" ON department_admins;
DROP POLICY IF EXISTS "department_admins_update_policy" ON department_admins;
DROP POLICY IF EXISTS "department_admins_delete_policy" ON department_admins;
DROP POLICY IF EXISTS "Admins can read own department" ON department_admins;
DROP POLICY IF EXISTS "Admins can insert own record" ON department_admins;
DROP POLICY IF EXISTS "Admins can update own record" ON department_admins;
DROP POLICY IF EXISTS "Super admin can read all" ON department_admins;
DROP POLICY IF EXISTS "Super admin can insert" ON department_admins;
DROP POLICY IF EXISTS "Super admin can update" ON department_admins;
DROP POLICY IF EXISTS "Department admin access" ON department_admins;
DROP POLICY IF EXISTS "Enable access for department admins" ON department_admins;

-- Verify all policies are dropped
SELECT policyname FROM pg_policies WHERE tablename = 'department_admins';
```

**Expected Result**: Empty result set (no policies)

---

### Step 2: Create Non-Recursive Policies

```sql
-- Enable RLS
ALTER TABLE department_admins ENABLE ROW LEVEL SECURITY;

-- Policy 1: Department Admin can read their own record
CREATE POLICY "Department admin can read own"
ON department_admins
FOR SELECT
USING (auth.uid()::text = user_id::text);

-- Policy 2: Super Admin can read all department_admins
CREATE POLICY "Super admin can read all"
ON department_admins
FOR SELECT
USING (
  EXISTS (
    SELECT 1 FROM users 
    WHERE users.id = auth.uid()
    AND users.role = 'super_admin'
  )
);

-- Policy 3: System can INSERT new admin records
CREATE POLICY "System can insert admin records"
ON department_admins
FOR INSERT
WITH CHECK (
  auth.role() = 'authenticated' 
  OR auth.role() = 'service_role'
);

-- Policy 4: Super Admin can UPDATE admin records
CREATE POLICY "Super admin can update admin records"
ON department_admins
FOR UPDATE
USING (
  EXISTS (
    SELECT 1 FROM users 
    WHERE users.id = auth.uid()
    AND users.role = 'super_admin'
  )
);

-- Policy 5: Super Admin can DELETE admin records
CREATE POLICY "Super admin can delete admin records"
ON department_admins
FOR DELETE
USING (
  EXISTS (
    SELECT 1 FROM users 
    WHERE users.id = auth.uid()
    AND users.role = 'super_admin'
  )
);

-- Verify policies created
SELECT policyname, permissive, cmd FROM pg_policies 
WHERE tablename = 'department_admins'
ORDER BY policyname;
```

**Expected output:**
```
policyname                              | permissive | cmd
----------------------------------------|------------|-----
Department admin can read own           | t          | SELECT
Super admin can read all                | t          | SELECT
System can insert admin records         | t          | INSERT
Super admin can update admin records    | t          | UPDATE
Super admin can delete admin records    | t          | DELETE
```

---

### Step 3: Check users Table RLS (Required for Policy to Work)

The policies reference the `users` table, so ensure it has proper RLS:

```sql
-- Check if users table RLS is enabled
SELECT schemaname, tablename, rowsecurity 
FROM pg_tables 
WHERE tablename = 'users';

-- Enable RLS on users if not already
ALTER TABLE users ENABLE ROW LEVEL SECURITY;

-- Create basic users RLS policies if missing
DROP POLICY IF EXISTS "Users can read public data" ON users;
DROP POLICY IF EXISTS "Users can read own profile" ON users;

CREATE POLICY "Users can read public data"
ON users
FOR SELECT
USING (true);

CREATE POLICY "Users can read own profile"
ON users
FOR SELECT
USING (auth.uid()::text = id::text);

-- Verify users has RLS enabled
SELECT policyname FROM pg_policies WHERE tablename = 'users';
```

---

### Step 4: Test the Fix

```sql
-- Test 1: Query as an authenticated user (should show their own admin record)
SELECT id, user_id, department_id, email FROM department_admins 
WHERE user_id = auth.uid()::text;

-- Test 2: Try inserting a test record (should work)
INSERT INTO department_admins 
  (id, user_id, department_id, email, role, phone, assigned_at)
VALUES 
  (gen_random_uuid(), auth.uid()::text, (SELECT id FROM departments LIMIT 1)::uuid, 'test@test.com', 'admin', '+1234567890', now())
ON CONFLICT DO NOTHING;

-- Test 3: Verify it was inserted
SELECT * FROM department_admins WHERE email = 'test@test.com';

-- Test 4: Clean up test record
DELETE FROM department_admins WHERE email = 'test@test.com';
```

---

## 🔍 Understanding the Fix

### Why the Original Failed
The problematic policy likely looked like:
```sql
-- ❌ THIS CAUSES RECURSION
CREATE POLICY "read_own" ON department_admins
FOR SELECT
USING (
  user_id = (SELECT user_id FROM department_admins WHERE id = auth.uid())
);
-- When this policy executes, it tries to SELECT from department_admins,
-- which triggers the policy again = infinite recursion!
```

### Why This Works
New policies avoid circular references:
```sql
-- ✅ NO RECURSION - Looks in users table instead
CREATE POLICY "Super admin can read all"
ON department_admins
FOR SELECT
USING (
  EXISTS (
    SELECT 1 FROM users  -- Different table!
    WHERE users.id = auth.uid()
    AND users.role = 'super_admin'
  )
);
```

---

## ✅ Verification Checklist

After running the SQL above, verify:

- [ ] All old policies dropped
- [ ] 5 new policies created successfully
- [ ] No errors in SQL output
- [ ] Test query returns results
- [ ] App can fetch department admin info
- [ ] No more "infinite recursion" errors

---

## 🚀 Next Steps

1. **Run the SQL** (Steps 1-3 above)
2. **Test in app**: Login as department admin
3. **Check logs**: Should see successful fetch
4. **Verify**: Department dashboard loads without errors

---

## 💾 If You Want to Save This Fix

Copy this to your Supabase SQL Editor as a saved query:

**Name**: `FIX_DEPARTMENT_ADMINS_RLS_RECURSION`

**Description**: Fixes infinite recursion in department_admins RLS policies

---

## 🆘 Still Having Issues?

If you still get errors after this fix:

1. **Check RLS is enabled**: `SELECT rowsecurity FROM pg_tables WHERE tablename = 'department_admins';`
2. **Verify user_id column type**: `SELECT column_name, data_type FROM information_schema.columns WHERE table_name = 'department_admins' AND column_name = 'user_id';`
3. **Run diagnostic query**:
   ```sql
   -- Show all policies, their conditions, and potential issues
   SELECT 
       policyname,
       cmd,
       quals::text,
       with_check::text
   FROM pg_policies 
   WHERE tablename = 'department_admins'
   ORDER BY policyname;
   ```

---

## 📞 Additional Resources

- [Supabase RLS Documentation](https://supabase.com/docs/guides/auth/row-level-security)
- [PostgreSQL Row Security Policies](https://www.postgresql.org/docs/current/ddl-rowsecurity.html)
- [Debugging RLS Issues](https://supabase.com/docs/guides/auth/troubleshooting)
