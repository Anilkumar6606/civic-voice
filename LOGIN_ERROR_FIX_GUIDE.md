# 🔧 CivicVoice Login Error - Diagnostic & Fix Guide

## 📌 Current Error Message
```
"An unexpected error occurred. Please try again. If the problem persists, contact support."
```

This is a **generic fallback error**, meaning the actual error doesn't match any specific authentication error cases.

---

## 🔍 Root Cause Analysis

The error occurs in `login_screen_glassmorphism.dart` when:
1. User clicks LOGIN button
2. Calls `_authService.signInWithEmail(email, password)`
3. Auth service throws an exception
4. `handleAuthException()` method returns the default generic message

---

## ✅ Diagnostic Checklist

### 1. **Supabase Connection Issue** ⚠️
**Check if Supabase is reachable:**

```dart
// The app runs this check:
final canConnect = await NetworkHelper.canConnectToSupabase(
  'https://riwqqsfbtsagorhuqtos.supabase.co',
);
```

**Fix Options:**
```
✓ Check internet connection
✓ Verify VPN/proxy settings
✓ Check firewall/network restrictions
✓ Try accessing https://riwqqsfbtsagorhuqtos.supabase.co in browser
```

### 2. **Incorrect Supabase Configuration** ⚙️
**The app uses these environment values:**

```env
SUPABASE_URL=https://riwqqsfbtsagorhuqtos.supabase.co
SUPABASE_ANON_KEY=sb_publishable_Y3pmjNw2gH6rMvbrdg6Ueg_rimRayuY
```

**From:** `.env.example` file (or hardcoded in `main.dart` as fallback)

**Verify:**
```
1. Check if .env file exists in project root
2. Confirm SUPABASE_URL matches your actual Supabase project URL
3. Confirm SUPABASE_ANON_KEY matches your actual public/anon key
4. Check for typos or extra spaces
```

### 3. **User Not Found in Database**
**The account might not exist:**

```dart
// Error trace:
signInWithEmail(email, password)
  → Supabase checks auth.users table
  → No matching user found
  → Throws error (caught as generic)
```

**Fix:**
```
1. Verify user is registered in Supabase auth
2. Check if email is confirmed (if email verification required)
3. Try creating account first (Register screen)
4. Check Supabase Dashboard → Authentication → Users
```

### 4. **RLS Policy Issues** 🔒
**Row Level Security might be blocking login:**

```sql
-- Check if users table has proper RLS policies:
SELECT * FROM pg_policies WHERE tablename = 'users';

-- Should have policies allowing:
- SELECT for authenticated users
- INSERT for new signups
- UPDATE for user profile updates
```

---

## 🛠️ Step-by-Step Fixes

### **Fix #1: Verify Network Connectivity**

```bash
# Test from computer:
ping https://riwqqsfbtsagorhuqtos.supabase.co

# Or check in Flutter:
# The app already does this - check console logs
```

**Expected Console Output:**
```
🔍 Smart connectivity check: Testing Supabase connection first...
✅ Smart connectivity: Supabase is reachable - login should work
```

**If you see:**
```
❌ Smart connectivity: No internet connection detected
```

**Solution:** Check your internet connection

---

### **Fix #2: Validate Supabase Configuration**

**Location 1:** Check if `.env` file exists
```bash
# In project root:
ls -la .env

# Should show:
# -rw-r--r--  .env  (if it exists)
```

**Location 2:** Check `main.dart` for fallback configuration
```dart
// File: lib/main.dart
final supabaseUrl =
    dotenv.env['SUPABASE_URL'] ??
    'https://riwqqsfbtsagorhuqtos.supabase.co';  // ← Fallback URL
```

**To Fix:**
```
1. Copy .env.example to .env
2. Update SUPABASE_URL with your actual project URL
3. Update SUPABASE_ANON_KEY with your actual public key
4. Restart app (full hot restart, not hot reload)
```

**Get Correct Values From:**
```
1. Go to https://supabase.com/dashboard
2. Select your project
3. Click "Settings" → "API"
4. Copy "Project URL" and "anon public key"
```

---

### **Fix #3: Check Supabase User Database**

**In Supabase Dashboard:**

```
1. Go to Authentication → Users
   - Look for: anilkumarpedabayi@gmail.com
   - Status should be: Confirmed
   - Not disabled/banned

2. Go to SQL Editor
   - Run: SELECT * FROM auth.users ORDER BY created_at DESC LIMIT 5;
   - Check if your user exists
   - Check user_confirmed_at is not NULL

3. Go to users table (public.users)
   - Run: SELECT * FROM public.users WHERE email = 'anilkumarpedabayi@gmail.com';
   - Check if record exists
   - Check role and other fields
```

---

### **Fix #4: Verify RLS Policies**

**Run in Supabase SQL Editor:**

```sql
-- Check users table RLS status
SELECT tablename, rowsecurity 
FROM pg_tables 
WHERE tablename = 'users' OR tablename = 'auth.users';

-- Check existing policies
SELECT * FROM pg_policies WHERE tablename = 'users';

-- Expected output - should have:
-- - One SELECT policy (allow all users to read)
-- - One INSERT policy (allow authenticated to insert)
-- - One UPDATE policy (allow users to update own records)
```

**If RLS is disabled/broken, re-enable:**

```sql
-- Ensure users table has RLS enabled
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;

-- Create policies (replace if they don't exist)
CREATE POLICY "Public read access"
  ON public.users
  FOR SELECT
  USING (true);

CREATE POLICY "Users can insert their own record"
  ON public.users
  FOR INSERT
  WITH CHECK (auth.uid() = id);

CREATE POLICY "Users can update their own record"
  ON public.users
  FOR UPDATE
  USING (auth.uid() = id);
```

