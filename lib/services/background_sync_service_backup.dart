// ignore_for_file: undefined_method, undefined_getter, undefined_identifier, undefined_class, argument_type_not_assignable, uri_does_not_exist, body_might_complete_normally, instance_access_to_static_member, unchecked_use_of_nullable_value, unused_element, unused_import, undefined_named_parameter, use_build_context_synchronously
import 'dart:io';
import 'package:workmanager/workmanager.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:math';

import '../models/offline_report.dart';
import 'offline_storage_service.dart';
import '../utils/network_helper.dart';

class BackgroundSyncService {
  static const String _syncTaskName = 'syncOfflineReports';
  static const String _syncTaskTag = 'civic_voice_sync';

  final OfflineStorageService _storageService = OfflineStorageService();

  // Initialize background sync
  static Future<void> initialize() async {
    if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
      try {
        await Workmanager().initialize(
          callbackDispatcher,
          isInDebugMode: kDebugMode,
        );
        await _schedulePeriodicSync();
        if (kDebugMode) print('✅ Background sync service initialized');
      } catch (e) {
        if (kDebugMode) print('❌ Failed to initialize background sync: $e');
      }
    }
  }

  // Schedule periodic sync every 15 minutes
  static Future<void> _schedulePeriodicSync() async {
    try {
      await Workmanager().registerPeriodicTask(
        _syncTaskName,
        _syncTaskTag,
        frequency: const Duration(minutes: 15),
        constraints: Constraints(
          networkType: NetworkType.connected,
          requiresBatteryNotLow: true,
          requiresCharging: false,
          requiresDeviceIdle: false,
          requiresStorageNotLow: true,
        ),
      );
      if (kDebugMode) print('✅ Periodic sync scheduled every 15 minutes');
    } catch (e) {
      if (kDebugMode) print('❌ Failed to schedule periodic sync: $e');
    }
  }

  // Manual sync trigger
  Future<bool> syncNow() async {
    try {
      if (kDebugMode) print('🔄 Starting manual sync...');
      return await _performSync();
    } catch (e) {
      if (kDebugMode) print('❌ Manual sync failed: $e');
      return false;
    }
  }

  // Check if device is online
  Future<bool> isOnline() async {
    try {
      return await NetworkHelper.hasInternetConnection();
    } catch (e) {
      if (kDebugMode) print('❌ Error checking online status: $e');
      return false;
    }
  }

  // Main sync logic
  Future<bool> _performSync() async {
    try {
      // Check connectivity
      if (!await isOnline()) {
        if (kDebugMode) print('🔴 Device is offline, skipping sync');
        return false;
      }

      // Get pending reports
      final pendingReports = await _storageService.getPendingReports();
      if (pendingReports.isEmpty) {
        if (kDebugMode) print('✅ No pending reports to sync');
        return true;
      }

      if (kDebugMode)
        print('🔄 Syncing ${pendingReports.length} pending reports...');

      // Sort by priority: emergency reports first
      pendingReports.sort((a, b) {
        if (a.priority == 'emergency' && b.priority != 'emergency') return -1;
        if (b.priority == 'emergency' && a.priority != 'emergency') return 1;
        return a.createdAt.compareTo(b.createdAt);
      });

      int syncedCount = 0;
      int failedCount = 0;

      // Process each report
      for (final report in pendingReports) {
        try {
          // Update status to syncing
          report.syncStatus = SyncStatus.syncing;
          await _storageService.updateReport(report);

          final success = await _syncSingleReport(report);
          if (success) {
            syncedCount++;
            // Update sync status
            report.syncStatus = SyncStatus.synced;
            await _storageService.updateReport(report);

            if (kDebugMode) print('✅ Synced report: ${report.id}');
          } else {
            failedCount++;
            report.syncStatus = SyncStatus.failed;
            report.retryCount++;
            await _storageService.updateReport(report);

            if (kDebugMode) print('❌ Failed to sync report: ${report.id}');
          }
        } catch (e) {
          failedCount++;
          report.syncStatus = SyncStatus.failed;
          report.retryCount++;
          await _storageService.updateReport(report);

          if (kDebugMode) print('❌ Error syncing report ${report.id}: $e');
        }
      }

      if (kDebugMode) {
        print('📊 Sync completed: $syncedCount synced, $failedCount failed');
      }

      // Clean up successfully synced reports after 24 hours
      await _cleanupSyncedReports();

      return syncedCount > 0 || failedCount == 0;
    } catch (e) {
      if (kDebugMode) print('❌ Sync service error: $e');
      return false;
    }
  }

  // Sync a single report
  Future<bool> _syncSingleReport(OfflineReport report) async {
    try {
      // Check for duplicates using conflict resolution
      final isDuplicate = await _checkForDuplicates(report);
      if (isDuplicate) {
        if (kDebugMode)
          print(
            '🔄 Duplicate report detected, marking as synced: ${report.id}',
          );
        return true; // Consider as synced since it already exists
      }

      // Prepare report data for Supabase
      final reportData = {
        'title': report.title,
        'description': report.description,
        'location': report.address ?? report.location,
        'latitude': report.latitude,
        'longitude': report.longitude,
        'category': report.category,
        'priority': report.priority,
        'status': 'pending',
        'created_at': report.createdAt.toIso8601String(),
        'user_id': report.userId,
      };

      // Upload image if exists
      String? imageUrl;
      if (report.imagePath.isNotEmpty) {
        imageUrl = await _uploadImage(report.imagePath);
        if (imageUrl != null) {
          reportData['image_url'] = imageUrl;
        }
      }

      // Insert report to Supabase
      final response = await Supabase.instance.client
          .from('reports')
          .insert(reportData)
          .select()
          .single();

      if (response != null && response['id'] != null) {
        // Update local report with server ID
        report.serverId = response['id'].toString();
        return true;
      }

      return false;
    } catch (e) {
      if (kDebugMode) print('❌ Error syncing single report: $e');
      return false;
    }
  }

  // Check for duplicate reports within 100m radius and 24 hours
  Future<bool> _checkForDuplicates(OfflineReport report) async {
    try {
      final response = await Supabase.instance.client
          .from('reports')
          .select('id, latitude, longitude, created_at')
          .gte(
            'created_at',
            report.createdAt
                .subtract(const Duration(hours: 24))
                .toIso8601String(),
          )
          .lte(
            'created_at',
            report.createdAt.add(const Duration(hours: 24)).toIso8601String(),
          );

      for (final existingReport in response) {
        final distance = _calculateDistance(
          report.latitude,
          report.longitude,
          (existingReport['latitude'] as num).toDouble(),
          (existingReport['longitude'] as num).toDouble(),
        );

        if (distance <= 100) {
          // Within 100 meters
          return true;
        }
      }

      return false;
    } catch (e) {
      if (kDebugMode) print('❌ Error checking duplicates: $e');
      return false;
    }
  }

  // Calculate distance between two coordinates in meters using Haversine formula
  double _calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const double earthRadius = 6371000; // Earth's radius in meters
    final double dLat = _toRadians(lat2 - lat1);
    final double dLon = _toRadians(lon2 - lon1);

    final double a =
        sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(lat1)) *
            cos(_toRadians(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);
    final double c = 2 * atan2(sqrt(a), sqrt(1 - a));

    return earthRadius * c;
  }

  double _toRadians(double degrees) {
    return degrees * (pi / 180);
  }

  // Upload image to Supabase storage
  Future<String?> _uploadImage(String imagePath) async {
    try {
      final file = File(imagePath);
      if (!await file.exists()) return null;

      final fileName = 'offline_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final response = await Supabase.instance.client.storage
          .from('report-images')
          .upload(fileName, file);

      if (response.isNotEmpty) {
        return Supabase.instance.client.storage
            .from('report-images')
            .getPublicUrl(fileName);
      }

      return null;
    } catch (e) {
      if (kDebugMode) print('❌ Error uploading image: $e');
      return null;
    }
  }

  // Clean up synced reports older than 24 hours
  Future<void> _cleanupSyncedReports() async {
    try {
      final cutoffDate = DateTime.now().subtract(const Duration(hours: 24));
      await _storageService.deleteSyncedReportsOlderThan(cutoffDate);
      if (kDebugMode) print('🧹 Cleaned up old synced reports');
    } catch (e) {
      if (kDebugMode) print('❌ Error cleaning up reports: $e');
    }
  }

  // Get sync statistics
  Future<Map<String, int>> getSyncStats() async {
    try {
      final pendingCount = await _storageService.getPendingReportsCount();
      final syncedCount = await _storageService.getSyncedReportsCount();
      final failedCount = await _storageService.getFailedReportsCount();

      return {
        'pending': pendingCount,
        'synced': syncedCount,
        'failed': failedCount,
      };
    } catch (e) {
      if (kDebugMode) print('❌ Error getting sync stats: $e');
      return {'pending': 0, 'synced': 0, 'failed': 0};
    }
  }

  // Retry failed reports
  Future<void> retryFailedReports() async {
    try {
      final failedReports = await _storageService.getFailedReports();
      for (final report in failedReports) {
        report.syncStatus = SyncStatus.pending;
        report.retryCount = 0; // Reset retry count
        await _storageService.updateReport(report);
      }

      // Trigger immediate sync
      await syncNow();
      if (kDebugMode)
        print('🔄 Retrying ${failedReports.length} failed reports');
    } catch (e) {
      if (kDebugMode) print('❌ Error retrying failed reports: $e');
    }
  }

  // Cancel all background tasks
  static Future<void> cancelSync() async {
    try {
      await Workmanager().cancelByTag(_syncTaskTag);
      if (kDebugMode) print('🛑 Background sync cancelled');
    } catch (e) {
      if (kDebugMode) print('❌ Error cancelling sync: $e');
    }
  }
}

// Background task callback
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      if (kDebugMode) print('🔄 Background sync task started');

      // Initialize Hive for background task
      if (!Hive.isAdapterRegistered(0)) {
        Hive.registerAdapter(OfflineReportAdapter());
      }

      final syncService = BackgroundSyncService();
      final success = await syncService._performSync();

      if (kDebugMode)
        print(
          success ? '✅ Background sync completed' : '❌ Background sync failed',
        );
      return Future.value(success);
    } catch (e) {
      if (kDebugMode) print('❌ Background sync task failed: $e');
      return Future.value(false);
    }
  });
}
