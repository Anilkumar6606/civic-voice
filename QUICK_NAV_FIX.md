# ⚡ QUICK ACTION: Feed/Home Page Navigation (5 Minutes)

## 🎯 Your Problem
```
Login successful → Stuck on loading screen → Can't see feed/home
```

## ✅ Fix in 3 Steps

### **Step 1** (2 min): Fix Database
1. Go to [Supabase Dashboard](https://app.supabase.com)
2. Click **SQL Editor**
3. Click **New Query**
4. **Paste this entire SQL block** (copy from below):

```sql
DROP POLICY IF EXISTS "department_admins_select_policy" ON department_admins;
DROP POLICY IF EXISTS "department_admins_insert_policy" ON department_admins;
DROP POLICY IF EXISTS "department_admins_update_policy" ON department_admins;
DROP POLICY IF EXISTS "Admins can read own department" ON department_admins;
DROP POLICY IF EXISTS "Admins can insert own record" ON department_admins;
DROP POLICY IF EXISTS "Admins can update own record" ON department_admins;
DROP POLICY IF EXISTS "Super admin can read all" ON department_admins;
DROP POLICY IF EXISTS "Super admin can insert" ON department_admins;
DROP POLICY IF EXISTS "Super admin can update" ON department_admins;
DROP POLICY IF EXISTS "Department admin access" ON department_admins;
DROP POLICY IF EXISTS "Enable access for department admins" ON department_admins;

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

SELECT policyname FROM pg_policies WHERE tablename = 'department_admins';
```

5. Click **Run** (▶️ button)
6. **Verify**: You should see 5 policies listed

### **Step 2** (1 min): Restart App
```bash
# In VS Code terminal:
flutter clean
flutter pub get
flutter run
```

OR just press **R** (hot restart) in Flutter terminal

### **Step 3** (0 min): Test
1. **Login** with your email
2. **Expect**: Home/Feed page loads ✅
3. **Should NOT see**: Loading screen forever ❌

---

## 🎯 Expected Result

| Before | After |
|--------|-------|
| ❌ Loading forever | ✅ Home page in 2 seconds |
| ❌ Can't access feed | ✅ Feed loads fully |
| ❌ RLS error | ✅ No recursion error |

---

## 🧪 Quick Check

After fix, you should see in Flutter logs:
```
✅ User logged in: anilkumar@gmail.com
✅ Still checking admin status, but allowing home screen to load
```

NOT:
```
❌ infinite recursion detected in policy
```

---

## 📝 What Changed

| What | Why |
|-----|-----|
| **SQL**: Fixed RLS | Removed recursive policy |
| **Code**: Added timeout | Prevents app freezing |
| **Code**: Show home immediately | Don't wait for admin check |

---

## ✅ Done?

- [ ] SQL executed in Supabase
- [ ] 5 policies listed
- [ ] App restarted
- [ ] Logged in successfully
- [ ] Can see feed/home page

---

**Time**: 5 minutes  
**Files**: 1 SQL script + app restart  
**Result**: Full navigation ✅

