# Firebase Setup Instructions# Firebase Setup Instructions



⚠️ **IMPORTANT**: This app requires a REAL Firebase project to work. Demo mode has been removed.The app is currently configured with dummy Firebase credentials for demo purposes. To enable proper authentication, you need to set up a real Firebase project and update the configuration.



## Quick Setup Steps## Steps to Set Up Firebase Authentication



### 1. Create Firebase Project### 1. Create a Firebase Project

1. Go to [Firebase Console](https://console.firebase.google.com/)1. Go to [Firebase Console](https://console.firebase.google.com/)

2. Click "Create a project"2. Click "Create a project" or "Add project"

3. Name it (e.g., "civic-voice-app")3. Follow the setup wizard to create your project

4. Enable or skip Google Analytics

5. Click "Create project"### 2. Enable Authentication

1. In your Firebase project, go to "Authentication" in the left sidebar

### 2. Add Web App2. Click "Get started"

1. In Firebase project, click web icon `</>`3. Go to the "Sign-in method" tab

2. Register app with nickname "Civic Voice Web"4. Enable the following sign-in methods:

3. Copy the configuration values   - **Email/Password**: Click on it and toggle "Enable"

   - **Google**: Click on it, toggle "Enable", and configure OAuth settings

### 3. Enable Authentication   - **Anonymous**: Click on it and toggle "Enable" (for guest access)

1. Go to Authentication > Sign-in method

2. Enable **Email/Password**### 3. Get Firebase Configuration

3. Enable **Google** (select support email)  1. Go to Project Settings (gear icon next to Project Overview)

4. Enable **Anonymous**2. Scroll down to "Your apps" section

3. Add apps for your target platforms:

### 4. Update Configuration   - **Web**: Click "Web" icon, register app, copy config

Replace ALL dummy values in `lib/firebase_options.dart`:   - **Android**: Click "Android" icon, register app, download `google-services.json`

   - **iOS**: Click "iOS" icon, register app, download `GoogleService-Info.plist`

```dart

static const FirebaseOptions web = FirebaseOptions(### 4. Update Firebase Configuration

  apiKey: 'YOUR_REAL_API_KEY',                    // ← Replace this

  appId: 'YOUR_REAL_APP_ID',                      // ← Replace this#### For Web/Windows:

  messagingSenderId: 'YOUR_REAL_SENDER_ID',       // ← Replace thisUpdate the `web` and `windows` sections in `lib/firebase_options.dart`:

  projectId: 'YOUR_REAL_PROJECT_ID',              // ← Replace this```dart

  authDomain: 'your-project.firebaseapp.com',static const FirebaseOptions web = FirebaseOptions(

  storageBucket: 'your-project.appspot.com',  apiKey: 'YOUR_WEB_API_KEY',

);  appId: 'YOUR_WEB_APP_ID',

```  messagingSenderId: 'YOUR_MESSAGING_SENDER_ID',

  projectId: 'YOUR_PROJECT_ID',

### 5. Set Up Firestore  authDomain: 'YOUR_PROJECT_ID.firebaseapp.com',

1. Go to Firestore Database > Create database  storageBucket: 'YOUR_PROJECT_ID.appspot.com',

2. Start in "Test mode");

3. Choose your region```



### 6. Test#### For Android:

```bash1. Place `google-services.json` in `android/app/`

flutter clean2. Update the `android` section in `lib/firebase_options.dart`

flutter pub get  

flutter run -d chrome#### For iOS:

```1. Place `GoogleService-Info.plist` in `ios/Runner/`

2. Update the `ios` and `macos` sections in `lib/firebase_options.dart`

## Current Status

### 5. Configure OAuth (for Google Sign-In)

⚠️ **The app is currently using dummy Firebase credentials. Authentication will NOT work until you complete the setup above.**1. In Firebase Console, go to Authentication > Sign-in method > Google

2. Add your app's SHA-1 fingerprint (for Android)

For detailed instructions, see `REAL_FIREBASE_SETUP.md`.3. Configure OAuth consent screen in Google Cloud Console

4. Update Google Sign-In configuration in your app

## Security Notes

### 6. Test Authentication

- Never commit real Firebase API keys to public repositoriesAfter updating the configuration:

- Use environment variables for production1. Run `flutter clean`

- Set up proper Firestore security rules before going live2. Run `flutter pub get`

3. Run the app and try to:

## Troubleshooting   - Register a new account with email/password

   - Sign in with existing credentials

### Common Issues:   - Use Google Sign-In

1. **"Firebase not initialized"**: Ensure you replaced ALL dummy values   - Use Guest access

2. **"API key not valid"**: Check your API key is correct and project is active

3. **Google Sign-In fails**: Verify Google provider is enabled in Firebase Console## Current Status

4. **Permission denied**: Check Firestore security rules

⚠️ **The app is currently using dummy Firebase credentials. Authentication will not work properly until you set up a real Firebase project and update the configuration.**

The app will show helpful error messages if Firebase is not properly configured.
## Security Notes

- Never commit real Firebase API keys to public repositories
- Use environment variables or secure configuration management for production
- Consider using Firebase App Check for additional security
- Set up proper Firestore security rules

## Troubleshooting

### Common Issues:
1. **"Firebase not initialized"**: Ensure Firebase.initializeApp() is called before any Firebase services
2. **"API key not valid"**: Check that your API key is correct and the project is active
3. **Google Sign-In fails**: Verify SHA-1 fingerprint is added and OAuth is configured
4. **Permission denied**: Check Firestore security rules

### Debug Mode:
The app includes debug logging that will show Firebase initialization status and authentication errors in the console.