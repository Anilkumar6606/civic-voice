import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Utility to create the first SuperAdmin account
class SuperAdminSetup {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Creates the initial SuperAdmin account
  /// This should only be run once during system setup
  static Future<bool> createInitialSuperAdmin({
    required String email,
    required String password,
    required String displayName,
  }) async {
    try {
      print('🔧 Creating initial SuperAdmin account...');

      // Create user account
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = userCredential.user;
      if (user == null) {
        print('❌ Failed to create user account');
        return false;
      }

      // Update display name
      await user.updateDisplayName(displayName);

      final now = FieldValue.serverTimestamp();

      // Create SuperAdmin document with full privileges
      await _firestore.collection('admins').doc(user.uid).set({
        'email': email,
        'displayName': displayName,
        'role': 'super_admin',
        'permissions': [
          'full',
          'admin_management',
          'user_management',
          'report_management',
          'analytics',
          'system_config',
          'super_admin_access'
        ],
        'createdAt': now,
        'createdBy': 'system_setup',
        'createdByEmail': 'system@civic-voice.com',
        'isActive': true,
        'lastAccess': null,
        'canManageAdmins': true,
        'metadata': {
          'isInitialSuperAdmin': true,
          'setupVersion': '1.0',
          'createdVia': 'initial_setup',
        }
      });

      // Create user document
      await _firestore.collection('users').doc(user.uid).set({
        'email': email,
        'displayName': displayName,
        'photoUrl': null,
        'createdAt': now,
        'lastLogin': now,
        'totalPoints': 0,
        'badges': ['super_admin_founder'],
        'reportsSubmitted': 0,
        'reportsResolved': 0,
        'isAnonymous': false,
        'isBanned': false,
      });

      // Log the initial setup
      await _firestore.collection('super_admin_logs').add({
        'superAdminId': user.uid,
        'superAdminEmail': email,
        'action': 'INITIAL_SUPER_ADMIN_SETUP',
        'targetId': user.uid,
        'metadata': {
          'setupType': 'initial_system_setup',
          'version': '1.0',
          'timestamp': DateTime.now().toIso8601String(),
        },
        'timestamp': now,
        'ipAddress': 'setup_script',
        'userAgent': 'system_setup',
      });

      print('✅ SuperAdmin account created successfully!');
      print('📧 Email: $email');
      print('👤 Display Name: $displayName');
      print('🔑 Role: Super Administrator');

      return true;
    } catch (e) {
      print('❌ Error creating SuperAdmin: $e');
      return false;
    }
  }

  /// Promotes an existing admin to SuperAdmin
  static Future<bool> promoteToSuperAdmin(String adminEmail) async {
    try {
      print('🔧 Promoting admin to SuperAdmin...');

      // Find admin by email
      final adminQuery = await _firestore
          .collection('admins')
          .where('email', isEqualTo: adminEmail)
          .get();

      if (adminQuery.docs.isEmpty) {
        print('❌ Admin not found with email: $adminEmail');
        return false;
      }

      final adminDoc = adminQuery.docs.first;
      final adminId = adminDoc.id;

      // Update to SuperAdmin role
      await _firestore.collection('admins').doc(adminId).update({
        'role': 'super_admin',
        'permissions': [
          'full',
          'admin_management',
          'user_management',
          'report_management',
          'analytics',
          'system_config',
          'super_admin_access'
        ],
        'canManageAdmins': true,
        'promotedToSuperAdminAt': FieldValue.serverTimestamp(),
        'promotedBy': 'system_setup',
        'metadata.promotedToSuperAdmin': true,
      });

      // Log the promotion
      await _firestore.collection('super_admin_logs').add({
        'superAdminId': 'system',
        'superAdminEmail': 'system@civic-voice.com',
        'action': 'PROMOTE_TO_SUPER_ADMIN',
        'targetId': adminId,
        'metadata': {
          'targetEmail': adminEmail,
          'promotionMethod': 'system_setup',
        },
        'timestamp': FieldValue.serverTimestamp(),
        'ipAddress': 'setup_script',
        'userAgent': 'system_setup',
      });

      print('✅ Admin promoted to SuperAdmin successfully!');
      print('📧 Email: $adminEmail');

      return true;
    } catch (e) {
      print('❌ Error promoting admin to SuperAdmin: $e');
      return false;
    }
  }

