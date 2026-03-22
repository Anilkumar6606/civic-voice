import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/user.dart';
import '../models/department_admin.dart';
import '../models/admin_request.dart';

class AuthService {
  late final FirebaseAuth _auth;
  GoogleSignIn? _googleSignIn;
  late final FirebaseFirestore _firestore;

  AuthService() {
    _initializeServices();
  }

  void _initializeServices() {
    try {
      // Ensure Firebase is initialized before accessing services
      if (Firebase.apps.isEmpty) {
        throw Exception('Firebase not initialized. Please check your Firebase configuration.');
      }
      
      _auth = FirebaseAuth.instance;
      _firestore = FirebaseFirestore.instance;
      
      // Check Firebase configuration
      final projectId = Firebase.app().options.projectId;
      if (kDebugMode) {
        print('Firebase project ID: $projectId');
        print('✅ Using production Firebase configuration');
      }
      
      if (kDebugMode) {
        print('Auth services initialized successfully');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error initializing auth services: $e');
      }
      // Don't rethrow - let the app continue with limited functionality
    }
  }

  // Lazy initialization of GoogleSignIn
  GoogleSignIn get googleSignIn {
    if (_googleSignIn == null) {
      try {
        // For emulator/development, use default GoogleSignIn without client ID
        _googleSignIn = GoogleSignIn();
      } catch (e) {
        if (kDebugMode) {
          print('Error initializing Google Sign-In: $e');
        }
        // Return a default GoogleSignIn instance if initialization fails
        _googleSignIn = GoogleSignIn();
      }
    }
    return _googleSignIn!;
  }

  // Current user stream
  Stream<User?> get user => _auth.authStateChanges();

  // Current user
  User? get currentUser => _auth.currentUser;

  // Get current app user data
  Future<AppUser?> getCurrentAppUser() async {
    final user = currentUser;
    if (user == null) return null;

    try {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (doc.exists) {
        return AppUser.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      if (kDebugMode) {
        print('Error getting current app user: $e');
      }
      return null;
    }
  }

  // Check if current user is super admin
  Future<bool> isSuperAdmin() async {
    final user = currentUser;
    if (user == null) return false;

    try {
      final doc = await _firestore.collection('admins').doc(user.uid).get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        return data['role'] == 'superadmin';
      }
      return false;
    } catch (e) {
      if (kDebugMode) {
        print('Error checking super admin status: $e');
      }
      return false;
    }
  }

