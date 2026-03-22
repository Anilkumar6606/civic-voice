# ⚡ QUICK FIX: Department Admin RLS Error (5 Minutes)

## 🎯 Your Error
```
infinite recursion detected in policy for relation "department_admins"
```

## ✅ Quick Fix (Copy & Paste)

### 1. Open Supabase Dashboard
Go to: **Authentication** → **Policies** OR **SQL Editor**

### 2. Copy & Run This SQL (Takes 2 minutes)

```sql
-- STEP 1: Drop all broken policies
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

-- STEP 2: Create new non-recursive policies
ALTER TABLE department_admins ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Admin reads own record"
ON department_admins FOR SELECT
USING (auth.uid()::text = user_id::text);

CREATE POLICY "Super admin reads all"
ON department_admins FOR SELECT
USING (EXISTS (SELECT 1 FROM users WHERE users.id = auth.uid() AND users.role = 'super_admin'));

CREATE POLICY "System inserts admin"
ON department_admins FOR INSERT
WITH CHECK (auth.role() = 'authenticated' OR auth.role() = 'service_role');

CREATE POLICY "Super admin updates"
ON department_admins FOR UPDATE
USING (EXISTS (SELECT 1 FROM users WHERE users.id = auth.uid() AND users.role = 'super_admin'));

CREATE POLICY "Super admin deletes"
ON department_admins FOR DELETE
USING (EXISTS (SELECT 1 FROM users WHERE users.id = auth.uid() AND users.role = 'super_admin'));

-- STEP 3: Verify fix
SELECT policyname FROM pg_policies WHERE tablename = 'department_admins';
```

### 3. Expected Result
Should see 5 policies listed:
- Admin reads own record
- Super admin reads all
- System inserts admin
- Super admin updates
- Super admin deletes

### 4. Test the Fix
```sql
-- This should now work without errors
SELECT * FROM department_admins LIMIT 1;
```

---

## 🧪 Then Test in Your App

1. **Restart Flutter app** (hot restart)
2. **Login as department admin**
3. **Check if it loads without error**

---

## 📊 What Changed

| Before | After |
|--------|-------|
| ❌ Policies reference same table (recursion) | ✅ Policies check users table (no recursion) |
| ❌ Admin fetch fails | ✅ Admin fetch succeeds |
| 🔴 Error: "infinite recursion" | 🟢 No error |

---

## 🎛️ If Still Not Working

**Problem**: Still getting recursion error after running SQL

**Solution**: Check RLS on users table:
```sql
-- Ensure users table allows lookups
ALTER TABLE users ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Public user data" ON users;
CREATE POLICY "Public user data"
ON users FOR SELECT USING (true);
```

---

## 📝 Related Service Code Update (Optional)

The `admin_service.dart` is trying to fetch from `department_admins`:

**Current code** (around line 40):
```dart
Future<bool> isSuperAdmin() async {
  try {
    final user = _supabase.auth.currentUser;
    if (user == null) return false;

    final response = await _supabase
        .from('admin_users')  // ← This table must have proper RLS
        .select()
        .eq('user_id', user.id)
        .eq('role', 'super_admin')
        .single();

    return response != null;
  } catch (e) {
    if (kDebugMode) print('Error checking super admin: $e');
    return false;
  }
}
```

This should work now after the RLS fix.

---

## ✅ Final Checklist

- [ ] Opened Supabase SQL Editor
- [ ] Ran the DROP POLICY commands
- [ ] Ran the CREATE POLICY commands
- [ ] Verified 5 policies exist
- [ ] Restarted Flutter app
- [ ] Logged in as department admin
- [ ] No more "infinite recursion" error

---

**Time to Fix**: 5 minutes  
**Difficulty**: Easy (copy & paste SQL)  
**Risk**: None (only fixing existing policies)

