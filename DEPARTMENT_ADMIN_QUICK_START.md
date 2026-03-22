# 🚀 DEPARTMENT ADMIN QUICK START

## CRITICAL: Run This SQL First!

**Before testing department admin login**, you MUST:

1. **Create Auth Users:**
   - Go to Supabase Dashboard → **Authentication** → **Users**
   - Create 8 users with password `Anil@6606.`:
     - water@civicvoice.com
     - traffic@civicvoice.com
     - health@civicvoice.com
     - power@civicvoice.com
     - law@civicvoice.com
     - environment@civicvoice.com
     - works@civicvoice.com
     - development@civicvoice.com

2. **Run Setup Script:**
   - Open **Supabase Dashboard** → **SQL Editor**
   - Copy contents of **[DEPARTMENT_ADMIN_SETUP.sql](DEPARTMENT_ADMIN_SETUP.sql)**
   - Click **RUN**

This creates department admin records and ensures everything works properly.

---

## Create Your First Department Admin

### Step 1: Log In Using Credentials

1. Open the app → Go to **Sign In**
2. Click **Department Login**
3. Fill in:
   - Email: `water@civicvoice.com`
   - Password: `Anil@6606.`
   - Department: Select **Water Resources**
4. Click **LOGIN AS DEPARTMENT ADMIN**

### Step 2: If Manual Setup Needed

If you need to add a new department admin manually:

```sql
-- First create auth user in Supabase Dashboard
-- Then run this SQL:

INSERT INTO public.department_admins (user_id, email, full_name, department, status)
SELECT 
  id,
  email,
  COALESCE(raw_user_meta_data->>'full_name', 'Water Admin'),
  'Water Resources', -- Choose your department
  'active'
FROM auth.users
WHERE email = 'water@civicvoice.com' -- Your admin email
ON CONFLICT (email) DO UPDATE SET status = 'active';

-- Set role in user metadata
UPDATE auth.users
SET raw_user_meta_data = raw_user_meta_data || '{"role": "department_admin"}'::jsonb
WHERE email = 'water@civicvoice.com';
```

---

## 📋 Department → Report Category Mapping

| Department | Sees Reports About |
|-----------|-------------------|
| **Water Resources** | Water problems |
| **Power & Energy** | Electricity, utilities |
| **Health & Sanitation** | Waste, sanitation, health |
| **Transport & Traffic** | Traffic, transport, roads |
| **Law & Order** | Security, safety |
| **Environment** | Environmental issues |
| **Public Works** | Infrastructure, roads, buildings |
| **Rural & Urban Development** | Development, infrastructure |

---

## What You'll See as Department Admin

✅ **Your department name** in the header  
✅ **Only reports relevant to your department**  
✅ **Reporter details:**
   - Name
   - Email address
   - Points (⭐ with yellow badge)

✅ **Report category badge** (WATER, TRAFFIC, etc.)  
✅ **Filter options** (All, Accepted, Initiated, Processing, Finished)  
✅ **Actions:** Accept, Initiate, Process, Finish

---

## 🧪 Quick Test

### Test 1: Create Water Report (as regular user)
1. Log in as regular user
2. Create report:
   - Category: **Water Resources**
   - Title: "Water pipeline leak"
   - Description: "Leak on Main Street"

### Test 2: Log in as Water Admin
1. Go to Sign In → **Department Login**
2. Enter:
   - Email: `water@civicvoice.com`
   - Password: `Anil@6606.`
   - Department: **Water Resources**
3. 🎉 You should see:
   - Header: "Water Resources Department"
   - Your water report with reporter's name, email, points
   - Category badge: **Water Resources**

### Test 3: Verify Filtering Works (Error-Free)
1. Create another report as user with Category: **Transport & Traffic**
2. Log in as Water Admin again
3. ✅ You should **NOT** see the traffic report (only Water Resources reports)
4. Log out and log in as Traffic Admin:
   - Email: `traffic@civicvoice.com`
   - Password: `Anil@6606.`
   - Department: **Transport & Traffic**
5. ✅ Now you should see ONLY the traffic report
4. You should **only** see water-related reports

---

## ❌ Troubleshooting

### Error: "Could not find table 'public.department_admins'"
**→ Run COMPLETE_DATABASE_SETUP.sql first!**

### Error: "Access Denied"
**→ Check if user has department_admin role:**
```sql
SELECT email, raw_user_meta_data->>'role' as role 
FROM auth.users 
WHERE email = 'your-email@test.com';
```

If NULL, run:
```sql
UPDATE auth.users
SET raw_user_meta_data = raw_user_meta_data || '{"role": "department_admin"}'::jsonb
WHERE email = 'your-email@test.com';
```

### Not Seeing Any Reports
**→ Create test report with matching category:**
```sql
INSERT INTO reports (user_id, user_name, user_email, title, description, category, status, address)
SELECT 
  id, 
  'Test User', 
  email, 
  'Test Water Issue', 
  'Testing water department filtering', 
  'water', 
  'submitted', 
  '123 Test Street'
FROM auth.users 
LIMIT 1;
```

---

## 📚 Full Documentation

For complete details, see:
- **[COMPLETE_DATABASE_SETUP.sql](COMPLETE_DATABASE_SETUP.sql)** - Database setup
- **[TROUBLESHOOTING_FIXES.md](TROUBLESHOOTING_FIXES.md)** - Error fixes

---

**Ready to go! 🚀** Run the SQL, create an admin, and start managing department reports!