---

## 🐛 Enhanced Error Logging

To get **more detailed error information**, add this temporary debugging code:

### **Modify:** `lib/services/auth_service_supabase.dart`

Find the `signInWithEmail` method (~line 359) and update the error handling:

```dart
// AROUND LINE 359
Future<AuthResponse> signInWithEmail(String email, String password) async {
  try {
    if (kDebugMode) {
      print('🔑 Attempting sign in for: $email');
    }

    final response = await _supabase.auth
        .signInWithPassword(email: email, password: password)
        .timeout(const Duration(seconds: 30));

    if (response.user != null) {
      await _updateLastLogin(response.user!.id);
      await _saveSessionBackup();
      if (kDebugMode) {
        print('✅ Sign in successful: ${response.user!.email}');
      }
    }

    return response;
  } on TimeoutException catch (e) {
    if (kDebugMode) {
      print('❌ Sign in timeout: $e');
    }
    throw Exception(
      'Sign in request timed out. Server is taking too long to respond. Please try again.',
    );
  } catch (e) {
    if (kDebugMode) {
      print('❌ Sign in error: $e');
      print('❌ Error type: ${e.runtimeType}');
      print('❌ Full error: ${e.toString()}');
      print('❌ Stack trace: $e');  // ← ADD THIS FOR FULL DETAILS
    }

    // Your existing error handling code...
  }
}
```

**To Apply:**
Replace the catch block in the file with better error logging.

---

## 📊 Common Error Causes & Solutions

| Symptom | Cause | Solution |
|---------|-------|----------|
| **"An unexpected error occurred"** on login | Generic catch-all | Check network, verify Supabase config |
| **"Unable to connect to server"** | Network unreachable | Check internet connection |
| **"Invalid email or password"** | Wrong credentials | Verify email/password, check if user exists |
| **"User not found"** | Account doesn't exist | Register account first |
| **Timeout error** | Server slow/unreachable | Wait a moment, try again |
| **"Permission denied"** | RLS policy blocking | Check database policies |
| **"Email not confirmed"** | Need email verification | Confirm email in confirmation link |

---

## 🔐 Security Credentials Setup

### **Verify Your Supabase Project:**

```
URL shown in screenshot: https://riwqqsfbtsagorhuqtos.supabase.co
(appears to be different from .env.example file)

Current URL in .env.example:
https://rgakqmhjrbqrhatfrqlt.supabase.co

⚠️ MISMATCH DETECTED!
```

**Action Required:**
```
1. Identify which Supabase project you're using
2. Get the correct URL from that project
3. Get the correct ANON_KEY from that project
4. Update .env file with correct values
5. Hot restart the app (not hot reload)
```

---

## 🚀 Quick Fix Workflow

### **Step 1: Verify Configuration**
```bash
1. Check if .env file exists
2. Verify SUPABASE_URL is correct
3. Verify SUPABASE_ANON_KEY is correct
```

### **Step 2: Check Network**
```bash
1. Ensure internet connection is active
2. Try pinging Supabase URL
3. Check if firewall/VPN is blocking connection
```

### **Step 3: Verify User in Database**
```bash
1. Go to Supabase Dashboard
2. Check Authentication → Users
3. Look for your email: anilkumarpedabayi@gmail.com
4. Confirm email is verified
```

### **Step 4: Test with Different Credentials**
```
1. Try registering a new test account
2. Confirm the new account email
3. Try logging in with test account
4. If test works, original account might have an issue
```

### **Step 5: Clear App Data & Restart**
```dart
// In Supabase console or terminal:
- Sign out current user
- Clear session backup
- Restart app completely
- Try login again
```

---

## 📞 Support Resources

If none of the above works:

```
1. Check Supabase Status: https://supabase.com/status
2. Check Supabase Logs:
   - Dashboard → Logs → Edge Function Logs
   - Dashboard → Logs → PostgreSQL

3. Check Flutter Console Logs:
   - Look for red error messages
   - Check network calls

4. Clear Cache:
   Android: Settings → Apps → CivicVoice → Storage → Clear Cache
   iOS: Delete app and reinstall

5. Update Dependencies:
   flutter pub get
   flutter pub upgrade
```

---

## 📝 Temporary Workaround

If you need to test immediately:

```dart
// TEMPORARY: Comment out network check in login_screen_glassmorphism.dart
// Around line 52-57:

// BEFORE:
// final canConnect = await NetworkHelper.canConnectToSupabase(
//   'https://riwqqsfbtsagorhuqtos.supabase.co',
// );
// if (!canConnect) {
//   throw Exception('Unable to connect...');
// }

// AFTER:
// Skip network check (for testing)
// Just try login directly
```

---

## ✨ Prevention

To avoid this error in future:

```dart
// Always verify configuration on app startup:
void main() async {
  // ... existing init code ...
  
  // Add this check:
  try {
    final isSupabaseReachable = await NetworkHelper.canConnectToSupabase(
      supabaseUrl
    );
    if (!isSupabaseReachable) {
      print('⚠️ WARNING: Supabase is not reachable!');
      print('App will not be able to perform authentication');
    }
  } catch (e) {
    print('⚠️ Startup check failed: $e');
  }
}
```

---

## 🎯 Next Steps

1. **Identify which Supabase project** you should be using
2. **Get correct credentials** from that project
3. **Update .env file** with correct values
4. **Verify user exists** in Supabase auth
5. **Test login** with correct credentials
6. **Check console logs** for specific error messages
7. **Clear app cache** and restart if needed

Good luck! 🚀

