// ✅ Supabase-based SuperAdmin Service (disabled Firebase)
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';

enum AdminRole { superAdmin, admin, moderator, viewer }
enum SuperAdminPermission { createAdmin, deleteAdmin, modifyAdminRoles, viewAdminLogs, systemOverride, manageFirebaseRules }

/// Supabase-based SuperAdminService for managing admin hierarchy
class SuperAdminService {
  static SupabaseClient get _supabase {
    try {
      return Supabase.instance.client;
    } catch (e) {
      if (kDebugMode) print('Supabase error: $e');
      throw Exception('Supabase not initialized');
    }
  }

  Future<List<Map<String, dynamic>>> getAllAdmins() async {
    try {
      return await _supabase
          .from('admin_users')
          .select()
          .order('created_at', ascending: false);
    } catch (e) {
      if (kDebugMode) print('Error getting all admins: $e');
      return [];
    }
  }

  Future<bool> createAdmin({
    required String email,
    required String password,
    required String displayName,
    required AdminRole role,
  }) async {
    try {
      final authResponse = await _supabase.auth.signUp(
        email: email,
        password: password,
      );

      if (authResponse.user == null) return false;

      await _supabase.from('admin_users').insert({
        'user_id': authResponse.user!.id,
        'email': email,
        'display_name': displayName,
        'role': _roleToString(role),
        'is_active': true,
        'created_at': DateTime.now().toIso8601String(),
      });

      return true;
    } catch (e) {
      if (kDebugMode) print('Error creating admin: $e');
      return false;
    }
  }

  Future<bool> updateAdminRole({
    required String adminId,
    required AdminRole? newRole,
    bool? isActive,
  }) async {
    try {
      final updateData = <String, dynamic>{};
      if (newRole != null) {
        updateData['role'] = _roleToString(newRole);
      }
      if (isActive != null) {
        updateData['is_active'] = isActive;
      }

      await _supabase
          .from('admin_users')
          .update(updateData)
          .eq('id', adminId);

      return true;
    } catch (e) {
      if (kDebugMode) print('Error updating admin role: $e');
      return false;
    }
  }

  Future<bool> demoteAdminToUser(String adminId) async {
    try {
      await _supabase
          .from('admin_users')
          .delete()
          .eq('id', adminId);
      return true;
    } catch (e) {
      if (kDebugMode) print('Error demoting admin: $e');
      return false;
    }
  }

  Future<bool> deleteAdmin(String adminId) async {
    try {
      await _supabase
          .from('admin_users')
          .delete()
          .eq('id', adminId);
      return true;
    } catch (e) {
      if (kDebugMode) print('Error deleting admin: $e');
      return false;
    }
  }

