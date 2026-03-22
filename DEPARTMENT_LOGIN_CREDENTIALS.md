# Department Admin Login Credentials

## Test Department Admin Accounts

### Quick Reference Table

| Department | Email | Password | Status |
|-----------|-------|----------|--------|
| Water Resources | water@civicvoice.com | Anil@6606. | Active |
| Transport & Traffic | traffic@civicvoice.com | Anil@6606. | Active |
| Health & Sanitation | health@civicvoice.com | Anil@6606. | Active |
| Power & Energy | power@civicvoice.com | Anil@6606. | Active |
| Law & Order | law@civicvoice.com | Anil@6606. | Active |
| Environment | environment@civicvoice.com | Anil@6606. | Active |
| Public Works | works@civicvoice.com | Anil@6606. | Active |
| Rural & Urban Development | development@civicvoice.com | Anil@6606. | Active |

---

## Primary Super Admin Account

| Field | Value |
|-------|-------|
| Email | `admin@gmail.com` |
| Password | `Admin123!` |
| Role | Super Admin |
| Access | Full system access |

---

## Login Information

### For Department Admin Portal

**Access Method:**
1. Open the app → Main Sign In page
2. Select **"Department Login"** section
3. Enter your **Department Email**
4. Enter your **Password**
5. Select your **Department** from the dropdown
6. Click **"LOGIN AS DEPARTMENT ADMIN"**

**Available Departments in Dropdown:**
- Water Resources
- Power & Energy
- Health & Sanitation
- Transport & Traffic
- Law & Order
- Environment
- Public Works
- Rural & Urban Development

### For Super Admin

**Access Method:**
1. Open the app → Main Sign In page
2. Click **"Admin Login"** button
3. Enter: `admin@gmail.com`
4. Enter: `Admin123!`
5. Click **"LOGIN"**

---

## Creating New Department Admins

### Method 1: Through Registration UI

1. On Sign In page, click **"Request Department Access"**
2. Fill in:
   - Full Name (min 3 characters)
   - Department Email (valid format)
   - Select Department (dropdown)
   - Password (min 6 characters)
   - Confirm Password
3. Check "I agree to terms..." checkbox
4. Click **"REQUEST DEPARTMENT ACCESS"**
5. Wait for Super Admin approval
6. Once approved, use registered email/password to login

### Method 2: Direct SQL Setup (After User Registration)

```sql
-- After user signs up, insert them as department admin
INSERT INTO public.department_admins (user_id, email, full_name, department, status)
SELECT 
  id,
  email,
  COALESCE(raw_user_meta_data->>'full_name', 'Admin Name'),
  'Water Resources', -- Replace with appropriate department
  'active'
FROM auth.users
WHERE email = 'newadmin@example.com' -- Replace with actual email
ON CONFLICT (email) DO UPDATE SET status = 'active';

-- Update user metadata with department_admin role
UPDATE auth.users
SET raw_user_meta_data = raw_user_meta_data || '{"role": "department_admin"}'::jsonb
WHERE email = 'newadmin@example.com';
```

---

## Department-to-Report Category Mapping

| Department | Manages Reports About |
|-----------|----------------------|
| **Water Resources** | Water problems, pipelines, water supply |
| **Power & Energy** | Electricity, utilities, power issues |
| **Health & Sanitation** | Waste, sanitation, health issues |
| **Transport & Traffic** | Traffic, transport, roads, vehicles |
| **Law & Order** | Security, safety, law enforcement |
| **Environment** | Environmental issues, pollution |
| **Public Works** | Infrastructure, roads, buildings, maintenance |
| **Rural & Urban Development** | Development, infrastructure, urban planning |

---

## What Department Admins See

✅ Their department name in the header  
✅ Only reports relevant to their department  
✅ Reporter details:
   - Name
   - Email address
   - Reward Points (⭐ badge)

✅ Report category badge (WATER, TRAFFIC, etc.)  
✅ Filter options: All, Accepted, Initiated, Processing, Finished  
✅ Actions: Accept, Initiate, Process, Finish

---

## Quick Test Steps

### Test 1: Create a Water Report (as regular user)
1. Log in as regular user
2. Create report:
   - Category: **Water**
   - Title: "Water pipeline leak"
   - Description: "Leak on Main Street"

### Test 2: Log in as Water Admin
1. Go to Sign In page → **Department Login**
2. Enter: `water@civicvoice.com` / `Anil@6606.`
3. Select: **Water Resources**
4. 🎉 You should see:
   - Header: "Water Admin - **Water Resources Department**"
   - Your water report with reporter's name, email, points
   - Category badge: **WATER**

### Test 3: Verify Department Segmentation
1. Create another report as user with Category: **Traffic**
2. Log in as Water Admin again
3. ✅ You should **NOT** see the traffic report (only water-related)

---

## Security Notes

⚠️ **IMPORTANT:**
- Change default password after first login
- Use strong, unique passwords for all accounts
- These are test credentials - replace with production emails before deployment
- Super Admin account should have special protection
- Never share credentials outside authorized personnel

---

## Troubleshooting

### "Invalid Credentials" Error
- Double-check email spelling
- Verify password is correct
- Ensure account status is "active" in database

### Department Not Showing
- Verify user is marked as "active" status in `department_admins` table
- Check that role is set to "department_admin" in user metadata

### Can't See Reports
- Verify report category matches department assignment
- Check that report is not filtered by status
- Ensure user is assigned to correct department

---

## Database Setup

Run these SQL scripts to set up the database structure:

1. **[COMPLETE_DATABASE_SETUP.sql](COMPLETE_DATABASE_SETUP.sql)** - Creates all tables and policies
2. **[setup_department_admins.sql](setup_department_admins.sql)** - Sets up department admin system

In Supabase:
1. Go to **SQL Editor**
2. Copy the script contents
3. Click **RUN**
4. Verify tables are created

---

**Last Updated:** March 2, 2026
**System Version:** Civic Voice Production
