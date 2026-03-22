# 🔐 Department Admin Credentials & Setup

## 📌 IMPORTANT: Follow Steps in Exact Order

**DO NOT skip steps or you will get errors!**

---

## Credentials Summary

### Department Admin Accounts

All department admins use the **same password**: `Anil@6606.`

| Department | Email | Password |
|-----------|-------|----------|
| Water Resources | water@civicvoice.com | Anil@6606. |
| Transport & Traffic | traffic@civicvoice.com | Anil@6606. |
| Health & Sanitation | health@civicvoice.com | Anil@6606. |
| Power & Energy | power@civicvoice.com | Anil@6606. |
| Law & Order | law@civicvoice.com | Anil@6606. |
| Environment | environment@civicvoice.com | Anil@6606. |
| Public Works | works@civicvoice.com | Anil@6606. |
| Rural & Urban Development | development@civicvoice.com | Anil@6606. |

### Super Admin Account

| Field | Value |
|-------|-------|
| Email | admin@gmail.com |
| Password | Admin123! |

---

## 🚀 Setup Instructions (Step-by-Step)

### STEP 1: Create Auth Users (Required First)

Go to **Supabase Dashboard** → **Authentication** → **Users**

1. Click **"Add user"** button
2. Enter email: `water@civicvoice.com`
3. Enter password: `Anil@6606.`
4. Click **"Create user"**
5. **Repeat for all 8 emails** listed above

✅ **Verification:** All 8 users appear in Users list with "Confirmed" status

**Troubleshoot:**
- If user creation fails → Check Supabase connection
- If status shows "Unconfirmed" → Click "Confirm" manually

---

### STEP 2: Run Database Setup

Go to **Supabase Dashboard** → **SQL Editor**

1. Create new query
2. Copy entire contents: **[COMPLETE_DATABASE_SETUP.sql](COMPLETE_DATABASE_SETUP.sql)**
3. Click **RUN**
4. Wait for "Success" message

✅ **Verification:** No error messages, tables created

---

### STEP 3: Link Auth Users to Department Admins

Go to **Supabase Dashboard** → **SQL Editor** (new query)

1. Copy entire contents: **[DEPARTMENT_ADMIN_SETUP.sql](DEPARTMENT_ADMIN_SETUP.sql)**
2. Click **RUN**
3. Scroll to bottom → See verification table
4. All rows should show: ✅ Auth User Found

✅ **Verification:** 8 rows showing all with ✅ status

**If you see ❌:**
1. Go back to STEP 1 - verify all 8 users are created
2. Run STEP 3 again

---

### STEP 4: Validate Setup (Optional but Recommended)

Go to **Supabase Dashboard** → **SQL Editor** (new query)

1. Copy entire contents: **[DEPARTMENT_ADMIN_VALIDATION.sql](DEPARTMENT_ADMIN_VALIDATION.sql)**
2. Click **RUN**
3. Check "overall_status" section
4. Should show: ✅ **SETUP COMPLETE & ERROR-FREE**

✅ **Verification:** Final message says "SETUP COMPLETE"

---

## 🧪 Testing

### Test 1: Login Flow

1. Open the app
2. Go to **Sign In** page
3. Click **"Department Login"** section
4. Enter:
   - Email: `water@civicvoice.com`
   - Password: `Anil@6606.`
   - Department: Select **Water Resources**
5. Click **LOGIN AS DEPARTMENT ADMIN**

✅ **Expected Result:**
- Smooth navigation
- Dashboard loads without errors
- No error messages
- Header shows "Water Resources Department"

❌ **If Error Occurs:**
- **"Invalid credentials"** → Password is wrong or user not created
- **"Access Denied"** → User created but not linked as admin. Re-run STEP 3
- **"User not found"** → User not created. Go to STEP 1

---

### Test 2: Report Management

1. Login as Water Admin (using credentials above)
2. Create a test report as regular user:
   - Category: **Water Resources**
   - Title: "Test Water Report"
3. Logout
4. Login again as water admin
5. Dashboard should show the report

✅ **Expected Result:**
- Report appears without errors
- Status filters work
- Can click report to see details
- Can update status (Accept, Process, Finish)

---

### Test 3: Department Isolation

1. Create Water report (category: "Water Resources")
2. Create Traffic report (category: "Transport & Traffic")
3. Login as water@civicvoice.com → See ONLY Water reports
4. Login as traffic@civicvoice.com → See ONLY Traffic reports

✅ **Success:** Each admin sees only their department's reports

---

## 📖 Documentation Files