  Stream<Map<String, dynamic>> getAdminActivityLogs() {
    return _supabase
        .from('admin_logs')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false);
  }

  Stream<Map<String, dynamic>> getSuperAdminActivityLogs() {
    return _supabase
        .from('admin_logs')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .where('admin_type', 'super_admin');
  }

  Future<Map<String, dynamic>> getAdminStatistics() async {
    try {
      final totalAdmins = await _supabase
          .from('admin_users')
          .count(CountOption.exact);
      
      final activeAdmins = await _supabase
          .from('admin_users')
          .count(CountOption.exact, const FiltrationOptions(filter: 'is_active.eq.true'));

      return {
        'totalAdmins': totalAdmins,
        'activeAdmins': activeAdmins,
        'timestamp': DateTime.now(),
      };
    } catch (e) {
      if (kDebugMode) print('Error getting admin statistics: $e');
      return {};
    }
  }

  String _roleToString(AdminRole role) {
    switch (role) {
      case AdminRole.superAdmin:
        return 'super_admin';
      case AdminRole.admin:
        return 'admin';
      case AdminRole.moderator:
        return 'moderator';
      case AdminRole.viewer:
        return 'viewer';
    }
  }

  String getRoleDisplayName(AdminRole role) {
    switch (role) {
      case AdminRole.superAdmin:
        return 'Super Admin';
      case AdminRole.admin:
        return 'Administrator';
      case AdminRole.moderator:
        return 'Moderator';
      case AdminRole.viewer:
        return 'Viewer';
    }
  }
}

  // Collections
  CollectionReference get adminsCollection => _firestore.collection('admins');
  CollectionReference get usersCollection => _firestore.collection('users');
  CollectionReference get adminLogsCollection => _firestore.collection('admin_logs');
  CollectionReference get superAdminLogsCollection => _firestore.collection('super_admin_logs');

  // ============ SUPER ADMIN VERIFICATION ============
  
  /// Check if current user is SuperAdmin
  Future<bool> isSuperAdmin() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return false;

      final adminDoc = await adminsCollection.doc(user.uid).get();
      if (!adminDoc.exists) return false;
      
      final adminData = adminDoc.data() as Map<String, dynamic>;
      return adminData['role'] == 'super_admin' && adminData['isActive'] == true;
    } catch (e) {
      if (kDebugMode) {
        print('Error checking super admin status: $e');
      }
      return false;
    }
  }

  /// Real-time SuperAdmin status stream
  Stream<bool> get superAdminStatusStream {
    final user = _auth.currentUser;
    if (user == null) return Stream.value(false);

    return adminsCollection.doc(user.uid).snapshots().map((doc) {
      if (!doc.exists) return false;
      final data = doc.data() as Map<String, dynamic>?;
      return data?['role'] == 'super_admin' && data?['isActive'] == true;
    });
  }

  /// Get admin role of current user
  Future<AdminRole?> getCurrentAdminRole() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return null;

      final adminDoc = await adminsCollection.doc(user.uid).get();
      if (!adminDoc.exists) return null;
      
      final adminData = adminDoc.data() as Map<String, dynamic>;
      final roleString = adminData['role'] as String?;
      
      return _stringToRole(roleString);
    } catch (e) {
      if (kDebugMode) {
        print('Error getting admin role: $e');
      }
      return null;
    }
  }

  // ============ ADMIN MANAGEMENT ============

  /// Get all admin users with real-time updates
  Stream<List<Map<String, dynamic>>> getAllAdminsStream() {
    return adminsCollection
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return data;
      }).toList();
    });
  }

  /// Get admin statistics
  Future<Map<String, dynamic>> getAdminStatistics() async {
    try {
      final allAdmins = await adminsCollection.get();
      final activeAdmins = await adminsCollection.where('isActive', isEqualTo: true).get();
      final superAdmins = await adminsCollection.where('role', isEqualTo: 'super_admin').get();
      
      final last24Hours = DateTime.now().subtract(const Duration(hours: 24));
      final recentActivity = await adminLogsCollection
          .where('timestamp', isGreaterThan: Timestamp.fromDate(last24Hours))
          .get();

      return {
        'totalAdmins': allAdmins.docs.length,
        'activeAdmins': activeAdmins.docs.length,
        'superAdmins': superAdmins.docs.length,
        'recentActivity': recentActivity.docs.length,
        'lastUpdated': DateTime.now(),
      };
    } catch (e) {
      if (kDebugMode) {
        print('Error getting admin statistics: $e');
      }
      return {};
    }
  }

  /// Create new admin (SuperAdmin only)
  Future<bool> createAdmin({
    required String email,
    required String password,
    required String displayName,
    required AdminRole role,
    List<String>? customPermissions,
  }) async {
    try {
      // Verify SuperAdmin permissions
      if (!await isSuperAdmin()) {
        throw Exception('Only SuperAdmin can create admin users');
      }

      // Create user account
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = userCredential.user;
      if (user == null) throw Exception('Failed to create user');

      // Update display name
      await user.updateDisplayName(displayName);

      final now = FieldValue.serverTimestamp();
      final currentUser = _auth.currentUser;
      final permissions = customPermissions ?? getRolePermissions(role);

      // Create admin document
      await adminsCollection.doc(user.uid).set({
        'email': email,
        'displayName': displayName,
        'role': _roleToString(role),
        'permissions': permissions,
        'createdAt': now,
        'createdBy': currentUser?.uid,
        'createdByEmail': currentUser?.email,
        'isActive': true,
        'lastAccess': null,
        'canManageAdmins': role == AdminRole.superAdmin,
        'metadata': {
          'createdVia': 'super_admin_interface',
          'initialRole': _roleToString(role),
        }
      });

      // Create user document
      await usersCollection.doc(user.uid).set({
        'email': email,
        'displayName': displayName,
        'photoUrl': null,
        'createdAt': now,
        'lastLogin': now,
        'totalPoints': 0,
        'badges': [],
        'reportsSubmitted': 0,
        'reportsResolved': 0,
        'isAnonymous': false,
        'isBanned': false,
      });

      // Log the action
      await _logSuperAdminAction(
        action: 'CREATE_ADMIN',
        targetId: user.uid,
        metadata: {
          'targetEmail': email,
          'assignedRole': _roleToString(role),
          'permissions': permissions,
        },
      );

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('Error creating admin: $e');
      }
      return false;
    }
  }

  /// Update admin role and permissions (SuperAdmin only)
  Future<bool> updateAdminRole({
    required String adminId,
    AdminRole? newRole,
    List<String>? newPermissions,
    bool? isActive,
  }) async {
    try {
      if (!await isSuperAdmin()) {
        throw Exception('Only SuperAdmin can update admin roles');
      }

      // Get current admin data
      final adminDoc = await adminsCollection.doc(adminId).get();
      final currentData = adminDoc.data() as Map<String, dynamic>;

      final updateData = <String, dynamic>{
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': _auth.currentUser?.uid,
        'lastModifiedBy': _auth.currentUser?.email,
      };

      // Update role
      if (newRole != null) {
        updateData['role'] = _roleToString(newRole);
        updateData['canManageAdmins'] = newRole == AdminRole.superAdmin;
        
        // Auto-update permissions based on role if not explicitly provided
        if (newPermissions == null) {
          updateData['permissions'] = getRolePermissions(newRole);
        }
      }

      // Update permissions
      if (newPermissions != null) {
        updateData['permissions'] = newPermissions;
      }

      // Update active status
      if (isActive != null) {
        updateData['isActive'] = isActive;
        if (!isActive) {
          updateData['deactivatedAt'] = FieldValue.serverTimestamp();
          updateData['deactivatedBy'] = _auth.currentUser?.uid;
        } else {
          updateData['reactivatedAt'] = FieldValue.serverTimestamp();
          updateData['reactivatedBy'] = _auth.currentUser?.uid;
        }
      }

      await adminsCollection.doc(adminId).update(updateData);

      // Log the action
      await _logSuperAdminAction(
        action: 'UPDATE_ADMIN',
        targetId: adminId,
        metadata: {
          'targetEmail': currentData['email'],
          'previousRole': currentData['role'],
          'newRole': newRole != null ? _roleToString(newRole) : null,
          'previousPermissions': currentData['permissions'],
          'newPermissions': newPermissions,
          'activeStatusChanged': isActive,
        },
      );

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('Error updating admin role: $e');
      }
      return false;
    }
  }

  /// Promote user to admin (SuperAdmin only)
  Future<bool> promoteUserToAdmin({
    required String userId,
    required AdminRole role,
    List<String>? customPermissions,
  }) async {
    try {
      if (!await isSuperAdmin()) {
        throw Exception('Only SuperAdmin can promote users to admin');
      }

      // Get user data
      final userDoc = await usersCollection.doc(userId).get();
      if (!userDoc.exists) {
        throw Exception('User not found');
      }

      final userData = userDoc.data() as Map<String, dynamic>;
      final permissions = customPermissions ?? getRolePermissions(role);

      // Create admin document
      await adminsCollection.doc(userId).set({
        'email': userData['email'],
        'displayName': userData['displayName'] ?? 'Admin User',
        'role': _roleToString(role),
        'permissions': permissions,
        'createdAt': FieldValue.serverTimestamp(),
        'createdBy': _auth.currentUser?.uid,
        'createdByEmail': _auth.currentUser?.email,
        'isActive': true,
        'lastAccess': null,
        'canManageAdmins': role == AdminRole.superAdmin,
        'metadata': {
          'promotedFrom': 'user',
          'promotionReason': 'super_admin_promotion',
        }
      });

      // Log the action
      await _logSuperAdminAction(
        action: 'PROMOTE_USER_TO_ADMIN',
        targetId: userId,
        metadata: {
          'targetEmail': userData['email'],
          'assignedRole': _roleToString(role),
          'permissions': permissions,
        },
      );

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('Error promoting user to admin: $e');
      }
      return false;
    }
  }

  /// Demote admin to regular user (SuperAdmin only)
  Future<bool> demoteAdminToUser(String adminId) async {
    try {
      if (!await isSuperAdmin()) {
        throw Exception('Only SuperAdmin can demote admins');
      }

      // Don't allow demoting yourself
      if (adminId == _auth.currentUser?.uid) {
        throw Exception('Cannot demote your own admin account');
      }

      // Get admin data before deletion
      final adminDoc = await adminsCollection.doc(adminId).get();
      final adminData = adminDoc.data() as Map<String, dynamic>;

      // Delete admin document
      await adminsCollection.doc(adminId).delete();

      // Log the action
      await _logSuperAdminAction(
        action: 'DEMOTE_ADMIN_TO_USER',
        targetId: adminId,
        metadata: {
          'targetEmail': adminData['email'],
          'previousRole': adminData['role'],
          'previousPermissions': adminData['permissions'],
        },
      );

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('Error demoting admin: $e');
      }
      return false;
    }
  }

  /// Delete admin completely (SuperAdmin only)
  Future<bool> deleteAdmin(String adminId) async {
    try {
      if (!await isSuperAdmin()) {
        throw Exception('Only SuperAdmin can delete admins');
      }

      // Don't allow deleting yourself
      if (adminId == _auth.currentUser?.uid) {
        throw Exception('Cannot delete your own admin account');
      }

      // Get admin data before deletion
      final adminDoc = await adminsCollection.doc(adminId).get();
      final adminData = adminDoc.data() as Map<String, dynamic>;

      // Delete admin document
      await adminsCollection.doc(adminId).delete();

      // Optionally delete user account as well
      // Note: This requires admin SDK for user deletion

      // Log the action
      await _logSuperAdminAction(
        action: 'DELETE_ADMIN',
        targetId: adminId,
        metadata: {
          'targetEmail': adminData['email'],
          'deletedRole': adminData['role'],
          'deletedPermissions': adminData['permissions'],
        },
      );

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('Error deleting admin: $e');
      }
      return false;
    }
  }

  // ============ LOGGING AND MONITORING ============

  /// Get admin activity logs (SuperAdmin only)
  Stream<List<Map<String, dynamic>>> getAdminActivityLogs({int limit = 100}) {
    return adminLogsCollection
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return data;
      }).toList();
    });
  }

  /// Get SuperAdmin activity logs
  Stream<List<Map<String, dynamic>>> getSuperAdminActivityLogs({int limit = 50}) {
    return superAdminLogsCollection
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return data;
      }).toList();
    });
  }

  /// Log SuperAdmin activity
  Future<void> _logSuperAdminAction({
    required String action,
    required String targetId,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      await superAdminLogsCollection.add({
        'superAdminId': _auth.currentUser?.uid,
        'superAdminEmail': _auth.currentUser?.email,
        'action': action,
        'targetId': targetId,
        'metadata': metadata ?? {},
        'timestamp': FieldValue.serverTimestamp(),
        'ipAddress': 'web_client', // Could be enhanced with actual IP
        'userAgent': 'flutter_web',
      });
    } catch (e) {
      if (kDebugMode) {
        print('Error logging super admin activity: $e');
      }
    }
  }

  // ============ UTILITY METHODS ============

  /// Convert AdminRole enum to string
  String _roleToString(AdminRole role) {
    switch (role) {
      case AdminRole.superAdmin:
        return 'super_admin';
      case AdminRole.admin:
        return 'admin';
      case AdminRole.moderator:
        return 'moderator';
      case AdminRole.viewer:
        return 'viewer';
    }
  }

  /// Convert string to AdminRole enum
  AdminRole? _stringToRole(String? roleString) {
    switch (roleString) {
      case 'super_admin':
        return AdminRole.superAdmin;
      case 'admin':
        return AdminRole.admin;
      case 'moderator':
        return AdminRole.moderator;
      case 'viewer':
        return AdminRole.viewer;
      default:
        return null;
    }
  }

  /// Get default permissions for each role
  List<String> getRolePermissions(AdminRole role) {
    switch (role) {
      case AdminRole.superAdmin:
        return [
          'full',
          'admin_management',
          'user_management',
          'report_management',
          'analytics',
          'system_config',
          'super_admin_access'
        ];
      case AdminRole.admin:
        return [
          'user_management',
          'report_management',
          'analytics',
          'system_config'
        ];
      case AdminRole.moderator:
        return [
          'report_management',
          'user_management'
        ];
      case AdminRole.viewer:
        return [
          'analytics'
        ];
    }
  }

  /// Check if role can manage other role
  bool canManageRole(AdminRole managerRole, AdminRole targetRole) {
    final roleHierarchy = {
      AdminRole.superAdmin: 4,
      AdminRole.admin: 3,
      AdminRole.moderator: 2,
      AdminRole.viewer: 1,
    };

    return (roleHierarchy[managerRole] ?? 0) > (roleHierarchy[targetRole] ?? 0);
  }

  /// Get role display name
  String getRoleDisplayName(AdminRole role) {
    switch (role) {
      case AdminRole.superAdmin:
        return 'Super Administrator';
      case AdminRole.admin:
        return 'Administrator';
      case AdminRole.moderator:
        return 'Moderator';
      case AdminRole.viewer:
        return 'Viewer';
    }
  }

  /// Get role color for UI
  String getRoleColor(AdminRole role) {
    switch (role) {
      case AdminRole.superAdmin:
        return '#FF0000'; // Red
      case AdminRole.admin:
        return '#FF6600'; // Orange
      case AdminRole.moderator:
        return '#0066FF'; // Blue
      case AdminRole.viewer:
        return '#666666'; // Gray
    }
  }
}