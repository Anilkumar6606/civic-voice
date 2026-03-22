# SOS Emergency History Table Setup Guide

## Overview
The app saves SOS alerts to a `sos_history` table in Supabase. This table stores all emergency contacts, timestamps, and location data. Follow these steps to set up the table in your Supabase database.

## Prerequisites
- Supabase project created and connected to your Flutter app
- Admin access to your Supabase dashboard
- SQL script file: `supabase/setup_sos_history_table.sql`

## Step-by-Step Setup

### Step 1: Open Supabase SQL Editor
1. Go to [supabase.com](https://supabase.com) and log in
2. Select your **Civic Voice** project
3. Click on **SQL Editor** in the left sidebar
4. Click **New Query** button

### Step 2: Copy and Run the SQL Script
1. Open the file: `supabase/setup_sos_history_table.sql`
2. Copy the entire SQL code
3. Paste it into the Supabase SQL editor
4. Click the **Run** button (or press `Ctrl+Enter`)

### Step 3: Verify Table Creation
You should see this message:
```
setup_status
SOS History table setup complete!
```

If you see an error, check:
- ❓ Are you logged into the correct Supabase project?
- ❓ Do you have admin permissions?
- ❓ Are there any authentication errors?

### Step 4: Verify in Supabase Dashboard
1. Go to **Database** section in left sidebar
2. In the **Tables** dropdown, find **sos_history**
3. You should see columns:
   - `id` (UUID)
   - `user_id` (UUID)
   - `user_name` (Text)
   - `user_phone` (Text)
   - `message` (Text)
   - `recipients` (Text)
   - `location_url` (Text)
   - `timestamp` (Text)
   - `created_at` (Auto timestamp)
   - `updated_at` (Auto timestamp)

## What This Table Does

✅ **Stores SOS Alerts**: Every time user taps SOS button and sends to guardian
✅ **Tracks Timeline**: Records exact timestamp of each emergency
✅ **Security**: Each user can only view their own SOS history (Row Level Security enabled)
✅ **Performance**: Includes indexes for fast querying
✅ **Location Data**: Stores Google Maps URL for emergency location
✅ **Guardian Info**: Saves guardian contact name and message sent

## How the App Uses This Table

When user taps SOS button:
```
1. App generates SOS message with location and timestamp
2. App sends SMS to guardian phone number (native SMS app)
3. App makes call to guardian phone number (native dialer)
4. App records the alert to sos_history table:
   - Who (user_name, user_phone)
   - What (message, recipients)
   - Where (location_url with Google Maps link)
   - When (timestamp)
5. User can view all previous alerts in "SOS Emergency History" screen
```

## Testing the Setup

### Test 1: Verify Table Exists
In SQL Editor, run:
```sql
SELECT COUNT(*) as sos_count FROM sos_history;
```
Should return: `0` (empty table - ready for alerts)

### Test 2: Verify Security is Working
In SQL Editor, run:
```sql
SELECT * FROM sos_history;
```
Should return: Empty or only your own records (if you've tested)

### Test 3: Create Test SOS Record
In SQL Editor, run:
```sql
INSERT INTO sos_history (user_id, user_name, user_phone, message, recipients, location_url, timestamp)
VALUES (
  auth.uid(),  -- Your authenticated user ID
  'Test User',
  '+1234567890',
  '🚨 EMERGENCY SOS ALERT 🚨 Test Alert',
  'Guardian Name',
  'https://maps.google.com/?q=37.7749,-122.4194',
  '2024-01-15 14:30:00'
);
```

Then verify with:
```sql
SELECT * FROM sos_history ORDER BY created_at DESC LIMIT 1;
```

## Troubleshooting

### Issue: "Table or view not found" error
**Solution**: The table creation failed. Copy the SQL script and try running it again. Check for any SQL syntax errors.

### Issue: "Permission denied" error
**Solution**: You may not have admin permissions. Ask the project owner to run the SQL script.

### Issue: SOS button works but history doesn't show
**Solution**: 
1. Check that user is authenticated (logged in)
2. Tap the refresh button on "SOS Emergency History" screen
3. Check the debug menu: tap 3-dots menu → "Check Database"
4. Look at console output to see if records exist

### Issue: Can't see the sos_history table in Supabase dashboard
**Solution**:
1. Refresh the Supabase page (F5 or browser refresh)
2. Check that you're in the correct database/project
3. Try hiding then showing tables in the sidebar

## Next Steps

After creating the table:
1. ✅ Deploy your Flutter app with the updated SOS code
2. ✅ Log in to app and save guardian phone number
3. ✅ Test SOS button - should save to database
4. ✅ Check SOS Emergency History screen - should show alerts after refresh
5. ✅ Monitor console with "Check Database" option if any issues

## Support

If you encounter issues:
1. Check the console output from the app
2. Use the "Check Database" debug menu option
3. Verify table exists in Supabase dashboard
4. Ensure Row Level Security (RLS) is not blocking your user
5. Check that `created_at` timestamp is reasonable (not null or in year 2000)

## Schema Reference

| Column | Type | Purpose |
|--------|------|---------|
| `id` | UUID | Unique alert identifier |
| `user_id` | UUID | Reference to authenticated user |
| `user_name` | VARCHAR(255) | Name of person sending alert |
| `user_phone` | VARCHAR(20) | Phone number of person sending alert |
| `message` | TEXT | Full SOS message text |
| `recipients` | VARCHAR(255) | Who received the alert (guardian name) |
| `location_url` | TEXT | Google Maps link to exact location |
| `timestamp` | VARCHAR(100) | Formatted alert time |
| `created_at` | TIMESTAMP | Auto-set when record created |
| `updated_at` | TIMESTAMP | Auto-set when record updated |

---

**Setup Time**: ~2 minutes
**Status**: Ready to handle SOS emergency alerts