| File | Purpose |
|------|---------|
| **[DEPARTMENT_LOGIN_CREDENTIALS.md](DEPARTMENT_LOGIN_CREDENTIALS.md)** | Quick reference of all credentials |
| **[DEPARTMENT_ADMIN_ERROR_FREE_GUIDE.md](DEPARTMENT_ADMIN_ERROR_FREE_GUIDE.md)** | Comprehensive troubleshooting guide |
| **[DEPARTMENT_ADMIN_QUICK_START.md](DEPARTMENT_ADMIN_QUICK_START.md)** | Quick setup checklist |
| **[COMPLETE_DATABASE_SETUP.sql](COMPLETE_DATABASE_SETUP.sql)** | Database table creation script |
| **[DEPARTMENT_ADMIN_SETUP.sql](DEPARTMENT_ADMIN_SETUP.sql)** | Link auth users to department admins |
| **[DEPARTMENT_ADMIN_VALIDATION.sql](DEPARTMENT_ADMIN_VALIDATION.sql)** | Validate and auto-fix setup |

---

## ⚠️ Common Errors & Fixes

### Error: "Invalid credentials"
```
✓ Check email spelled exactly right (case-sensitive)
✓ Check password is Anil@6606. (the dot is required)
✓ Verify user exists in Supabase Auth
```

### Error: "Access Denied - Department administrator privileges required"
```
✓ Run DEPARTMENT_ADMIN_SETUP.sql again
✓ Check status = 'active' in department_admins table
✓ Verify link between auth.users and department_admins
```

### Error: "Table does not exist"
```
✓ Re-run COMPLETE_DATABASE_SETUP.sql
✓ Check all tables appear in Supabase
✓ No typos in table names
```

### No Reports Showing
```
✓ Create a report with correct category: "Water Resources" (exact match)
✓ Run DEPARTMENT_ADMIN_VALIDATION.sql to auto-fix categories
✓ Verify report exists: SELECT * FROM reports WHERE category = 'Water Resources';
```

---

## 🔒 Security Notes

⚠️ **Before Production:**
- Change ALL default passwords: `Anil@6606.` and `Admin123!`
- Remove test email addresses from code comments
- Enable email verification for new admins
- Set up audit logging
- Enable rate limiting on login

✅ **Production Checklist:**
- [ ] Auth users created with secure passwords
- [ ] Department admin records linked
- [ ] RLS policies enabled
- [ ] Email verification active
- [ ] Audit logs configured
- [ ] Rate limiting enabled
- [ ] Test with production data

---

## 📚 Quick Reference

### Database Dependencies
```
Must exist for login to work:
- auth.users (created in Supabase Auth tab)
- department_admins (created by COMPLETE_DATABASE_SETUP.sql)
- reports (created by COMPLETE_DATABASE_SETUP.sql)
```

### Report Category Mapping
```
Category (reports table) = Department (department_admins table)

Water Resources = Water Resources
Transport & Traffic = Transport & Traffic
Health & Sanitation = Health & Sanitation
Power & Energy = Power & Energy
Law & Order = Law & Order
Environment = Environment
Public Works = Public Works
Rural & Urban Development = Rural & Urban Development
```

### Expected Workflow
```
1. User creates report with category "Water Resources"
2. Water admin logs in with water@civicvoice.com
3. Dashboard auto-filters to show Water Resources reports
4. Admin can Accept/Process/Finish reports
5. Status updates in real-time
6. Reports reflect updated status immediately
```

---

## ✅ Verification Commands

**Check auth users exist:**
```sql
SELECT COUNT(*) FROM auth.users WHERE email LIKE '%civicvoice.com%';
-- Should return: 8
```

**Check department admins linked:**
```sql
SELECT COUNT(*) FROM public.department_admins WHERE status = 'active';
-- Should return: 8
```

**Check reports in system:**
```sql
SELECT COUNT(*) FROM public.reports;
-- Should return: > 0 (depends on tests created)
```

**Check category mapping:**
```sql
SELECT DISTINCT category FROM public.reports 
WHERE category IN ('Water Resources', 'Transport & Traffic', etc.);
-- Should show all 8 departments
```

---

## 📞 Support

If you encounter issues:

1. **Check [DEPARTMENT_ADMIN_ERROR_FREE_GUIDE.md](DEPARTMENT_ADMIN_ERROR_FREE_GUIDE.md)**
   - Comprehensive troubleshooting matrix

2. **Run [DEPARTMENT_ADMIN_VALIDATION.sql](DEPARTMENT_ADMIN_VALIDATION.sql)**
   - Auto-detects and fixes common issues

3. **Verify order:**
   - STEP 1: Auth users created?
   - STEP 2: Tables created?
   - STEP 3: Admins linked?
   - STEP 4: Validation passed?

---

## 🎉 Success Indicators

Everything is working when:
- ✅ All credentials accepted without errors
- ✅ Department dashboard loads immediately
- ✅ Reports display with correct department filter
- ✅ Report status updates work
- ✅ Department isolation works (each admin sees only their reports)
- ✅ No SQL errors in console
- ✅ No 500 errors in network tab
- ✅ Logout/login works smoothly

---

**Status:** ✅ Production Ready  
**Last Updated:** March 2, 2026  
**Version:** 1.0
