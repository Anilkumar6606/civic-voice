import 'dart:io';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/admin_request.dart';
import '../models/department_admin.dart';
import '../utils/network_helper.dart';
import '../utils/env_config.dart';
import 'location_service.dart';

class AuthService {
  static SupabaseClient _getSupabaseClient() {
    try {
      return Supabase.instance.client;
    } catch (e) {
      throw Exception('Supabase not initialized. Error: $e');
    }
  }

  // Instance getter (not static) - only called after service instantiation
  SupabaseClient get _supabase => _getSupabaseClient();

  static const String _sessionKey = 'supabase_session';
  static const String _userEmailKey = 'user_email';

  // Current user getter
  User? get currentUser => _supabase.auth.currentUser;

  // Auth state stream
  Stream<AuthState> get authStateChanges => _supabase.auth.onAuthStateChange;

  // Check if user has a valid session
  bool get hasValidSession {
    final session = _supabase.auth.currentSession;
    if (session == null) return false;

    // Check if session is expired
    final expiresAt = DateTime.fromMillisecondsSinceEpoch(
      session.expiresAt! * 1000,
    );
    return DateTime.now().isBefore(expiresAt);
  }

  // Save session to SharedPreferences as backup
  Future<void> _saveSessionBackup() async {
    try {
      final session = _supabase.auth.currentSession;
      if (session != null) {
        final prefs = await SharedPreferences.getInstance();
        // Store session data as JSON
        final sessionData = {
          'access_token': session.accessToken,
          'refresh_token': session.refreshToken,
          'expires_at': session.expiresAt,
          'user_id': session.user.id,
          'user_email': session.user.email,
        };
        await prefs.setString(_sessionKey, jsonEncode(sessionData));
        await prefs.setString(_userEmailKey, session.user.email ?? '');

        if (kDebugMode) {
          print('💾 Session backup saved');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Failed to save session backup: $e');
      }
    }
  }

  // Load session from SharedPreferences backup
  Future<bool> _loadSessionBackup() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final sessionString = prefs.getString(_sessionKey);
      final userEmail = prefs.getString(_userEmailKey);

      if (sessionString != null && userEmail != null) {
        if (kDebugMode) {
          print('💾 Found session backup for: $userEmail');
        }

        // Parse the JSON session data
        final sessionData = jsonDecode(sessionString) as Map<String, dynamic>;
        final accessToken = sessionData['access_token'] as String?;
        final refreshToken = sessionData['refresh_token'] as String?;
        final expiresAt = sessionData['expires_at'] as int?;

        // Check if the backed up session is still valid
        if (expiresAt != null) {
          final expirationDate = DateTime.fromMillisecondsSinceEpoch(
            expiresAt * 1000,
          );
          if (DateTime.now().isAfter(expirationDate)) {
            if (kDebugMode) {
              print('⚠️ Backed up session expired, attempting refresh...');
            }
          }
        }

        if (accessToken != null && refreshToken != null) {
          // Try to set the session using access and refresh tokens
          try {
            final response = await _supabase.auth.refreshSession(refreshToken);

            if (response.session != null) {
              if (kDebugMode) {
                print('✅ Session restored from backup');
                print('👤 User: ${response.session!.user.email}');
              }

              // Update the backup with the new session data
              await _saveSessionBackup();
              return true;
            }
          } catch (refreshError) {
            if (kDebugMode) {
              print('❌ Failed to refresh backed up session: $refreshError');
            }

            // If refresh fails, clear the invalid backup
            await _clearSessionBackup();
          }
        }
      } else {
        if (kDebugMode) {
          print('💾 No session backup found');
        }
      }

      return false;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Failed to load session backup: $e');
      }

