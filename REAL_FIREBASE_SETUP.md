# Real Firebase Authentication Setup

Follow these steps to set up real Firebase authentication for your Civic Voice app.

## Step 1: Create Firebase Project

1. **Go to Firebase Console**
   - Visit: https://console.firebase.google.com/
   - Sign in with your Google account

2. **Create New Project**
   - Click "Create a project"
   - Enter project name: `civic-voice-app` (or your choice)
   - Enable Google Analytics (optional)
   - Click "Create project"

## Step 2: Set Up Web App

1. **Add Web App**
   - In your Firebase project, click the web icon `</>`
   - App nickname: `Civic Voice Web`
   - Check "Also set up Firebase Hosting" (optional)
   - Click "Register app"

2. **Copy Configuration**
   - Copy the Firebase configuration object that looks like:
   ```javascript
   const firebaseConfig = {
     apiKey: "your-api-key",
     authDomain: "your-project.firebaseapp.com",
     projectId: "your-project-id",
     storageBucket: "your-project.appspot.com",
     messagingSenderId: "123456789",
     appId: "your-app-id"
   };
   ```

## Step 3: Update Flutter Configuration

Replace the dummy values in `lib/firebase_options.dart`:

```dart
static const FirebaseOptions web = FirebaseOptions(
  apiKey: 'YOUR_ACTUAL_API_KEY',              // Replace this
  appId: 'YOUR_ACTUAL_APP_ID',                // Replace this
  messagingSenderId: 'YOUR_SENDER_ID',        // Replace this
  projectId: 'YOUR_PROJECT_ID',               // Replace this
  authDomain: 'YOUR_PROJECT_ID.firebaseapp.com',
  storageBucket: 'YOUR_PROJECT_ID.appspot.com',
);
```

## Step 4: Enable Authentication

1. **Go to Authentication**
   - In Firebase Console, click "Authentication" in left menu
   - Click "Get started"

2. **Enable Sign-in Methods**
   - Go to "Sign-in method" tab
   - Enable these providers:
     
   **Email/Password:**
   - Click "Email/Password"
   - Toggle "Enable" 
   - Click "Save"
   
   **Google:**
   - Click "Google"
   - Toggle "Enable"
   - Select support email
   - Click "Save"
   
   **Anonymous:**
   - Click "Anonymous"
   - Toggle "Enable"
   - Click "Save"

## Step 5: Set Up Firestore

1. **Create Database**
   - Go to "Firestore Database"
   - Click "Create database"
   - Start in "Test mode" (for development)
   - Choose location closest to your users

2. **Security Rules** (update later for production)
   ```javascript
   rules_version = '2';
   service cloud.firestore {
     match /databases/{database}/documents {
       // Allow read/write for authenticated users
       match /{document=**} {
         allow read, write: if request.auth != null;
       }
     }
   }
   ```

## Step 6: Test Your Setup

1. **Clean and Rebuild**
   ```bash
   flutter clean
   flutter pub get
   ```

2. **Run the App**
   ```bash
   flutter run -d chrome
   ```

3. **Test Authentication**
   - Try creating a new account
   - Try logging in with the account
   - Try Google Sign-in
   - Check Firebase Console > Authentication > Users

## Step 7: Add Android App (Optional)

1. **Add Android App**
   - Click Android icon in Firebase Console
   - Package name: `com.example.civic_voice` (or your package name)
   - App nickname: `Civic Voice Android`

2. **Download google-services.json**
   - Download the file
   - Place it in `android/app/google-services.json`

3. **Update Android Configuration**
   - The Firebase CLI should handle this automatically
   - Or manually update the `android` section in `firebase_options.dart`

## Step 8: Production Security (Important!)

1. **Update Firestore Rules**
   ```javascript
   rules_version = '2';
   service cloud.firestore {
     match /databases/{database}/documents {
       match /users/{userId} {
         allow read, write: if request.auth != null && request.auth.uid == userId;
       }
       match /reports/{reportId} {
         allow read: if true;
         allow write: if request.auth != null;
       }
     }
   }
   ```

2. **Set Up API Key Restrictions**
   - Go to Google Cloud Console
   - Navigate to APIs & Services > Credentials
   - Restrict your API keys by domain/package

## Troubleshooting

### Error: "Firebase not initialized"
- Make sure you replaced ALL dummy values in `firebase_options.dart`
- Check that your Firebase project is active

### Error: "API key not valid"
- Verify your API key is correct
- Check that the Firebase project is properly configured

### Error: "Email already in use"
- This is normal - it means Firebase is working!
- The user already exists in your Firebase project

### Error: "Operation not allowed"
- Enable the authentication method in Firebase Console
- Check that Email/Password provider is enabled

## Current Status

After completing these steps:
- ✅ Your app will use REAL Firebase authentication
- ✅ Users will be stored in your Firebase project  
- ✅ Authentication will work in production
- ✅ No demo accounts or fake data

## Need Help?

If you encounter issues:
1. Check the Firebase Console for error details
2. Look at browser console for JavaScript errors
3. Verify all configuration values are replaced
4. Make sure authentication methods are enabled

Your app will now use real Firebase authentication!