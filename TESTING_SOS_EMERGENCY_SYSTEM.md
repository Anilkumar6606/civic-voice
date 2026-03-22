# SOS Emergency System - Complete Testing & Verification Guide

## Overview
This guide helps you verify that the entire SOS emergency system is working correctly:
- SOS button expands on first tap, sends on second tap
- Messages send to guardian via native SMS
- Calls go to guardian via native dialer
- Guardian phone saves to database
- SOS history displays previous alerts

---

## Prerequisites

### Before Testing, Complete These Steps:

1. **✅ Run the SQL Setup Script**
   - Open Supabase SQL Editor
   - paste the code from: `supabase/setup_sos_history_table.sql`
   - Run the query
   - Verify table creation with: `SELECT COUNT(*) FROM sos_history;`

2. **✅ Rebuild Flutter App**
   ```bash
   flutter clean
   flutter pub get
   flutter run
   ```

3. **✅ Ensure You're Authenticated**
   - Log in to the app with a valid email/password
   - Confirm you see the main app screen (not login screen)

---

## Test Flow

### Test 1: SOS Button Two-Tap Behavior ✅

**Expected Result**: First tap shows prompt, second tap sends alert

**Steps**:

1. Open app and navigate to home screen
2. Look for **circular SOS button** in orange color
3. **First tap** on SOS button
   - ✅ Button should expand from edges
   - ✅ Prompt message appears: "Tap again to send SOS"
   - ✅ Button shows animation/expansion

4. **Wait 3 seconds** without tapping again
   - ✅ Button should collapse back to original size
   - ✅ Prompt should disappear
   - ✅ System resets to waiting for tap 1 again

5. **Tap again within 3 seconds**
   - ✅ Dialog appears: "🚨 EMERGENCY SOS ALERT 🚨"
   - ✅ Message shows formatted alert
   - ✅ Two buttons: "Cancel" and "Send"
   - ✅ Location displays as Google Maps link

**Troubleshooting**:
- ❓ Button doesn't expand? Check `lib/widgets/sos_button_widget.dart` - _handleSOSButtonTap method
- ❓ Takes too long to respond? May be fetching location - be patient
- ❓ Button doesn't reset after 3s? Check _autoResetTap() logic

---

### Test 2: Guardian Phone Number Setup 📱

**Expected Result**: Guardian phone saves to app and database

**Steps**:

1. Navigate to **Settings** or **SOS Emergency History** screen
2. Find **"Guardian Phone Number"** field
   - ✅ Field should have **RED BORDER** (warning highlight)
   - ✅ Warning message below: "This number will receive emergency SMS and call"

3. Enter a valid phone number (test number):
   - Format:  `+1234567890` (with country code)
   - Or: `9876543210` (without country code)

4. Tap **"Save Guardian Phone (Local + Database)"** button
   - ✅ Snackbar appears: "✅ SOS Settings saved"
   - ✅ Phone number appears in red-bordered field

5. **Verify Persistence**:
   - Close app completely
   - Reopen app
   - Navigate back to settings
   - ✅ Guardian phone should still be there

6. **Verify in Database** (Optional):
   - Open Supabase dashboard
   - Go to **Table: profiles**
   - Find your user row
   - ✅ Column `guardian_phone` should show your number

**Troubleshooting**:
- ❓ Field is not red? Styling issue - check Widget build in sos_emergency_history_screen.dart
- ❓ Number doesn't save? Check _saveGuardianPhoneToDatabase() method
- ❓ Get error "User not authenticated"? Ensure logged in to app
- ❓ See error in database? Column might not exist - verify guardian_phone exists in profiles table

---

### Test 3: SOS Message Sending to Guardian 📧

**Expected Result**: Native SMS app opens with formatted message

**Prerequisites**:
- Guardian phone number is set (Test 2)
- Device has working cellular or SMS capability
- Phone has SMS app installed (standard on iOS/Android)

**Steps**:

