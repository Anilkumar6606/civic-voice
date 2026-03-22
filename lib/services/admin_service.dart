// ✅ Supabase-based Admin Service (disabled Firebase)
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';
import '../models/user.dart';

enum AdminSessionStatus {
  notAuthenticated,
  notAdmin,
  active,
  deactivated,
  banned,
}

enum AdminRole { superAdmin, admin, moderator, viewer }

enum AdminPermission {
  full,
  userManagement,
  reportManagement,
  analytics,
  systemConfig,
  adminManagement,
}

/// Supabase-based AdminService
class AdminService {
  static SupabaseClient get _supabase {
    try {
      return Supabase.instance.client;
    } catch (e) {
      if (kDebugMode) print('Supabase error: $e');
      throw Exception('Supabase not initialized');
    }
  }

  Future<bool> isSuperAdmin() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return false;

      final response = await _supabase
          .from('admin_users')
          .select()
          .eq('user_id', user.id)
          .eq('role', 'super_admin')
          .single();

      return response != null;
    } catch (e) {
      if (kDebugMode) print('Error checking super admin: $e');
      return false;
    }
  }

  Future<AdminRole?> getCurrentAdminRole() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return null;

      final response = await _supabase
          .from('admin_users')
          .select('role')
          .eq('user_id', user.id)
          .maybeSingle();

      if (response == null) return null;

      return _stringToRole(response['role']);
    } catch (e) {
      if (kDebugMode) print('Error getting admin role: $e');
      return null;
    }
  }

  Stream<List<Map<String, dynamic>>> getAllAdminsStream() {
    return _supabase
        .from('admin_users')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false);
  }

  Future<bool> createAdmin({
    required String email,
    required String password,
    required String displayName,
    required AdminRole role,
    List<String> permissions = const ['user_management', 'report_management'],
  }) async {
    try {
      // 1. Create auth user
      final authResponse = await _supabase.auth.signUp(
        email: email,
        password: password,
      );

      if (authResponse.user == null) return false;

      // 2. Create admin record
      await _supabase.from('admin_users').insert({
        'user_id': authResponse.user!.id,
        'email': email,
        'display_name': displayName,
        'role': _roleToString(role),
        'permissions': permissions,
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
    required AdminRole newRole,
    List<String>? newPermissions,
  }) async {
    try {
      final updateData = <String, dynamic>{'role': _roleToString(newRole)};
      if (newPermissions != null) {
        updateData['permissions'] = newPermissions;
      }

      await _supabase.from('admin_users').update(updateData).eq('id', adminId);

      return true;
    } catch (e) {
      if (kDebugMode) print('Error updating admin role: $e');
      return false;
    }
  }

  Future<bool> deactivateAdmin(String adminId) async {
    try {
      await _supabase
          .from('admin_users')
          .update({'is_active': false})
          .eq('id', adminId);
      return true;
    } catch (e) {
      if (kDebugMode) print('Error deactivating admin: $e');
      return false;
    }
  }

  Future<bool> reactivateAdmin(String adminId) async {
    try {
      await _supabase
          .from('admin_users')
          .update({'is_active': true})
          .eq('id', adminId);
      return true;
    } catch (e) {
      if (kDebugMode) print('Error reactivating admin: $e');
      return false;
    }
  }

  Future<bool> deleteAdmin(String adminId) async {
    try {
      await _supabase.from('admin_users').delete().eq('id', adminId);
      return true;
    } catch (e) {
      if (kDebugMode) print('Error deleting admin: $e');
      return false;
    }
  }

  Future<bool> isAdmin() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return false;

      final response = await _supabase
          .from('admin_users')
          .select()
          .eq('user_id', user.id)
          .eq('is_active', true)
          .maybeSingle();

      return response != null;
    } catch (e) {
      if (kDebugMode) print('Error checking admin: $e');
      return false;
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

  AdminRole? _stringToRole(String? role) {
    switch (role) {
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

  List<String> getRolePermissions(AdminRole role) {
    switch (role) {
      case AdminRole.superAdmin:
        return ['full', 'admin_management'];
      case AdminRole.admin:
        return [
          'user_management',
          'report_management',
          'analytics',
          'system_config',
        ];
      case AdminRole.moderator:
        return ['report_management', 'user_management'];
      case AdminRole.viewer:
        return ['analytics'];
    }
  }

  Stream<Map<String, dynamic>> getDashboardStats() {
    return Stream.periodic(
      const Duration(seconds: 5),
      (count) => count,
    ).asyncMap((_) async {
      try {
        final totalReports = await _supabase
            .from('reports')
            .count(CountOption.exact);

        final totalUsers = await _supabase
            .from('users')
            .count(CountOption.exact);

        return {
          'totalReports': totalReports,
          'totalUsers': totalUsers,
          'lastUpdated': DateTime.now(),
        };
      } catch (e) {
        if (kDebugMode) print('Error getting dashboard stats: $e');
        return {'lastUpdated': DateTime.now()};
      }
    });
  }

  Stream<Map<String, dynamic>> getAnalyticsData() {
    return Stream.periodic(
      const Duration(seconds: 10),
      (count) => count,
    ).asyncMap((_) async {
      try {
        final reports = await _supabase
            .from('reports')
            .select('status, category');

        return {'reports': reports, 'lastUpdated': DateTime.now()};
      } catch (e) {
        if (kDebugMode) print('Error getting analytics: $e');
        return {'lastUpdated': DateTime.now()};
      }
    });
  }

  /// Get current admin data
  Future<Map<String, dynamic>?> getAdminData() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) return null;

      final response = await _supabase
          .from('admin_users')
          .select()
          .eq('user_id', user.id)
          .maybeSingle();

      return response;
    } catch (e) {
      if (kDebugMode) print('Error getting admin data: $e');
      return null;
    }
  }

  /// Get system health status
  Stream<Map<String, dynamic>> getSystemHealth() {
    return Stream.periodic(
      const Duration(seconds: 30),
      (count) => count,
    ).asyncMap((_) async {
      try {
        final reportsCount = await _supabase
            .from('reports')
            .count(CountOption.exact);
        final usersCount = await _supabase
            .from('users')
            .count(CountOption.exact);

        return {
          'status': 'healthy',
          'reportsCount': reportsCount,
          'usersCount': usersCount,
          'lastChecked': DateTime.now(),
        };
      } catch (e) {
        if (kDebugMode) print('Error getting system health: $e');
        return {
          'status': 'error',
          'error': e.toString(),
          'lastChecked': DateTime.now(),
        };
      }
    });
  }

  /// Get admin activity logs
  Stream<List<Map<String, dynamic>>> getAdminLogs({int limit = 50}) {
    return _supabase
        .from('admin_logs')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .limit(limit);
  }

  /// Get all users stream
  Stream<List<AppUser>> getAllUsersStream({int limit = 100}) {
    return _supabase
        .from('users')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .limit(limit)
        .map((List<dynamic> data) {
          return data
              .map(
                (map) => AppUser.fromJson(
                  map as Map<String, dynamic>,
                  (map as Map<String, dynamic>)['id'] as String,
                ),
              )
              .toList();
        });
  }

  /// Update user status (ban/unban)
  Future<bool> updateUserStatus(String userId, bool isBanned) async {
    try {
      await _supabase
          .from('users')
          .update({'is_banned': isBanned})
          .eq('id', userId);
      return true;
    } catch (e) {
      if (kDebugMode) print('Error updating user status: $e');
      return false;
    }
  }

  /// Dummy firestore getter for compatibility (not used in Supabase)
  dynamic get firestore => null;
}