      // Clear potentially corrupted backup data
      await _clearSessionBackup();
      return false;
    }
  }

  // Clear session backup
  Future<void> _clearSessionBackup() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_sessionKey);
      await prefs.remove(_userEmailKey);

      if (kDebugMode) {
        print('🗑️ Session backup cleared');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Failed to clear session backup: $e');
      }
    }
  }

  // Recover session from storage
  Future<bool> recoverSession() async {
    try {
      if (kDebugMode) {
        print('🔄 Attempting to recover session...');
      }

      // First check if we already have a valid current session
      final currentSession = _supabase.auth.currentSession;
      if (currentSession != null) {
        final expiresAt = DateTime.fromMillisecondsSinceEpoch(
          currentSession.expiresAt! * 1000,
        );
        if (DateTime.now().isBefore(expiresAt)) {
          if (kDebugMode) {
            print('✅ Valid session already exists');
            print('👤 User: ${currentSession.user.email}');
            print('⏰ Expires: $expiresAt');
          }
          await _saveSessionBackup(); // Update backup
          return true;
        } else {
          if (kDebugMode) {
            print('⚠️ Current session expired, attempting refresh...');
          }
        }
      }

      // Try Supabase's built-in session recovery
      try {
        final response = await _supabase.auth.refreshSession();

        if (response.session != null) {
          if (kDebugMode) {
            print('✅ Session recovered via Supabase refresh');
            print('👤 User: ${response.session!.user.email}');
          }
          await _saveSessionBackup(); // Save backup for future
          return true;
        }
      } catch (e) {
        if (kDebugMode) {
          print('⚠️ Supabase refresh failed: $e');
        }

        // If refresh fails with authentication error, clear corrupted session
        if (e.toString().contains('invalid_grant') ||
            e.toString().contains('invalid refresh token') ||
            e.toString().contains('refresh_token_not_found')) {
          if (kDebugMode) {
            print('🗑️ Clearing corrupted session data...');
          }
          await _clearSessionBackup();

          // Also clear any Supabase stored session
          try {
            await _supabase.auth.signOut();
          } catch (signOutError) {
            if (kDebugMode) {
              print('⚠️ Error during cleanup sign out: $signOutError');
            }
          }
        }
      }

      // If Supabase recovery fails, try our backup method
      if (kDebugMode) {
        print('🔄 Trying backup session recovery...');
      }

      final backupRecovered = await _loadSessionBackup();
      if (backupRecovered) {
        if (kDebugMode) {
          print('✅ Session recovered from backup');
        }
        return true;
      }

      if (kDebugMode) {
        print('❌ No session to recover');
      }
      return false;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Session recovery failed: $e');
      }

      // On any recovery error, clear potentially corrupted data
      await _clearSessionBackup();
      return false;
    }
  }

  // Initialize auth service
  static Future<void> initialize() async {
    try {
      // Supabase should already be initialized in main.dart
      if (kDebugMode) {
        print('✅ AuthService initialized with Supabase');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ AuthService initialization failed: $e');
      }
      rethrow;
    }
  }

  // Sign up with email and password
  Future<AuthResponse> signUpWithEmail(
    String email,
    String password, {
    String? displayName,
  }) async {
    try {
      if (kDebugMode) {
        print('📝 Attempting sign up for: $email');
      }

      final response = await _supabase.auth
          .signUp(
            email: email,
            password: password,
            data: displayName != null ? {'display_name': displayName} : null,
          )
          .timeout(const Duration(seconds: 30)); // 30-second timeout

      if (response.user != null) {
        // Create user profile in the database
        await _createUserProfile(response.user!, displayName);

        // If no session was created, try to sign in automatically
        if (response.session == null) {
          print(
            '⚠️ No session created during signup, attempting auto-login...',
          );
          try {
            final loginResponse = await signInWithEmail(email, password);
            if (loginResponse.session != null) {
              print('✅ Auto-login successful after registration');
              return loginResponse;
            }
          } catch (e) {
            print('⚠️ Auto-login failed: $e');
            // Continue with original response anyway
          }
        }

        // Save session backup for persistence
        await _saveSessionBackup();
        if (kDebugMode) {
          print('✅ Sign up successful: $email');
        }
      }

      return response;
    } on TimeoutException catch (e) {
      if (kDebugMode) {
        print('⏱️ Sign up timeout: $e');
      }
      throw Exception(
        'Sign up request timed out. Server is taking too long to respond. Please try again.',
      );
    } catch (e) {
      if (kDebugMode) {
        print('❌ Sign up error: $e');
      }

      final errorStr = e.toString().toLowerCase();

      // Provide user-friendly error messages
      if (errorStr.contains('failed host lookup') ||
          errorStr.contains('socketexception') ||
          errorStr.contains('no address associated') ||
          errorStr.contains('unable to connect') ||
          errorStr.contains('connection refused')) {
        throw Exception(
          'Cannot connect to the server. Please check your internet connection and try again.',
        );
      } else if (errorStr.contains('already exists')) {
        throw Exception(
          'This email is already registered. Please login instead.',
        );
      } else if (errorStr.contains('weak password')) {
        throw Exception(
          'Password is too weak. Use uppercase, lowercase, and numbers.',
        );
      } else if (errorStr.contains('invalid email')) {
        throw Exception('Please enter a valid email address.');
      }

      rethrow;
    }
  }

  // Sign in with email and password
  Future<AuthResponse> signInWithEmail(String email, String password) async {
    try {
      if (kDebugMode) {
        print('🔑 Attempting sign in for: $email');
      }

      final response = await _supabase.auth
          .signInWithPassword(email: email, password: password)
          .timeout(
            const Duration(seconds: 30),
          ); // 30-second timeout for auth operation

      if (response.user != null) {
        await _updateLastLogin(response.user!.id);
        // Save session backup for persistence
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
      }

      final errorStr = e.toString().toLowerCase();

      // Provide user-friendly error messages
      if (errorStr.contains('failed host lookup') ||
          errorStr.contains('socketexception') ||
          errorStr.contains('no address associated') ||
          errorStr.contains('unable to connect') ||
          errorStr.contains('connection refused')) {
        throw Exception(
          'Cannot connect to the server. Please check your internet connection and try again.',
        );
      } else if (errorStr.contains('invalid login credentials') ||
          errorStr.contains('wrong password') ||
          errorStr.contains('unauthorized')) {
        throw Exception('Invalid email or password. Please try again.');
      } else if (errorStr.contains('user not found') ||
          errorStr.contains('accounts do not exist')) {
        throw Exception('This email is not registered. Please sign up first.');
      }

      rethrow;
    }
  }

  // Sign out
  Future<void> signOut() async {
    try {
      if (kDebugMode) {
        print('🔓 Signing out user...');
      }

      await _supabase.auth.signOut();

      // Clear session backup
      await _clearSessionBackup();

      if (kDebugMode) {
        print('✅ User signed out successfully');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Sign out error: $e');
      }
      // Even if sign out fails, clear local session data
      await _clearSessionBackup();
      rethrow;
    }
  }

  // Force clear all session data (for troubleshooting)
  Future<void> clearAllSessionData() async {
    try {
      if (kDebugMode) {
        print('🗑️ Force clearing all session data...');
      }

      // Clear Supabase session
      try {
        await _supabase.auth.signOut();
      } catch (e) {
        if (kDebugMode) {
          print('⚠️ Error clearing Supabase session: $e');
        }
      }

      // Clear local session backup
      await _clearSessionBackup();

      // Clear any additional local storage
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();

      if (kDebugMode) {
        print('✅ All session data cleared');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error clearing session data: $e');
      }
    }
  }

  // Reset password
  Future<void> resetPassword(String email) async {
    try {
      await _supabase.auth.resetPasswordForEmail(email);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Reset password error: $e');
      }
      rethrow;
    }
  }

  // Create user profile in database
  Future<void> _createUserProfile(User user, String? displayName) async {
    try {
      await _supabase.from('users').insert({
        'id': user.id,
        'email': user.email,
        'display_name': displayName ?? user.userMetadata?['display_name'] ?? '',
        'created_at': DateTime.now().toIso8601String(),
        'role': 'user',
      });
    } catch (e) {
      if (kDebugMode) {
        print('❌ Create user profile error: $e');
      }
      // Don't rethrow as user creation succeeded, profile creation is secondary
    }
  }

  // Update last login
  Future<void> _updateLastLogin(String userId) async {
    try {
      // Note: last_login column doesn't exist in schema, skipping
      // Users table stores lastLogin in auth.users, not in public.users
      if (kDebugMode) {
        print('ℹ️ Last login tracking via auth system');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Update last login error: $e');
      }
    }
  }

  // Get user role information
  Future<Map<String, dynamic>> getUserRoleInfo() async {
    final user = currentUser;
    if (user == null) {
      return {'role': 'guest', 'data': null};
    }

    try {
      // First, check the users table for role information
      final userResult = await _supabase
          .from('users')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      if (userResult != null) {
        final userRole = userResult['role'] as String?;

        // If user is marked as super_admin in users table, return that
        if (userRole == 'super_admin') {
          return {'role': 'super_admin', 'data': userResult};
        }

        // If user is marked as department_admin, verify with department_admins table
        if (userRole == 'department_admin') {
          final deptAdminResult = await _supabase
              .from('department_admins')
              .select()
              .eq('user_id', user.id)
              .eq('status', 'active')
              .maybeSingle();

          if (deptAdminResult != null) {
            return {'role': 'department_admin', 'data': deptAdminResult};
          } else {
            // User marked as department_admin but no active record found
            // Update their role back to user
            await _supabase
                .from('users')
                .update({'role': 'user'})
                .eq('id', user.id);
            return {'role': 'user', 'data': userResult};
          }
        }

        // Return the user's role from users table (could be 'user' or other)
        return {'role': userRole ?? 'user', 'data': userResult};
      }

      // If no user record found, create one with default role
      await _createUserProfile(user, user.userMetadata?['display_name']);
      return {'role': 'user', 'data': null};
    } catch (e) {
      if (kDebugMode) {
        print('❌ Get user role error: $e');
      }
      return {'role': 'user', 'data': null};
    }
  }

  // Check if current user is department admin
  Future<bool> isDepartmentAdmin() async {
    final user = currentUser;
    if (user == null) return false;

    try {
      final result = await _supabase
          .from('department_admins')
          .select()
          .eq('user_id', user.id)
          .eq('status', 'active')
          .maybeSingle();

      return result != null;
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
      final result = await _supabase
          .from('department_admins')
          .select()
          .eq('user_id', user.id)
          .maybeSingle();

      if (result != null) {
        return DepartmentAdmin.fromMap(result);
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
      final result = await _supabase
          .from('admin_requests')
          .select()
          .eq('user_id', user.id)
          .eq('status', 'pending')
          .maybeSingle();

      if (result != null) {
        return AdminRequest.fromMap(result);
      }
      return null;
    } catch (e) {
      if (kDebugMode) {
        print('Error getting pending admin request: $e');
      }
      return null;
    }
  }

  // Submit admin request
  Future<void> submitAdminRequest(AdminRequest request) async {
    try {
      await _supabase.from('admin_requests').insert(request.toMap());

      if (kDebugMode) {
        print('✅ Admin request submitted successfully');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error submitting admin request: $e');
      }
      rethrow;
    }
  }

  // Approve admin request (department admin only)
  Future<void> approveAdminRequest(
    String requestId,
    String requestUserId,
    Map<String, dynamic> requestData,
  ) async {
    final currentUserData = currentUser;
    if (currentUserData == null || !await isDepartmentAdmin()) {
      throw Exception(
        'Unauthorized: Only department admins can approve requests',
      );
    }

    try {
      // Start a transaction-like operation
      // 1. Update the request status
      await _supabase
          .from('admin_requests')
          .update({
            'status': 'approved',
            'reviewed_at': DateTime.now().toIso8601String(),
            'reviewed_by': currentUserData.id,
          })
          .eq('id', requestId);

      // 2. Create department admin record
      await _supabase.from('department_admins').insert({
        'user_id': requestUserId,
        'email': requestData['email'],
        'full_name': requestData['full_name'],
        'department': requestData['department'],
        'role': requestData['requested_role'],
        'permissions': ['read', 'update', 'delete'], // Default permissions
        'created_at': DateTime.now().toIso8601String(),
        'created_by': currentUserData.id,
        'status': 'active',
      });

      // 3. Update user role
      await _supabase
          .from('users')
          .update({'role': 'department_admin'})
          .eq('id', requestUserId);

      if (kDebugMode) {
        print('✅ Admin request approved and department admin created');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error approving admin request: $e');
      }
      rethrow;
    }
  }

  // Create super admin (for initial setup or emergency access)
  Future<void> createSuperAdmin(String userId) async {
    try {
      // Update user role to super_admin
      await _supabase
          .from('users')
          .update({
            'role': 'super_admin',
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', userId);

      if (kDebugMode) {
        print('✅ Super admin created successfully for user: $userId');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error creating super admin: $e');
      }
      rethrow;
    }
  }

  // Promote current user to super admin (for testing purposes)
  Future<void> promoteSelfToSuperAdmin() async {
    final user = currentUser;
    if (user == null) {
      throw Exception('No user logged in');
    }

    await createSuperAdmin(user.id);
  }

  // Create department admin directly (for self-registration)
  Future<void> createDepartmentAdmin(
    String userId,
    String email,
    String fullName,
    String department,
  ) async {
    try {
      // 1. Update user role
      await _supabase
          .from('users')
          .update({'role': 'department_admin'})
          .eq('id', userId);

      // 2. Create department admin record
      await _supabase.from('department_admins').insert({
        'user_id': userId,
        'email': email,
        'full_name': fullName,
        'department': department,
        'role': 'department_admin',
        'status': 'active',
        'created_at': DateTime.now().toIso8601String(),
        'created_by': userId, // Self-created
      });

      if (kDebugMode) {
        print('✅ Department admin created successfully for $email');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error creating department admin: $e');
      }
      rethrow;
    }
  }

  // Reject admin request (department admin only)
  Future<void> rejectAdminRequest(String requestId, String reviewNotes) async {
    final currentUserData = currentUser;
    if (currentUserData == null || !await isDepartmentAdmin()) {
      throw Exception(
        'Unauthorized: Only department admins can reject requests',
      );
    }

    try {
      await _supabase
          .from('admin_requests')
          .update({
            'status': 'rejected',
            'reviewed_at': DateTime.now().toIso8601String(),
            'reviewed_by': currentUserData.id,
            'review_notes': reviewNotes,
          })
          .eq('id', requestId);

      if (kDebugMode) {
        print('✅ Admin request rejected');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error rejecting admin request: $e');
      }
      rethrow;
    }
  }

  // Get reports for a specific department
  Future<List<Map<String, dynamic>>> getDepartmentReports(
    String department,
  ) async {
    try {
      final result = await _supabase
          .from('reports')
          .select()
          .order('created_at', ascending: false);

      final target = _normalizeDepartmentKey(department);
      final rows = List<Map<String, dynamic>>.from(result);

      return rows
          .where((report) => _reportMatchesDepartment(report, target))
          .toList(growable: false);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getting department reports: $e');
      }
      return [];
    }
  }

  // Get all reports (for location-based filtering)
  Future<List<Map<String, dynamic>>> getAllReports() async {
    try {
      final result = await _supabase
          .from('reports')
          .select('''
            *,
            users:user_id (
              full_name,
              email
            )
          ''')
          .order('created_at', ascending: false);

      if (kDebugMode) {
        print('✅ Fetched ${result.length} reports from Supabase');
      }

      return List<Map<String, dynamic>>.from(result);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getting all reports: $e');
      }
      return [];
    }
  }

  // Get reports within radius of user's location
  Future<List<Map<String, dynamic>>> getNearbyReports(
    double latitude,
    double longitude, {
    double radiusKm = 10.0,
  }) async {
    try {
      // Get all reports first
      final allReports = await getAllReports();

      // Filter reports within radius using location service
      final LocationService locationService = LocationService();
      final nearbyReports = locationService.filterReportsByRadius(
        allReports,
        latitude,
        longitude,
        radiusKm,
      );

      if (kDebugMode) {
        print(
          '📍 Found ${nearbyReports.length} reports within ${radiusKm}km radius',
        );
      }

      return nearbyReports;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getting nearby reports: $e');
      }
      return [];
    }
  }

  // Create a new report with image upload
  Future<void> createReport(
    Map<String, dynamic> reportData,
    File imageFile,
  ) async {
    try {
      if (currentUser == null) {
        throw 'User not authenticated. Please sign in to create a report.';
      }

      // Upload image to Supabase Storage
      final fileName =
          '${DateTime.now().millisecondsSinceEpoch}_${currentUser!.id}.jpg';
      final imageBytes = await imageFile.readAsBytes();

      await _supabase.storage
          .from('report-images')
          .uploadBinary(
            fileName,
            imageBytes,
            fileOptions: const FileOptions(contentType: 'image/jpeg'),
          );

      // Get public URL for the uploaded image
      final imageUrl = _supabase.storage
          .from('report-images')
          .getPublicUrl(fileName);

      final normalizedCategory = _normalizeCategory(reportData['category']);
      final normalizedPriority = _normalizePriority(reportData['priority']);
      final department = _mapCategoryToDepartment(normalizedCategory);

      // Attempt 1: richer schema (supports feed model + department routing)
      final richData = {
        ...reportData,
        'user_id': currentUser!.id,
        'user_name':
            currentUser!.userMetadata?['full_name'] ??
            currentUser!.email ??
            'User',
        'user_email': currentUser!.email,
        'title': reportData['title'],
        'description': reportData['description'],
        'category': normalizedCategory,
        'priority': normalizedPriority,
        'status': 'ReportStatus.submitted',
        'department': department,
        'assigned_department': department,
        'image_url': imageUrl,
        'image_urls': [imageUrl],
        'location': {
          'latitude':
              reportData['latitude'] ?? reportData['location']?['lat'] ?? 0,
          'longitude':
              reportData['longitude'] ?? reportData['location']?['lng'] ?? 0,
        },
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      };

      List<dynamic> reportResponse;
      try {
        reportResponse = await _supabase
            .from('reports')
            .insert(richData)
            .select();
      } catch (richError) {
        if (kDebugMode) {
          print(
            '⚠️ Rich report schema insert failed, retrying fallback: $richError',
          );
        }

        // Attempt 2: strict/minimal schema
        final fallbackData = {
          'user_id': currentUser!.id,
          'title': reportData['title'],
          'description': reportData['description'],
          'category': _toPlainCategory(normalizedCategory),
          'priority': _toPlainPriority(normalizedPriority),
          'status': 'pending',
          'latitude': reportData['latitude'] ?? reportData['location']?['lat'],
          'longitude':
              reportData['longitude'] ?? reportData['location']?['lng'],
          'location_name': reportData['address'],
          'address': reportData['address'],
          'image_url': imageUrl,
          'created_at': DateTime.now().toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        };

        reportResponse = await _supabase
            .from('reports')
            .insert(fallbackData)
            .select();
      }

      if (kDebugMode) {
        print('✅ Report created successfully with image');
      }

      if (reportResponse.isNotEmpty) {
        final reportId = reportResponse.first['id']?.toString();
        if (reportId != null && reportId.isNotEmpty) {
          final createdAt =
              reportResponse.first['created_at']?.toString() ??
              DateTime.now().toIso8601String();
          final address =
              reportResponse.first['address']?.toString() ??
              reportData['address']?.toString() ??
              '';
          await _createUserAndDepartmentNotifications(
            reportId: reportId,
            title: reportData['title']?.toString() ?? 'New Report',
            description: reportData['description']?.toString() ?? '',
            category: normalizedCategory,
            department: department,
            address: address,
            imageUrl: imageUrl,
            createdAt: createdAt,
          );
        }
      }

      // Handle emergency alerts if this is an emergency report
      final isEmergency = reportData['is_emergency'] == true;
      if (isEmergency && reportResponse.isNotEmpty) {
        final reportId = reportResponse.first['id'];
        if (kDebugMode) {
          print('🚨 Emergency report detected, sending alerts...');
        }

        // Import emergency services dynamically to avoid circular dependencies
        try {
          // This will be handled by database triggers and edge functions
          // The emergency alert will be automatically sent via the trigger
          if (kDebugMode) {
            print('✅ Emergency alert process initiated for report: $reportId');
          }
        } catch (alertError) {
          if (kDebugMode) {
            print(
              '❌ Emergency alert failed but report was created: $alertError',
            );
          }
          // Don't fail the report creation if alert fails
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error creating report: $e');
      }
      rethrow;
    }
  }

  String _normalizeCategory(dynamic category) {
    final raw = (category ?? '').toString().trim().toLowerCase();
    if (raw.contains('water')) return 'ReportCategory.water';
    if (raw.contains('light') || raw.contains('utilit')) {
      return 'ReportCategory.utilities';
    }
    if (raw.contains('sanitation') ||
        raw.contains('waste') ||
        raw.contains('garbage')) {
      return 'ReportCategory.sanitation';
    }
    if (raw.contains('traffic') || raw.contains('road'))
      return 'ReportCategory.traffic';
    if (raw.contains('environment')) return 'ReportCategory.environment';
    if (raw.contains('security') || raw.contains('safety'))
      return 'ReportCategory.security';
    if (raw.contains('public') && raw.contains('space'))
      return 'ReportCategory.publicSpaces';
    if (raw.contains('transport')) return 'ReportCategory.transport';
    if (raw.contains('infrastructure')) return 'ReportCategory.infrastructure';
    return 'ReportCategory.other';
  }

  String _normalizePriority(dynamic priority) {
    final raw = (priority ?? '').toString().trim().toLowerCase();
    if (raw.contains('emergency')) return 'Priority.emergency';
    if (raw.contains('urgent') || raw.contains('critical') || raw == 'high') {
      return 'Priority.high';
    }
    if (raw.contains('low')) return 'Priority.low';
    return 'Priority.medium';
  }

  String _toPlainCategory(String normalizedCategory) {
    if (normalizedCategory.contains('water')) return 'water';
    if (normalizedCategory.contains('utilities')) return 'utilities';
    if (normalizedCategory.contains('sanitation')) return 'sanitation';
    if (normalizedCategory.contains('traffic')) return 'traffic';
    if (normalizedCategory.contains('environment')) return 'environment';
    if (normalizedCategory.contains('security')) return 'security';
    if (normalizedCategory.contains('publicSpaces')) return 'public_spaces';
    if (normalizedCategory.contains('transport')) return 'transport';
    if (normalizedCategory.contains('infrastructure')) return 'infrastructure';
    return 'other';
  }

  String _toPlainPriority(String normalizedPriority) {
    if (normalizedPriority.contains('high') ||
        normalizedPriority.contains('emergency')) {
      return 'high';
    }
    if (normalizedPriority.contains('low')) return 'low';
    return 'medium';
  }

  String _mapCategoryToDepartment(String normalizedCategory) {
    if (normalizedCategory.contains('water')) {
      return 'Water Supply & Sewerage Department';
    }
    if (normalizedCategory.contains('utilities')) {
      return 'Electricity Department';
    }
    if (normalizedCategory.contains('sanitation')) {
      return 'Sanitation & Waste Management Department';
    }
    if (normalizedCategory.contains('traffic') ||
        normalizedCategory.contains('transport')) {
      return 'Traffic Department';
    }
    if (normalizedCategory.contains('environment')) {
      return 'Environment & Parks Department';
    }
    if (normalizedCategory.contains('security')) {
      return 'Law & Order (Police) Department';
    }
    if (normalizedCategory.contains('publicSpaces') ||
        normalizedCategory.contains('infrastructure')) {
      return 'Public Works Department (PWD)';
    }
    return 'Public Health Department';
  }

  Future<void> _createUserAndDepartmentNotifications({
    required String reportId,
    required String title,
    required String description,
    required String category,
    required String department,
    required String address,
    required String imageUrl,
    required String createdAt,
  }) async {
    try {
      // Notify report owner
      await _supabase.from('notifications').insert({
        'user_id': currentUser!.id,
        'title': 'Report submitted',
        'message':
            'Your report "$title" has been submitted and routed to $department.',
        'type': 'info',
        'is_read': false,
        'metadata': {
          'report_id': reportId,
          'category': category,
          'department': department,
          'status': 'submitted',
          'title': title,
          'description': description,
          'address': address,
          'image_url': imageUrl,
          'created_at': createdAt,
        },
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      if (kDebugMode) print('⚠️ User notification not stored: $e');
    }

    try {
      final admins = await _supabase
          .from('department_admins')
          .select('user_id, department, status');

      final targetDepartment = _normalizeDepartmentKey(department);
      final targets = (admins as List)
          .where((row) {
            final status = (row['status'] ?? '').toString().toLowerCase();
            final dep = _normalizeDepartmentKey(
              (row['department'] ?? '').toString(),
            );
            return status == 'active' && dep == targetDepartment;
          })
          .map((row) => row['user_id']?.toString())
          .whereType<String>()
          .where((id) => id.isNotEmpty)
          .toSet()
          .toList();

      for (final adminUserId in targets) {
        await _supabase.from('notifications').insert({
          'user_id': adminUserId,
          'title': 'New department report',
          'message':
              'A new "$title" issue with image/location details has been assigned to your department.',
          'type': 'warning',
          'is_read': false,
          'metadata': {
            'report_id': reportId,
            'category': category,
            'department': department,
            'status': 'submitted',
            'assigned': true,
            'title': title,
            'description': description,
            'address': address,
            'image_url': imageUrl,
            'created_at': createdAt,
          },
          'created_at': DateTime.now().toIso8601String(),
        });
      }
    } catch (e) {
      if (kDebugMode) print('⚠️ Department notifications not stored: $e');
    }

    try {
      // Also notify super admins so all reports are visible for monitoring
      final superAdmins = await _supabase
          .from('users')
          .select('id, role')
          .eq('role', 'super_admin');

      for (final row in (superAdmins as List)) {
        final adminId = row['id']?.toString();
        if (adminId == null || adminId.isEmpty) continue;

        await _supabase.from('notifications').insert({
          'user_id': adminId,
          'title': 'New report for monitoring',
          'message':
              'New civic report "$title" submitted to $department. Monitor progress from admin panel.',
          'type': 'info',
          'is_read': false,
          'metadata': {
            'report_id': reportId,
            'category': category,
            'department': department,
            'status': 'submitted',
            'title': title,
            'description': description,
            'address': address,
            'image_url': imageUrl,
            'created_at': createdAt,
            'monitoring': true,
          },
          'created_at': DateTime.now().toIso8601String(),
        });
      }
    } catch (e) {
      if (kDebugMode) print('⚠️ Super admin notifications not stored: $e');
    }
  }

  String _normalizeDepartmentKey(String value) {
    return value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  bool _reportMatchesDepartment(Map<String, dynamic> report, String target) {
    final directCandidates = <String>[
      (report['department'] ?? '').toString(),
      (report['assigned_department'] ?? '').toString(),
      (report['assigned_to'] ?? '').toString(),
    ];

    for (final raw in directCandidates) {
      if (raw.trim().isEmpty) continue;
      if (_normalizeDepartmentKey(raw) == target) {
        return true;
      }
    }

    final categoryRaw = (report['category'] ?? '').toString().toLowerCase();
    final mappedDepartment = _mapCategoryToDepartment(
      _normalizeCategory(categoryRaw),
    );
    return _normalizeDepartmentKey(mappedDepartment) == target;
  }

  // Fetch reports for current user
  Future<List<Map<String, dynamic>>> getUserReports() async {
    try {
      if (currentUser == null) {
        throw 'User not authenticated';
      }

      final response = await _supabase
          .from('reports')
          .select('''
            *,
            users:user_id (
              full_name,
              email
            )
          ''')
          .eq('user_id', currentUser!.id)
          .order('created_at', ascending: false);

      if (kDebugMode) {
        print('✅ Fetched ${response.length} user reports from Supabase');
      }

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error fetching user reports: $e');
      }
      return [];
    }
  }

  // Stream reports for real-time updates
  Stream<List<Map<String, dynamic>>> getReportsStream() {
    return _supabase
        .from('reports')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .map((data) => List<Map<String, dynamic>>.from(data));
  }

  // Handle auth exceptions
  String handleAuthException(dynamic error) {
    if (kDebugMode) {
      print('🔍 Handling auth exception: $error');
    }

    if (error is AuthException) {
      switch (error.message.toLowerCase()) {
        case 'invalid login credentials':
        case 'invalid credentials':
          return 'Invalid email or password. Please check your credentials and try again.';
        case 'email not confirmed':
          return 'Please confirm your email address before signing in.';
        case 'email already registered':
          return 'An account already exists with this email address.';
        case 'password is too short':
          return 'Password must be at least 6 characters.';
        case 'invalid email':
          return 'Please enter a valid email address.';
        case 'user not found':
          return 'No account found with this email address.';
        case 'too many requests':
          return 'Too many requests. Please wait a moment before trying again.';
        case 'weak password':
          return 'Password is too weak. Please choose a stronger password.';
        case 'signup disabled':
          return 'New account registration is currently disabled.';
        default:
          return 'Authentication error: ${error.message}';
      }
    }

    // Handle network and connection errors
    String errorString = error.toString().toLowerCase();

    if (errorString.contains('failed host lookup') ||
        errorString.contains('socketexception') ||
        errorString.contains('no address associated with hostname') ||
        errorString.contains('network is unreachable')) {
      return 'Unable to connect to the server. Please check your internet connection and try again.';
    }

    if (errorString.contains('timeout')) {
      return 'Connection timeout. Please check your internet connection and try again.';
    }

    if (errorString.contains('no internet connection')) {
      return 'No internet connection detected. Please check your network settings.';
    }

    if (errorString.contains(
      'unable to connect to the authentication server',
    )) {
      return 'Authentication server is temporarily unavailable. Please try again later.';
    }

    if (errorString.contains('no session created')) {
      return 'Login failed due to a server issue. Please try again.';
    }

    // Default error message
    return 'An unexpected error occurred. Please try again. If the problem persists, contact support.';
  }

  // Register as department admin (creates user account and department admin request)
  Future<bool> registerDepartmentAdmin({
    required String email,
    required String password,
    required String name,
    required String department,
  }) async {
    try {
      if (kDebugMode) {
        print(
          '📝 Registering department admin: $name ($email) for $department',
        );
      }

      // 1. Create user account
      final signUpResponse = await signUpWithEmail(
        email,
        password,
        displayName: name,
      );

      if (signUpResponse.user == null) {
        throw Exception('Failed to create user account');
      }

      final userId = signUpResponse.user!.id;

      if (kDebugMode) {
        print('✅ User account created: $userId');
      }

      // 2. Create department admin record (active status - no approval needed)
      await _supabase.from('department_admins').insert({
        'user_id': userId,
        'email': email,
        'full_name': name, // Note: Column is 'full_name', not 'name'
        'department': department,
        'status': 'active', // Directly active - no approval required
        'created_at': DateTime.now().toIso8601String(),
      });

      if (kDebugMode) {
        print('✅ Department admin registration completed - active immediately');
      }

      // 3. Set user role to department_admin in user metadata
      await _supabase.auth.updateUser(
        UserAttributes(
          data: {'role': 'department_admin', 'department': department},
        ),
      );

      if (kDebugMode) {
        print('✅ User role set to department_admin');
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Department admin registration error: $e');
      }
      rethrow;
    }
  }

  // Check if user is an active department admin
  Future<bool> isActiveDepartmentAdmin(String email) async {
    try {
      final normalizedEmail = email.trim().toLowerCase();
      final adminRecord = await _supabase
          .from('department_admins')
          .select()
          .ilike('email', normalizedEmail)
          .eq('status', 'active')
          .maybeSingle();

      if (kDebugMode) {
        print('🔍 Department admin check for $email: ${adminRecord != null}');
      }

      return adminRecord != null;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error checking department admin status: $e');
      }
      return false;
    }
  }

  // Get department info for an admin
  Future<Map<String, dynamic>?> getDepartmentAdminInfo(String email) async {
    try {
      final normalizedEmail = email.trim().toLowerCase();
      final adminRecord = await _supabase
          .from('department_admins')
          .select()
          .ilike('email', normalizedEmail)
          .eq('status', 'active')
          .maybeSingle();

      if (kDebugMode) {
        print('🏢 Department info: $adminRecord');
      }

      return adminRecord;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error fetching department admin info: $e');
      }
      return null;
    }
  }

  // Get department info for an admin by authenticated user id.
  Future<Map<String, dynamic>?> getDepartmentAdminInfoByUserId(
    String userId,
  ) async {
    try {
      final adminRecord = await _supabase
          .from('department_admins')
          .select()
          .eq('user_id', userId)
          .eq('status', 'active')
          .maybeSingle();

      if (kDebugMode) {
        print('🏢 Department info by user_id ($userId): $adminRecord');
      }

      return adminRecord;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error fetching department admin info by user_id: $e');
      }
      return null;
    }
  }

  // Check if email is super admin
  Future<bool> isSuperAdmin(String email) async {
    try {
      final userRecord = await _supabase
          .from('users')
          .select()
          .eq('email', email)
          .eq('role', 'super_admin')
          .maybeSingle();

      if (kDebugMode) {
        print('🔐 Super admin check for $email: ${userRecord != null}');
      }

      return userRecord != null;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error checking super admin status: $e');
      }
      return false;
    }
  }

  // Set super admin role by email
  Future<bool> setSuperAdminRole(String email) async {
    try {
      if (kDebugMode) {
        print('🔐 Setting super admin role for: $email');
      }

      // Find user by email first
      final userRecord = await _supabase
          .from('users')
          .select('id')
          .eq('email', email)
          .maybeSingle();

      if (userRecord == null) {
        if (kDebugMode) {
          print('❌ User not found: $email');
        }
        return false;
      }

      final userId = userRecord['id'];

      // Update role to super_admin
      await _supabase
          .from('users')
          .update({'role': 'super_admin'})
          .eq('id', userId);

      if (kDebugMode) {
        print('✅ Super admin role set for: $email');
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error setting super admin role: $e');
      }
      rethrow;
    }
  }
}
