// ignore_for_file: undefined_method, undefined_getter, undefined_identifier, undefined_class, argument_type_not_assignable, uri_does_not_exist, body_might_complete_normally, instance_access_to_static_member, unchecked_use_of_nullable_value, unused_element, unused_import, undefined_named_parameter, use_build_context_synchronously
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/offline_report_service.dart';
import '../services/auth_service_supabase.dart';
import '../utils/network_helper.dart';

class EnhancedReportService {
  final OfflineReportService _offlineService = OfflineReportService();
  final AuthServiceSupabase _authService = AuthServiceSupabase();

  /// Enhanced report creation that works both online and offline
  Future<Map<String, dynamic>> createReport(
    Map<String, dynamic> reportData,
    File? imageFile,
  ) async {
    try {
      // Extract data from reportData map
      final title = reportData['title'] as String? ?? '';
      final description = reportData['description'] as String? ?? '';
      final category = reportData['category'] as String? ?? 'other';
      final priority = reportData['priority'] as String? ?? 'medium';
      final latitude = (reportData['latitude'] as num?)?.toDouble() ?? 0.0;
      final longitude = (reportData['longitude'] as num?)?.toDouble() ?? 0.0;
      final address = reportData['address'] as String? ?? 'Unknown location';
      final imagePath = imageFile?.path ?? '';

      // Get current user info
      final currentUser = Supabase.instance.client.auth.currentUser;
      final userId = currentUser?.id ?? 'anonymous';
      final userName =
          currentUser?.userMetadata?['name'] as String? ?? 'Anonymous User';
      final userEmail = currentUser?.email;

      // Check if we're online
      final isOnline = await NetworkHelper.hasInternetConnection();

      if (isOnline) {
        try {
          // Try to submit directly using existing auth service
          await _authService.createReport(reportData, imageFile);

          return {
            'success': true,
            'online': true,
            'message': '✅ Report submitted successfully!',
            'isEmergency': reportData['is_emergency'] == true,
          };
        } catch (e) {
          if (kDebugMode) print('Direct submission failed, saving offline: $e');
          // Fall back to offline storage
          return await _saveOfflineWithFallback(
            title: title,
            description: description,
            location: address,
            latitude: latitude,
            longitude: longitude,
            category: category,
            priority: priority,
            imagePath: imagePath,
            userId: userId,
            userName: userName,
            userEmail: userEmail,
            isEmergency: reportData['is_emergency'] == true,
          );
        }
      } else {
        // We're offline, save locally
        return await _saveOfflineWithFallback(
          title: title,
          description: description,
          location: address,
          latitude: latitude,
          longitude: longitude,
          category: category,
          priority: priority,
          imagePath: imagePath,
          userId: userId,
          userName: userName,
          userEmail: userEmail,
          isEmergency: reportData['is_emergency'] == true,
        );
      }
    } catch (e) {
      if (kDebugMode) print('Error in enhanced report creation: $e');
      return {
        'success': false,
        'online': false,
        'message': '❌ Failed to create report: ${e.toString()}',
        'isEmergency': false,
      };
    }
  }

  /// Save report offline with enhanced messaging
  Future<Map<String, dynamic>> _saveOfflineWithFallback({
    required String title,
    required String description,
    required String location,
    required double latitude,
    required double longitude,
    required String category,
    required String priority,
    required String imagePath,
    required String userId,
    required String userName,
    String? userEmail,
    bool isEmergency = false,
  }) async {
    try {
      final result = await _offlineService.createReport(
        title: title,
        description: description,
        location: location,
        latitude: latitude,
        longitude: longitude,
        category: category,
        priority: priority,
        imagePath: imagePath,
        userId: userId,
        userName: userName,
        userEmail: userEmail,
      );

      // Enhance the message for emergency reports
      if (isEmergency) {
        result['message'] =
            '🚨 Emergency report saved offline! Will sync immediately when connected.';
        result['isEmergency'] = true;
      } else {
        result['isEmergency'] = false;
      }

      return result;
    } catch (e) {
      if (kDebugMode) print('Error saving offline report: $e');
      return {
        'success': false,
        'online': false,
        'message': '❌ Failed to save report offline: ${e.toString()}',
        'isEmergency': isEmergency,
      };
    }
  }

  /// Get offline stats for UI display
  Future<Map<String, int>> getOfflineStats() async {
    return await _offlineService.getOfflineStats();
  }

  /// Get pending reports count
  Future<int> getPendingReportsCount() async {
    return await _offlineService.getPendingReportsCount();
  }

  /// Check connectivity status
  Future<String> getConnectivityStatus() async {
    return await _offlineService.getConnectivityStatus();
  }

  /// Manual sync trigger
  Future<bool> syncNow() async {
    return await _offlineService.syncNow();
  }

  /// Check if device is online
  Future<bool> isOnline() async {
    return await _offlineService.isOnline();
  }
}