1. Tap SOS button twice to show confirmation dialog
   - ✅ Dialog shows formatted message
   - ✅ Location appears as "https://maps.google.com/?q=..."
   - ✅ Timestamp shows current date/time

2. Tap **"Send"** button
   - ✅ Native SMS app **OPENS** automatically
   - ✅ Pre-filled recipient: Your guardian phone number
   - ✅ Message text includes:
     ```
     🚨 EMERGENCY SOS ALERT 🚨
     Sir/Madam, There is an emergency alert from [Your Name]
     Location: [Google Maps Link]
     Time: [Date & Time]
     ```

3. In SMS app:
   - ✅ You can review the message
   - ✅ You can edit guardian number if needed
   - ✅ Tap "Send" to deliver SMS

4. After sending SMS:
   - ✅ Return to Civic Voice app
   - ✅ Success dialog shows confirmation
   - ✅ Message appears: "SOS sent to guardian via SMS and call"

**Troubleshooting**:
- ❓ SMS app doesn't open? Check that _sendNativeSMS() is called
- ❓ Guardian phone in SMS field is wrong? Check guardian phone was properly saved
- ❓ Message format is wrong? Verify formatSOSMessage() in sos_button_widget.dart
- ❓ Get "Cannot launch sms:"? Device may not have SMS capability or phone number invalid

**Console Debug Output**:
Watch for these logs in Flutter console:
```
✅ Sending SOS to Guardian: +1234567890
✅ Opening native SMS app
📱 SMS app launched successfully
```

---

### Test 4: Emergency Call to Guardian ☎️

**Expected Result**: Native phone dialer opens

**Prerequisites**:
- Guardian phone number is set (Test 2)
- Device has working phone capability
- Phone app installed (standard on all devices)

**Steps**:

1. Tap SOS button twice to show confirmation dialog

2. Tap **"Send"** button (same as Test 3)
   - ✅ SMS app opens (as in Test 3)
   - ✅ **Simultaneously**, phone dialer should also open with guardian number
   - ✅ Shows: "Tel: +1234567890" or "Call: Guardian Name"

3. In phone app:
   - ✅ Guardian phone already filled in
   - ✅ Tap "Call" to initiate emergency call
   - ✅ Call connects to guardian

4. After call completes:
   - ✅ Return to Civic Voice app
   - ✅ Both SMS and call indicators shown in success message

**Troubleshooting**:
- ❓ Phone dialer doesn't open? Check _makeNativeCall() implementation
- ❓ Wrong number in dialer? Verify guardian phone saved correctly
- ❓ Get "Cannot launch tel:"? Phone number format might be invalid

**Expected Format for Phone Numbers**:
- ✅ `+1234567890` (with + and country code)
- ✅ `1234567890` (10 digits)
- ❌ `123-456-7890` (dashes may cause issues)
- ❌ `(123) 456-7890` (parentheses may cause issues)

---

### Test 5: SOS History Recording to Database 💾

**Expected Result**: SOS alerts are saved and can be displayed

**Steps**:

1. Complete Test 3 (send SOS message)
   - ✅ SOS sent to guardian successfully
   - ✅ App returns with success message

2. **Verify in Console**:
   - Open Flutter DevTools or console
   - Look for:
     ```
     ✅ SOS history recorded to sos_history table
     ✅ SOS record also saved to emergency_notifications table
     ✅ SOS history recorded successfully
     ```

3. **Verify in Supabase** (Optional - for advanced users):
   - Open Supabase SQL Editor
   - Run query:
     ```sql
     SELECT * FROM sos_history 
     ORDER BY created_at DESC LIMIT 1;
     ```
   - ✅ Should see your SOS record with:
     - `user_name`: Your name
     - `message`: Full SOS message
     - `recipients`: Guardian name
     - `location_url`: Google Maps link
     - `timestamp`: Alert time
     - `created_at`: When record was created

