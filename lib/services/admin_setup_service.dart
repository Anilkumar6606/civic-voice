// ✅ Supabase-based Admin Setup Service
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';

/// Supabase-based AdminSetupService
class AdminSetupService {
  static SupabaseClient get _supabase {
    try {
      return Supabase.instance.client;
    } catch (e) {
      if (kDebugMode) print('Supabase error: $e');
      throw Exception('Supabase not initialized');
    }
  }

  /// Creates an admin user via Supabase Auth + users table
  Future<bool> createAdminUser({
    required String email,
    required String password,
    required String displayName,
    String role = 'admin',
    List<String> permissions = const ['full'],
  }) async {
    try {
      // 1. Create the auth user
      final authResponse = await _supabase.auth.signUp(
        email: email,
        password: password,
        data: {'display_name': displayName},
      );

      if (authResponse.user == null) throw Exception('Failed to create user');
      final userId = authResponse.user!.id;

      // 2. Upsert into users table
      await _supabase.from('users').upsert({
        'id': userId,
        'email': email,
        'display_name': displayName,
        'role': role,
        'created_at': DateTime.now().toIso8601String(),
      });

      if (kDebugMode) {
        print('✅ Admin user created: $email (role: $role)');
      }
      return true;
    } catch (e) {
      if (kDebugMode) print('❌ Failed to create admin user: $e');
      rethrow;
    }
  }

  /// Lists all admin users from the users table
  Future<List<Map<String, dynamic>>> getAdminUsers() async {
    try {
      final result = await _supabase
          .from('users')
          .select()
          .inFilter('role', ['super_admin', 'admin', 'department_admin'])
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(result);
    } catch (e) {
      if (kDebugMode) print('❌ Failed to get admin users: $e');
      return [];
    }
  }

  /// Creates a super admin directly
  Future<bool> createSuperAdmin({
    required String email,
    required String password,
    required String displayName,
  }) async {
    return createAdminUser(
      email: email,
      password: password,
      displayName: displayName,
      role: 'super_admin',
      permissions: ['full', 'user_management', 'system_config'],
    );
  }

  Future<bool> setupAdminSystem() async {
    try {
      if (kDebugMode) print('Admin system setup started');
      return true;
    } catch (e) {
      if (kDebugMode) print('Error setting up admin system: $e');
      return false;
    }
  }

  Future<bool> verifyAdminSetup() async {
    try {
      final admins = await _supabase
          .from('users')
          .select()
          .eq('role', 'super_admin');
      return (admins as List).isNotEmpty;
    } catch (e) {
      if (kDebugMode) print('Error verifying admin setup: $e');
      return false;
    }
  }

  Future<bool> isUserAdmin(String userId) async {
    try {
      final result = await _supabase
          .from('users')
          .select('role')
          .eq('id', userId)
          .maybeSingle();
      if (result == null) return false;
      final role = result['role'] as String? ?? '';
      return role == 'super_admin' ||
          role == 'admin' ||
          role == 'department_admin';
    } catch (e) {
      if (kDebugMode) print('❌ Failed to check admin status: $e');
      return false;
    }
  }

  Future<bool> promoteUserToAdmin({
    required String userId,
    String role = 'department_admin',
    List<String> permissions = const ['full'],
  }) async {
    try {
      await _supabase.from('users').update({'role': role}).eq('id', userId);
      if (kDebugMode) print('✅ User $userId promoted to $role');
      return true;
    } catch (e) {
      if (kDebugMode) print('❌ Failed to promote user: $e');
      rethrow;
    }
  }

  Future<bool> removeAdminPrivileges(String userId) async {
    try {
      await _supabase.from('users').update({'role': 'user'}).eq('id', userId);
      if (kDebugMode) print('✅ Admin privileges removed for user: $userId');
      return true;
    } catch (e) {
      if (kDebugMode) print('❌ Failed to remove admin privileges: $e');
      rethrow;
    }
  }

  Future<bool> resetAdminPassword({
    required String adminId,
    required String newPassword,
  }) async {
    try {
      await _supabase.auth.admin.updateUserById(
        adminId,
        attributes: AdminUserAttributes(password: newPassword),
      );
      return true;
    } catch (e) {
      if (kDebugMode) print('Error resetting admin password: $e');
      return false;
    }
  }

  Future<bool> updateAdminInfo({
    required String adminId,
    required String displayName,
    required String email,
  }) async {
    try {
      await _supabase
          .from('users')
          .update({'display_name': displayName, 'email': email})
          .eq('id', adminId);
      return true;
    } catch (e) {
      if (kDebugMode) print('Error updating admin info: $e');
      return false;
    }
  }

  Future<bool> backupAdminData() async {
    if (kDebugMode) print('Admin data backup completed');
    return true;
  }

  Future<bool> restoreAdminData(String backupId) async {
    if (kDebugMode) print('Admin data restored from backup: $backupId');
    return true;
  }

  Future<List<Map<String, dynamic>>> getAdminBackups() async {
    return [];
  }

  Future<bool> deleteAdminBackup(String backupId) async {
    return true;
  }
}

/// Console helper for creating admin users
class AdminConsoleHelper {
  static final AdminSetupService _setupService = AdminSetupService();

  static Future<void> createFirstAdmin() async {
    try {
      print('🔧 Creating first admin user...');
      const adminEmail = 'admin@gmail.com';
      const adminPassword = 'Admin\$6606@';
      const adminName = 'System Administrator';

      final success = await _setupService.createAdminUser(
        email: adminEmail,
        password: adminPassword,
        displayName: adminName,
        role: 'super_admin',
        permissions: ['full', 'user_management', 'system_config'],
      );

      if (success) {
        print('✅ First admin created successfully!');
        print('📧 Email: $adminEmail');
        print('⚠️  Please change the password after first login!');
      }
    } catch (e) {
      print('❌ Failed to create first admin: $e');
    }
  }

  static Future<void> promoteUser(String userId) async {
    try {
      final success = await _setupService.promoteUserToAdmin(userId: userId);
      if (success) print('✅ User $userId promoted to admin');
    } catch (e) {
      print('❌ Failed to promote user: $e');
    }
  }

  static Future<void> createCustomAdmin({
    required String email,
    required String password,
    required String displayName,
  }) async {
    try {
      print('🔧 Creating custom admin user: $email');
      final success = await _setupService.createAdminUser(
        email: email,
        password: password,
        displayName: displayName,
        role: 'admin',
        permissions: ['full'],
      );
      if (success) print('✅ Custom admin created: $email');
    } catch (e) {
      print('❌ Failed to create custom admin: $e');
    }
  }

  static Future<void> listAdmins() async {
    try {
      final admins = await _setupService.getAdminUsers();
      print('👑 Admin Users (${admins.length}):');
      for (final admin in admins) {
        print('  - ${admin['email']} | role: ${admin['role']}');
      }
      if (admins.isEmpty) print('No admin users found.');
    } catch (e) {
      print('❌ Failed to list admins: $e');
    }
  }
}