  // Check if current user is department admin
  Future<bool> isDepartmentAdmin() async {
    final user = currentUser;
    if (user == null) return false;

    try {
      final doc = await _firestore.collection('department_admins').doc(user.uid).get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        return data['status'] == 'active';
      }
      return false;
    } catch (e) {
      if (kDebugMode) {
        print('Error checking department admin status: $e');
      }
      return false;
    }
  }

  // Get department admin data
  Future<DepartmentAdmin?> getDepartmentAdmin() async {
    final user = currentUser;
    if (user == null) return null;

    try {
      final doc = await _firestore.collection('department_admins').doc(user.uid).get();
      if (doc.exists) {
        return DepartmentAdmin.fromDocument(doc);
      }
      return null;
    } catch (e) {
      if (kDebugMode) {
        print('Error getting department admin data: $e');
      }
      return null;
    }
  }

  // Check if current user has a pending admin request
  Future<AdminRequest?> getPendingAdminRequest() async {
    final user = currentUser;
    if (user == null) return null;

    try {
      final query = await _firestore
          .collection('admin_requests')
          .where('userId', isEqualTo: user.uid)
          .where('status', isEqualTo: 'pending')
          .limit(1)
          .get();

      if (query.docs.isNotEmpty) {
        return AdminRequest.fromDocument(query.docs.first);
      }
      return null;
    } catch (e) {
      if (kDebugMode) {
        print('Error getting pending admin request: $e');
      }
      return null;
    }
  }

  // Submit admin registration request
  Future<void> submitAdminRequest({
    required String fullName,
    required String department,
    required String requestedRole,
    String? phoneNumber,
    String? employeeId,
    String? qualification,
    String? experience,
  }) async {
    final user = currentUser;
    if (user == null) throw 'User not authenticated';

    try {
      // Check if user already has a pending request
      final existingRequest = await getPendingAdminRequest();
      if (existingRequest != null) {
        throw 'You already have a pending admin registration request';
      }

      final adminRequest = AdminRequest(
        id: '',
        userId: user.uid,
        email: user.email!,
        fullName: fullName,
        department: department,
        requestedRole: requestedRole,
        status: 'pending',
        createdAt: DateTime.now(),
        phoneNumber: phoneNumber,
        employeeId: employeeId,
        qualification: qualification,
        experience: experience,
      );

      await _firestore.collection('admin_requests').add(adminRequest.toMap());
    } catch (e) {
      throw 'Failed to submit admin request: $e';
    }
  }

  // Get user role and permissions
  Future<Map<String, dynamic>> getUserRoleInfo() async {
    final user = currentUser;
    if (user == null) {
      return {
        'role': 'guest',
        'isAuthenticated': false,
        'permissions': <String>[],
        'department': null,
      };
    }

    try {
      // Check if super admin
      if (await isSuperAdmin()) {
        return {
          'role': 'superadmin',
          'isAuthenticated': true,
          'permissions': ['all'],
          'department': null,
        };
      }

      // Check if department admin
      final departmentAdmin = await getDepartmentAdmin();
      if (departmentAdmin != null) {
        return {
          'role': 'department_admin',
          'isAuthenticated': true,
          'permissions': departmentAdmin.permissions,
          'department': departmentAdmin.department,
          'adminData': departmentAdmin,
        };
      }

      // Check if has pending request
      final pendingRequest = await getPendingAdminRequest();
      if (pendingRequest != null) {
        return {
          'role': 'user_pending_admin',
          'isAuthenticated': true,
          'permissions': <String>[],
          'department': null,
          'pendingRequest': pendingRequest,
        };
      }

      // Regular user
      return {
        'role': 'user',
        'isAuthenticated': true,
        'permissions': <String>[],
        'department': null,
      };
    } catch (e) {
      if (kDebugMode) {
        print('Error getting user role info: $e');
      }
      return {
        'role': 'user',
        'isAuthenticated': true,
        'permissions': <String>[],
        'department': null,
      };
    }
  }

  // Check if user has specific permission
  Future<bool> hasPermission(String permission) async {
    final roleInfo = await getUserRoleInfo();
    final permissions = roleInfo['permissions'] as List<String>;
    
    // Super admin has all permissions
    if (permissions.contains('all')) return true;
    
    return permissions.contains(permission);
  }

  // Sign in with email and password
  Future<UserCredential?> signInWithEmail(String email, String password) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      
      if (credential.user != null) {
        await _updateLastLogin(credential.user!.uid);
      }
      
      return credential;
    } on FirebaseAuthException catch (e) {
      if (kDebugMode) {
        print('Firebase Auth Error: ${e.code} - ${e.message}');
      }
      throw _handleAuthException(e);
    } catch (e) {
      if (kDebugMode) {
        print('General Auth Error: $e');
      }
      throw 'Sign in failed. Please check your connection and try again.';
    }
  }

  // Sign up with email and password
  Future<UserCredential?> signUpWithEmail(
    String email, 
    String password, 
    String displayName,
  ) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (credential.user != null) {
        await credential.user!.updateDisplayName(displayName);
        await _createUserDocument(credential.user!, displayName);
      }

      return credential;
    } on FirebaseAuthException catch (e) {
      if (kDebugMode) {
        print('Firebase Auth Error: ${e.code} - ${e.message}');
      }
      throw _handleAuthException(e);
    } catch (e) {
      if (kDebugMode) {
        print('General Auth Error: $e');
      }
      throw 'Sign up failed. Please check your connection and try again.';
    }
  }

  // Sign in with Google
  Future<UserCredential?> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
      if (googleUser == null) return null;

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await _auth.signInWithCredential(credential);
      
      if (userCredential.user != null) {
        await _createUserDocument(
          userCredential.user!, 
          userCredential.user!.displayName ?? 'User',
        );
        await _updateLastLogin(userCredential.user!.uid);
      }

      return userCredential;
    } catch (e) {
      throw 'Google sign in failed: $e';
    }
  }

  // Sign in as guest
  Future<UserCredential?> signInAsGuest() async {
    try {
      final credential = await _auth.signInAnonymously();
      
      if (credential.user != null) {
        await _createUserDocument(
          credential.user!, 
          'Guest User',
          isAnonymous: true,
        );
      }

      return credential;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  // Send password reset email
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      await Future.wait([
        _auth.signOut(),
        googleSignIn.signOut(),
      ]);
    } catch (e) {
      if (kDebugMode) {
        print('Error signing out: $e');
      }
    }
  }

  // Delete account
  Future<void> deleteAccount() async {
    try {
      final user = currentUser;
      if (user == null) throw 'No user signed in';

      // Delete user document
      await _firestore.collection('users').doc(user.uid).delete();
      
      // Delete user account
      await user.delete();
    } catch (e) {
      throw 'Failed to delete account: $e';
    }
  }

  // Create user document in Firestore
  Future<void> _createUserDocument(
    User user, 
    String displayName, {
    bool isAnonymous = false,
  }) async {
    try {
      final userDoc = _firestore.collection('users').doc(user.uid);
      
      // Check if document already exists
      final docSnapshot = await userDoc.get();
      if (docSnapshot.exists) {
        await _updateLastLogin(user.uid);
        return;
      }

      final appUser = AppUser(
        id: user.uid,
        email: user.email ?? '',
        displayName: displayName,
        photoUrl: user.photoURL,
        createdAt: DateTime.now(),
        lastLogin: DateTime.now(),
        isAnonymous: isAnonymous,
      );

      await userDoc.set(appUser.toFirestore());
    } catch (e) {
      if (kDebugMode) {
        print('Error creating user document: $e');
      }
      // Don't throw error here to avoid blocking authentication
      // The user can still use the app even if Firestore fails
    }
  }

  // Setup initial super admin (for first-time setup)
  Future<void> setupSuperAdmin(String email) async {
    try {
      final user = currentUser;
      if (user == null) throw Exception('No authenticated user');
      
      // Check if super admin already exists
      final existingSuperAdmins = await _firestore
          .collection('super_admins')
          .limit(1)
          .get();
          
      if (existingSuperAdmins.docs.isNotEmpty) {
        throw Exception('Super admin already exists');
      }
      
      // Create super admin record
      await _firestore.collection('super_admins').doc(user.uid).set({
        'email': email,
        'uid': user.uid,
        'createdAt': Timestamp.fromDate(DateTime.now()),
        'status': 'active',
        'name': user.displayName ?? 'Super Admin',
      });
      
      if (kDebugMode) {
        print('✅ Super admin setup completed for: $email');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error setting up super admin: $e');
      }
      rethrow;
    }
  }

  // Update last login time
  Future<void> _updateLastLogin(String userId) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'lastLogin': Timestamp.fromDate(DateTime.now()),
      });
    } catch (e) {
      if (kDebugMode) {
        print('Error updating last login: $e');
      }
    }
  }

  // Handle Firebase Auth exceptions
  String _handleAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'No user found with this email address.';
      case 'wrong-password':
        return 'Wrong password provided.';
      case 'email-already-in-use':
        return 'An account already exists with this email address.';
      case 'weak-password':
        return 'The password provided is too weak.';
      case 'invalid-email':
        return 'The email address is not valid.';
      case 'user-disabled':
        return 'This user account has been disabled.';
      case 'too-many-requests':
        return 'Too many requests. Try again later.';
      case 'operation-not-allowed':
        return 'This sign-in method is not allowed.';
      case 'network-request-failed':
        return 'Network error. Please check your internet connection.';
      case 'invalid-api-key':
        return 'Firebase configuration error. Please check your setup.';
      case 'app-not-authorized':
        return 'Firebase app not authorized. Please check your configuration.';
      default:
        // Check for configuration issues
        if (e.message?.contains('API key') == true || 
            e.message?.contains('project') == true) {
          return 'Firebase configuration error. Please set up your Firebase project properly.';
        }
        return 'An error occurred: ${e.message}';
    }
  }
}