  /// Makes current logged-in user a SuperAdmin (emergency function)
  static Future<bool> makeCurrentUserSuperAdmin() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        print('❌ No user is currently logged in');
        return false;
      }

      print('🔧 Making current user SuperAdmin...');

      final now = FieldValue.serverTimestamp();

      // Create or update admin document
      await _firestore.collection('admins').doc(user.uid).set({
        'email': user.email,
        'displayName': user.displayName ?? 'SuperAdmin',
        'role': 'super_admin',
        'permissions': [
          'full',
          'admin_management',
          'user_management',
          'report_management',
          'analytics',
          'system_config',
          'super_admin_access'
        ],
        'createdAt': now,
        'createdBy': 'emergency_setup',
        'createdByEmail': user.email,
        'isActive': true,
        'lastAccess': null,
        'canManageAdmins': true,
        'metadata': {
          'emergencyPromotion': true,
          'promotionTime': DateTime.now().toIso8601String(),
        }
      }, SetOptions(merge: true));

      // Ensure user document exists
      await _firestore.collection('users').doc(user.uid).set({
        'email': user.email,
        'displayName': user.displayName ?? 'SuperAdmin',
        'photoUrl': user.photoURL,
        'lastLogin': now,
        'totalPoints': 0,
        'badges': ['emergency_super_admin'],
        'reportsSubmitted': 0,
        'reportsResolved': 0,
        'isAnonymous': false,
        'isBanned': false,
      }, SetOptions(merge: true));

      // Log the emergency promotion
      await _firestore.collection('super_admin_logs').add({
        'superAdminId': user.uid,
        'superAdminEmail': user.email,
        'action': 'EMERGENCY_SUPER_ADMIN_PROMOTION',
        'targetId': user.uid,
        'metadata': {
          'method': 'emergency_setup',
          'reason': 'administrative_access_required',
        },
        'timestamp': now,
        'ipAddress': 'emergency_script',
        'userAgent': 'system_emergency',
      });

      print('✅ Current user is now SuperAdmin!');
      print('📧 Email: ${user.email}');
      print('👤 Display Name: ${user.displayName}');

      return true;
    } catch (e) {
      print('❌ Error making current user SuperAdmin: $e');
      return false;
    }
  }

  /// Check if any SuperAdmin exists in the system
  static Future<bool> checkSuperAdminExists() async {
    try {
      final superAdmins = await _firestore
          .collection('admins')
          .where('role', isEqualTo: 'super_admin')
          .where('isActive', isEqualTo: true)
          .get();

      return superAdmins.docs.isNotEmpty;
    } catch (e) {
      print('❌ Error checking SuperAdmin existence: $e');
      return false;
    }
  }

  /// Get SuperAdmin statistics
  static Future<Map<String, dynamic>> getSuperAdminStats() async {
    try {
      final allAdmins = await _firestore.collection('admins').get();
      final activeAdmins = await _firestore
          .collection('admins')
          .where('isActive', isEqualTo: true)
          .get();
      final superAdmins = await _firestore
          .collection('admins')
          .where('role', isEqualTo: 'super_admin')
          .get();

      return {
        'totalAdmins': allAdmins.docs.length,
        'activeAdmins': activeAdmins.docs.length,
        'superAdmins': superAdmins.docs.length,
        'hasSuperAdmin': superAdmins.docs.isNotEmpty,
      };
    } catch (e) {
      print('❌ Error getting SuperAdmin stats: $e');
      return {};
    }
  }
}