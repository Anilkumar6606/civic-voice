import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Emergency admin setup - Run this if you're locked out
class EmergencyAdminSetup {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Creates admin privileges for the currently logged-in user
  static Future<void> makeCurrentUserAdmin() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        print('❌ No user is currently logged in');
        return;
      }

      print('🔧 Making ${user.email} an admin...');

      // Create admin document
      await _firestore.collection('admins').doc(user.uid).set({
        'email': user.email,
        'displayName': user.displayName ?? 'Admin User',
        'role': 'admin',
        'permissions': ['full'],
        'createdAt': FieldValue.serverTimestamp(),
        'createdBy': 'emergency_setup',
        'isActive': true,
        'lastAccess': FieldValue.serverTimestamp(),
      });

      // Update user document to ensure it exists
      await _firestore.collection('users').doc(user.uid).set({
        'email': user.email,
        'displayName': user.displayName ?? 'Admin User',
        'photoUrl': user.photoURL,
        'createdAt': FieldValue.serverTimestamp(),
        'lastLogin': FieldValue.serverTimestamp(),
        'totalPoints': 0,
        'badges': [],
        'reportsSubmitted': 0,
        'reportsResolved': 0,
        'isAnonymous': false,
        'isBanned': false,
      }, SetOptions(merge: true));

      print('✅ Success! ${user.email} is now an admin');
      print('🔄 Please refresh the admin login page');
      
    } catch (e) {
      print('❌ Error making user admin: $e');
    }
  }

  /// Creates the default admin user (admin@gmail.com)
  static Future<void> createDefaultAdmin() async {
    try {
      print('🔧 Creating default admin user...');
      
      // Try to create the user (might already exist)
      UserCredential? userCredential;
      try {
        userCredential = await _auth.createUserWithEmailAndPassword(
          email: 'admin@gmail.com',
          password: 'Admin123!',
        );
      } catch (e) {
        // User might already exist, try to sign in
        try {
          userCredential = await _auth.signInWithEmailAndPassword(
            email: 'admin@gmail.com',
            password: 'Admin123!',
          );
          print('📧 User already exists, signed in successfully');
        } catch (signInError) {
          print('❌ Error with admin account: $signInError');
          return;
        }
      }

      final user = userCredential.user;
      if (user == null) throw Exception('Failed to create/get user');

      // Update display name
      await user.updateDisplayName('System Administrator');

      // Create admin document
      await _firestore.collection('admins').doc(user.uid).set({
        'email': 'admin@gmail.com',
        'displayName': 'System Administrator',
        'role': 'admin',
        'permissions': ['full'],
        'createdAt': FieldValue.serverTimestamp(),
        'createdBy': 'emergency_setup',
        'isActive': true,
        'lastAccess': FieldValue.serverTimestamp(),
      });

      // Create user document
      await _firestore.collection('users').doc(user.uid).set({
        'email': 'admin@gmail.com',
        'displayName': 'System Administrator',
        'photoUrl': null,
        'createdAt': FieldValue.serverTimestamp(),
        'lastLogin': FieldValue.serverTimestamp(),
        'totalPoints': 0,
        'badges': [],
        'reportsSubmitted': 0,
        'reportsResolved': 0,
        'isAnonymous': false,
        'isBanned': false,
      });

      print('✅ Default admin created successfully!');
      print('📧 Email: admin@gmail.com');
      print('🔑 Password: Admin123!');
      
    } catch (e) {
      print('❌ Error creating default admin: $e');
    }
  }
}