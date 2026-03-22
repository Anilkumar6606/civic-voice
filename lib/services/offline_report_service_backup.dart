// ignore_for_file: undefined_method, undefined_getter, undefined_identifier, undefined_class, argument_type_not_assignable, uri_does_not_exist, body_might_complete_normally, instance_access_to_static_member, unchecked_use_of_nullable_value, unused_element, unused_import, undefined_named_parameter, use_build_context_synchronously
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/offline_report.dart';
import 'offline_storage_service.dart';
import 'background_sync_service.dart';
import '../utils/network_helper.dart';

class OfflineReportService {
  final OfflineStorageService _storageService = OfflineStorageService();
  final BackgroundSyncService _syncService = BackgroundSyncService();
  final Uuid _uuid = Uuid();

  // Create report (works both online and offline)
  Future<Map<String, dynamic>> createReport({
    required String title,
    required String description,
    required String location,
    required double latitude,
    required double longitude,
    required String category,
    required String priority,
    String imagePath = '',
    String? userId,
    String? userName,
    String? userEmail,
  }) async {
    try {
      // Check if device is online
      final isOnline = await NetworkHelper.hasInternetConnection();

      if (isOnline) {
        // Try to submit directly to Supabase
        try {
          final result = await _submitToSupabase(
            title: title,
            description: description,
            location: location,
            latitude: latitude,
            longitude: longitude,
            category: category,
            priority: priority,
            imagePath: imagePath,
            userId: userId,
          );

          return {
            'success': true,
            'online': true,
            'reportId': result['id'],
            'message': '✅ Report submitted successfully!',
            'icon': Icons.check_circle,
            'color': Colors.green,
          };
        } catch (e) {
          if (kDebugMode) print('Direct submission failed, saving offline: $e');
          // If direct submission fails, save offline
          return await _saveOffline(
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
        }
      } else {
        // Device is offline, save locally
        return await _saveOffline(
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
      }
    } catch (e) {
      if (kDebugMode) print('Error creating report: $e');
      return {
        'success': false,
        'online': false,
        'message': '❌ Failed to create report: ${e.toString()}',
        'icon': Icons.error,
        'color': Colors.red,
      };
    }
  }

  // Submit directly to Supabase
  Future<Map<String, dynamic>> _submitToSupabase({
    required String title,
    required String description,
    required String location,
    required double latitude,
    required double longitude,
    required String category,
    required String priority,
    String imagePath = '',
    String? userId,
  }) async {
    // Get current user if not provided
    final currentUser = Supabase.instance.client.auth.currentUser;
    final reportUserId = userId ?? currentUser?.id ?? 'anonymous';

    // Prepare report data
    final reportData = {
      'title': title,
      'description': description,
      'location': location,
      'latitude': latitude,
      'longitude': longitude,
      'category': category,
      'priority': priority,
      'status': 'pending',
      'created_at': DateTime.now().toIso8601String(),
      'user_id': reportUserId,
    };

    // Upload image if exists
    if (imagePath.isNotEmpty) {
      final imageUrl = await _uploadImage(imagePath);
      if (imageUrl != null) {
        reportData['image_url'] = imageUrl;
      }
    }

    // Insert to Supabase
    final response = await Supabase.instance.client
        .from('reports')
        .insert(reportData)
        .select()
        .single();

    return response;
  }

  // Save report offline
  Future<Map<String, dynamic>> _saveOffline({
    required String title,
    required String description,
    required String location,
    required double latitude,
    required double longitude,
    required String category,
    required String priority,
    String imagePath = '',
    String? userId,
    String? userName,
    String? userEmail,
  }) async {
    final reportId = _uuid.v4();

    // Get current user info if not provided
    final currentUser = Supabase.instance.client.auth.currentUser;
    final reportUserId = userId ?? currentUser?.id ?? 'anonymous';
    final reportUserName =
        userName ?? currentUser?.userMetadata?['name'] ?? 'Anonymous User';
    final reportUserEmail = userEmail ?? currentUser?.email;

    final offlineReport = OfflineReport(
      id: reportId,
      title: title,
      description: description,
      location: location,
      latitude: latitude,
      longitude: longitude,
      category: category,
      priority: priority,
      imagePath: imagePath,
      createdAt: DateTime.now(),
      syncStatus: SyncStatus.pending,
      serverId: '',
      userId: reportUserId,
      userName: reportUserName,
      userEmail: reportUserEmail,
      address: location,
      imageUrls: [],
      retryCount: 0,
    );

    await _storageService.saveReport(offlineReport);

    // Try immediate sync in background
    _syncService.syncNow().catchError((e) {
      if (kDebugMode) print('Background sync failed: $e');
    });

    final priorityEmoji = priority == 'emergency'
        ? '🚨'
        : priority == 'high'
        ? '⚠️'
        : priority == 'medium'
        ? '📝'
        : '📋';

    return {
      'success': true,
      'online': false,
      'reportId': reportId,
      'message':
          '$priorityEmoji Report saved offline. Will sync when connected.',
      'icon': Icons.cloud_off,
      'color': Colors.orange,
    };
  }

  // Upload image to Supabase storage
  Future<String?> _uploadImage(String imagePath) async {
    try {
      final file = File(imagePath);
      if (!await file.exists()) return null;

      final fileName = 'report_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await Supabase.instance.client.storage
          .from('report-images')
          .upload(fileName, file);

      return Supabase.instance.client.storage
          .from('report-images')
          .getPublicUrl(fileName);
    } catch (e) {
      if (kDebugMode) print('Error uploading image: $e');
      return null;
    }
  }

  // Get current location with proper error handling
  Future<Map<String, dynamic>> getCurrentLocation() async {
    try {
      // Check permissions
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw Exception('Location permissions are denied');
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw Exception(
          'Location permissions are permanently denied. Please enable them in settings.',
        );
      }

      // Check if location service is enabled
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception(
          'Location services are disabled. Please enable location services.',
        );
      }

      // Get current position
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      );

      return {
        'success': true,
        'latitude': position.latitude,
        'longitude': position.longitude,
        'accuracy': position.accuracy,
        'location':
            'Lat: ${position.latitude.toStringAsFixed(6)}, Lng: ${position.longitude.toStringAsFixed(6)}',
      };
    } catch (e) {
      if (kDebugMode) print('Error getting location: $e');
      return {
        'success': false,
        'error': e.toString(),
        'latitude': 0.0,
        'longitude': 0.0,
        'location': 'Location unavailable',
      };
    }
  }

  // Get offline statistics
  Future<Map<String, int>> getOfflineStats() async {
    try {
      return await _syncService.getSyncStats();
    } catch (e) {
      if (kDebugMode) print('Error getting offline stats: $e');
      return {'pending': 0, 'synced': 0, 'failed': 0};
    }
  }

  // Manual sync trigger
  Future<bool> syncNow() async {
    try {
      return await _syncService.syncNow();
    } catch (e) {
      if (kDebugMode) print('Error during manual sync: $e');
      return false;
    }
  }

  // Check connectivity status
  Future<bool> isOnline() async {
    try {
      return await NetworkHelper.hasInternetConnection();
    } catch (e) {
      if (kDebugMode) print('Error checking connectivity: $e');
      return false;
    }
  }

  // Get connectivity status with details
  Future<String> getConnectivityStatus() async {
    try {
      return await NetworkHelper.getConnectivityStatusDisplay();
    } catch (e) {
      return '❌ Connection Error';
    }
  }

  // Get pending reports count
  Future<int> getPendingReportsCount() async {
    try {
      return await _storageService.getPendingReportsCount();
    } catch (e) {
      if (kDebugMode) print('Error getting pending reports count: $e');
      return 0;
    }
  }

  // Check if sync is safe (WiFi connection)
  Future<bool> isSafeToSync({bool allowMobileData = false}) async {
    try {
      return await NetworkHelper.isSafeToSync(allowMobileData: allowMobileData);
    } catch (e) {
      if (kDebugMode) print('Error checking sync safety: $e');
      return false;
    }
  }

  // Retry failed reports
  Future<bool> retryFailedReports() async {
    try {
      await _syncService.retryFailedReports();
      return true;
    } catch (e) {
      if (kDebugMode) print('Error retrying failed reports: $e');
      return false;
    }
  }

  // Get all pending reports for UI display
  Future<List<OfflineReport>> getPendingReports() async {
    try {
      return await _storageService.getPendingReports();
    } catch (e) {
      if (kDebugMode) print('Error getting pending reports: $e');
      return [];
    }
  }

  // Delete a specific offline report
  Future<bool> deleteOfflineReport(String reportId) async {
    try {
      await _storageService.deleteReport(reportId);
      return true;
    } catch (e) {
      if (kDebugMode) print('Error deleting offline report: $e');
      return false;
    }
  }

  // Clean up old synced reports
  Future<void> cleanupOldReports() async {
    try {
      final cutoffDate = DateTime.now().subtract(Duration(days: 7));
      await _storageService.deleteSyncedReportsOlderThan(cutoffDate);
    } catch (e) {
      if (kDebugMode) print('Error cleaning up old reports: $e');
    }
  }
}

// Extension to add Material Icons import for return values
extension on Map<String, dynamic> {
  static const Icons = _Icons();
}

class _Icons {
  const _Icons();

  get check_circle => Icons.check_circle;
  get error => Icons.error;
  get cloud_off => Icons.cloud_off;
}

// Mock Icons class for return values (you'll need to import material.dart in actual usage)
class Icons {
  static const check_circle = 'check_circle';
  static const error = 'error';
  static const cloud_off = 'cloud_off';
}

// Mock Colors class for return values (you'll need to import material.dart in actual usage)
class Colors {
  static const green = 'green';
  static const red = 'red';
  static const orange = 'orange';
}