**Troubleshooting**:
- ❓ See `⚠️ sos_history table not available`? The table wasn't created or SQL setup failed
- ❓ Record count is 0? SOS may not have sent successfully - check previous tests
- ❓ See error "user_id is null"? User not properly authenticated

---

### Test 6: SOS Emergency History Display 📊

**Expected Result**: Previous SOS alerts display on history screen

**Steps**:

1. Complete Test 5 (ensure SOS is recorded to database)

2. Navigate to **"SOS Emergency History"** screen
   - Button usually in: Settings > Emergency Settings > History
   - Or dedicated menu option

3. **Initial Load**:
   - ✅ Screen loads (may take 1-2 seconds)
   - ✅ Shows list of previous SOS alerts
   - ✅ If empty: May need to tap **refresh button** (🔄 in top right)

4. **Refresh Button** (if history is empty):
   - Tap circular refresh icon in AppBar (top-right)
   - ✅ List reloads
   - ✅ Should now display your recent SOS alert
   - ✅ Shows: Date, Time, Location Link, Guardian Contact

5. **View Alert Details**:
   - Tap on any SOS alert in the list
   - ✅ Shows full details:
     - Alert time and date
     - Guardian contact info
     - Full message text
     - Location link (tap to open Google Maps)
     - Status indicator

6. **Multiple Alerts**:
   - Send another SOS alert (Tests 1-3)
   - Navigate back to history
   - ✅ Should see both alerts, newest first

**Troubleshooting**:
- ❓ History shows nothing after refresh? 
  - Tap 3-dots menu → "Check Database"
  - Console will show if records exist in sos_history table
  - If count is 0: SOS records not saving (check earlier tests)

- ❓ Old alerts showing but new ones don't?
  - Check database permissions (should be only seeing YOUR alerts)
  - Verify user_id is correct in app vs database
  - Try manual refresh again

- ❓ See error "Cannot read property 'created_at'"?
  - Database record format mismatch
  - Run SQL: `DESCRIBE sos_history;` to verify columns

**Debug Menu** (Advanced):
- On history screen, tap 3-dots menu (top-right)
- Option: "Check Database" 
- Console shows:
  ```
  ✅ sos_history table exists - Records: 2
  ✅ emergency_notifications table exists - Records: 1
  📊 Sample record: {...}
  ```
- This tells you which database tables are working

---

## End-to-End Flow Test 🎯

**Complete System Test** (Tests 1-6 combined):

```
1. App Opened & Authenticated ✅
2. Guardian Phone Set to "+1234567890" ✅
3. SOS Button Tapped Twice:
   - Message Formatted ✅
   - Location Generated ✅
   - Dialog Shown ✅
4. Send Button Pressed:
   - SMS App Opens ✅
   - Phone Dialer Opens ✅
   - SOS Records to Database ✅
5. Navigate to History Screen:
   - Recent Alert Displays ✅
   - All Details Visible ✅
   - Location Link Works ✅
6. System Ready for Production ✅
```

---

## Common Issues & Solutions

### Issue 1: SOS History Always Empty

| Symptom | Cause | Solution |
|---------|-------|----------|
| History screen blank after refresh | sos_history table doesn't exist | Run SQL setup script |
| "0 records" in debug check | No SOS alerts sent yet | Complete Test 3 first |
| See error "table not found" | Wrong table name | Verify SQL script ran successfully |
| Only old records show | New records not saving | Check SOS sending (Test 3) |

### Issue 2: Guardian Phone Not Saving

| Symptom | Cause | Solution |
|---------|-------|----------|
| Phone disappears after close | Not saving to database | Check _saveGuardianPhoneToDatabase() |
| Red border doesn't show | UI styling issue | Verify Widget code in sos_emergency_history_screen.dart |
| Database column is NULL | profiles.guardian_phone doesn't exist | Verify database schema |
| Error "permission denied" | RLS policy blocking access | Check Supabase RLS settings |

### Issue 3: SMS/Call Not Opening

