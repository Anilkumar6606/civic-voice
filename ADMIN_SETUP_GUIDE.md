# 🔑 Admin Login Setup Guide

## How to Login as Admin

To access the admin panel in Civic Voice, you need to have admin privileges set up in Firebase. Here are the different ways to become an admin:

---

## 📋 Method 1: Quick Setup (For Development)

### Step 1: Use the Admin Setup Service

1. **Open your Flutter project in VS Code**
2. **Run the app in debug mode:**
   ```bash
   flutter run -d chrome
   ```

3. **Open the Debug Console in VS Code**
4. **Execute this command in the console:**
   ```dart
   // Import the service first
   import 'package:civic_voice/services/admin_setup_service.dart';
   
   // Create the first admin user
   AdminConsoleHelper.createFirstAdmin();
   ```

5. **This will create an admin user with:**
   - **Email:** `admin@gmail.com`
   - **Password:** `Admin123!`
   - **Role:** Super Administrator

### 📧 **Alternative Valid Admin Emails You Can Use:**
- `admin@gmail.com`
- `civicvoice.admin@gmail.com`
- `your-email@gmail.com` (Use your own Gmail)
- `admin@outlook.com`
- `test.admin@gmail.com`

### Step 2: Login to Admin Panel

1. **Open the app**
2. **On the login screen, scroll down to find "Administrator Access"**
3. **Click "Admin Login"**
4. **Enter the credentials:**
   - Email: `admin@gmail.com`
   - Password: `Admin123!`
5. **You'll be redirected to the admin panel**

---

## 🔧 Method 2: Manual Firebase Setup

### Step 1: Create User in Firebase Authentication

1. **Go to Firebase Console** → Your Project → Authentication → Users
2. **Click "Add User"**
3. **Enter admin email and password**
4. **Note the User ID (UID) that's generated**

### Step 2: Add Admin Document in Firestore

1. **Go to Firestore Database**
2. **Create a collection called `admins`**
3. **Add a document with the User ID as the document ID**
4. **Add the following fields:**
   ```json
   {
     "email": "your-admin@email.com",
     "displayName": "Admin Name",
     "role": "admin",
     "permissions": ["full"],
     "createdAt": "2025-09-18T10:00:00Z",
     "createdBy": "system",
     "isActive": true,
     "lastAccess": null
   }
   ```

### Step 3: Create User Document

1. **In Firestore, create/update the `users` collection**
2. **Add a document with the same User ID**
3. **Add these fields:**
   ```json
   {
     "email": "your-admin@email.com",
     "displayName": "Admin Name",
     "photoUrl": null,
     "createdAt": "2025-09-18T10:00:00Z",
     "lastLogin": "2025-09-18T10:00:00Z",
     "totalPoints": 0,
     "badges": [],
     "reportsSubmitted": 0,
     "reportsResolved": 0,
     "isAnonymous": false,
     "isBanned": false
   }
   ```

---

## 👤 Method 3: Promote Existing User

### If you already have a user account:

1. **Find the user's UID in Firebase Authentication**
2. **Use the console helper:**
   ```dart
   AdminConsoleHelper.promoteUser("USER_UID_HERE");
   ```

OR manually add the admin document in Firestore using the user's UID.

---

## 🚀 Method 4: Using the Flutter App

### Step 1: Add Admin Creation UI (For Super Admin)

If you want to create admins from within the app, you can add this to your admin panel:

```dart
// In your admin panel, add this button (only for super admins)
ElevatedButton(
  onPressed: () async {
    final setupService = AdminSetupService();
    await setupService.createAdminUser(
      email: 'new-admin@email.com',
      password: 'securePassword123!',
      displayName: 'New Admin Name',
    );
  },
  child: Text('Create New Admin'),
)
```

---

## 🔍 Accessing the Admin Panel

### From the Login Screen:

1. **Open the Civic Voice app**
2. **On the main login screen, scroll down**
3. **Look for the blue "Administrator Access" section**
4. **Click "Admin Login"**
5. **Enter your admin credentials**

### Direct Navigation (In App):

```dart
Navigator.push(
  context,
  MaterialPageRoute(builder: (context) => const AdminLoginScreen()),
);
```

---

## 🛡️ Admin Panel Features

Once logged in as admin, you'll have access to:

### Dashboard Tab
- Real-time statistics overview
- System health monitoring
- Quick action buttons
- Recent activity feed

### Reports Tab
- View all user reports in real-time
- Update report status (Pending → In Progress → Resolved/Rejected)
- Assign reports to specific admins
- Filter by status, category, priority
- Bulk actions for multiple reports

### Users Tab
- View all registered users
- Ban/unban users
- View user statistics and activity
- Search and filter users
- Detailed user profiles

### Analytics Tab
- Comprehensive analytics dashboard
- Performance metrics and charts
- User engagement statistics
- System performance monitoring

---

## 🔐 Security Notes

1. **Change Default Password:** Always change the default admin password after first login
2. **Use Strong Passwords:** Admin accounts should have strong, unique passwords
3. **Regular Access Review:** Regularly review who has admin access
4. **Firestore Rules:** Ensure your Firestore security rules properly protect admin data
5. **HTTPS Only:** Always use HTTPS in production

---

## 🐛 Troubleshooting

### "Access Denied" Error
- Verify the user exists in Firebase Authentication
- Check that the admin document exists in Firestore `admins` collection
- Ensure `isActive` field is set to `true`
- Verify the user isn't banned (`isBanned: false` in users collection)

### "Invalid Credentials" Error
- Double-check email and password
- Ensure the user account is enabled in Firebase Authentication
- Check for typos in email address

### Admin Panel Not Loading
- Verify Firebase configuration is correct
- Check browser console for JavaScript errors
- Ensure all required dependencies are installed

---

## 📞 Need Help?

If you're still having trouble setting up admin access:

1. **Check the browser console** for error messages
2. **Verify Firebase configuration** in `firebase_options.dart`
3. **Ensure Firestore rules** allow admin operations
4. **Contact your system administrator** or development team

---

## 🎯 Quick Test

To test if admin setup is working:

1. **Create admin user using Method 1**
2. **Login using the admin credentials**
3. **You should see the admin dashboard with 4 tabs**
4. **Try creating a test report as a regular user**
5. **Check if it appears in the admin Reports tab**

The admin system is fully functional with real-time data updates!