| Symptom | Cause | Solution |
|---------|-------|----------|
| SMS app doesn't open | phone number invalid format | Use: +1234567890 |
| See "Cannot launch sms:" | Device/emulator limitation | Test on physical device |
| Wrong phone in SMS field | Guardian number not saved | Verify Test 2 |
| SMS opens but message blank | formatSOSMessage() failed | Check message formatting code |

### Issue 4: Location Not Working

| Symptom | Cause | Solution |
|---------|-------|----------|
| "Unknown Location" in message | Location permission denied | Accept location permission in app |
| Latitude/Longitude are 0.0 | GPS not available | Wait for GPS lock (on device) |
| No Google Maps link | LocationService failed | Check location services enabled |

---

## Verification Checklist

Print this checklist and mark off as you complete each test:

```
SOS EMERGENCY SYSTEM - VERIFICATION CHECKLIST
=============================================

Setup Phase:
☐ SQL setup script run in Supabase
☐ sos_history table exists in database
☐ Flutter app rebuilt and deployed
☐ User authenticated in app

Two-Tap Button (Test 1):
☐ First tap expands button
☐ Second tap within 3s shows message
☐ Message dialog displays correctly
☐ Button resets after 3s if no second tap

Guardian Phone (Test 2):
☐ Guardian phone field visible (RED BORDER)
☐ Phone number saves to local storage
☐ Phone number persists after app restart
☐ Phone number saves to database (profiles table)

SOS Sending (Test 3):
☐ SMS app opens with guardian phone
☐ Message formatted correctly with location
☐ Message includes timestamp
☐ Guardian receives SMS (check real phone)

Emergency Calls (Test 4):
☐ Phone dialer opens with guardian number
☐ Phone app shows correct number
☐ Call can be initiated and connected
☐ Call log shows on device

Database Recording (Test 5):
☐ Console shows "✅ SOS history recorded"
☐ Data appears in sos_history table
☐ Data appears in emergency_notifications table
☐ Timestamp and location correctly saved

History Display (Test 6):
☐ History screen loads without errors
☐ Previous alerts display in list
☐ Refresh button works
☐ Alert details show correctly
☐ Location link functional

Final Status:
☐ All tests passed
☐ System ready for production
☐ No error messages in console
☐ Database operations complete
```

---

## Production Deployment Checklist

Before deploying to production:

```
PRODUCTION READINESS
====================

Code Review:
☐ No debug print() statements in production code
☐ All error handling has try-catch blocks
☐ Location services configured for production
☐ URL schemes whitelisted in app config

Security:
☐ Guardian phone numbers encrypted at rest
☐ SOS history accessible only to user (RLS policies)
☐ No sensitive data in logs
☐ API keys properly configured

Database:
☐ sos_history table created and tested
☐ Backup implemented for sos_history table
☐ Indexes created for performance
☐ Row Level Security (RLS) enabled

Testing:
☐ All 6 tests passed
☐ Edge cases handled (no guardian phone, location denied)
☐ Network timeout scenarios tested
☐ Physical device testing completed

Documentation:
☐ User manual updated with SOS feature
☐ Admin guide includes sos_history monitoring
☐ Database schema documented
☐ Troubleshooting guide available
```

---

## Support & Next Steps

### If Tests Pass ✅
Your SOS emergency system is fully operational! 
- Monitor database for SOS alerts
- Verify guardians receive messages
- Keep system updated with latest security patches

### If Tests Fail ❌
1. Check specific test section above
2. Review console error messages
3. Verify database table exists and has correct schema
4. Ensure user is properly authenticated
5. Test on physical device (not emulator if possible)

### Questions?
- Review console output for detailed error messages
- Use "Check Database" debug menu option
- Verify database schema with: `DESCRIBE sos_history;`
- Check app logs: `flutter logs`

---

**Last Updated**: 2024
**Version**: 1.0
**Status**: Ready for Testing
