import 'dart:io';
import 'package:flutter/foundation.dart';
import '../models/offline_report.dart';
import '../models/hive_adapters.dart';
import '../services/offline_storage_service.dart';
import '../services/auth_service.dart';
import '../utils/network_helper.dart';

class BackgroundSyncService {
  static bool _isSyncing = false;
  static AuthService? _authService;

  /// Lazy-load AuthService only when needed (after Supabase init)
  static AuthService get authService {
    _authService ??= AuthService();
    return _authService!;
  }

  // Initialize background sync service
  static Future<void> initialize() async {
    if (kDebugMode)
      print(
        '✅ Background sync service initialized (simplified - no workmanager)',
      );

    // Listen to network connectivity changes
    NetworkHelper.connectivityStream.listen((connectivityResult) {
      _onConnectivityChanged(connectivityResult);
    });
  }

  // Handle connectivity changes
  static void _onConnectivityChanged(connectivityResult) async {
    if (kDebugMode)
      print('🔄 Network connectivity changed: $connectivityResult');

    // Check if we have internet and pending reports
    final hasInternet = await NetworkHelper.hasInternetConnection();
    final hasPendingReports =
        OfflineStorageService.getPendingReportsCount() > 0;

    if (hasInternet && hasPendingReports && !_isSyncing) {
      if (kDebugMode)
        print(
          '🌐 Network available and pending reports found, starting sync...',
        );
      await syncNow();
    }
  }

  // Manual sync trigger
  static Future<bool> syncNow() async {
    if (_isSyncing) {
      if (kDebugMode) print('⏳ Sync already in progress, skipping...');
      return false;
    }

    _isSyncing = true;

    try {
      if (kDebugMode) print('🔄 Starting sync process...');

      // Check network connectivity
      final hasInternet = await NetworkHelper.hasInternetConnection();
      if (!hasInternet) {
        if (kDebugMode) print('❌ No internet connection, sync cancelled');
        return false;
      }

      // Check authentication
      if (authService.currentUser == null) {
        if (kDebugMode) print('❌ User not authenticated, sync cancelled');
        return false;
      }

      // Get pending reports
      final pendingReports = OfflineStorageService.getPendingReports();
      if (pendingReports.isEmpty) {
        if (kDebugMode) print('✅ No pending reports to sync');
        return true;
      }

      if (kDebugMode)
        print('📊 Found ${pendingReports.length} pending reports to sync');

      int successCount = 0;
      int failureCount = 0;

      // Sync each report
      for (final report in pendingReports) {
        try {
          await _syncSingleReport(report);
          successCount++;
          if (kDebugMode) print('✅ Successfully synced: ${report.title}');
        } catch (e) {
          failureCount++;
          if (kDebugMode) print('❌ Failed to sync ${report.title}: $e');

          // Mark as failed for now (could implement retry logic later)
          await OfflineStorageService.updateReportSyncStatus(
            report.reportId,
            SyncStatus.failed,
          );
        }
      }

      if (kDebugMode) {
        print(
          '📊 Sync completed: $successCount successful, $failureCount failed',
        );
      }

      return successCount > 0;
    } catch (e) {
      if (kDebugMode) print('❌ Sync process failed: $e');
      return false;
    } finally {
      _isSyncing = false;
    }
  }

  // Sync a single report to Supabase
  static Future<void> _syncSingleReport(OfflineReport report) async {
    // Prepare report data for Supabase
    final reportData = {
      'title': report.title,
      'description': report.description,
      'category': report.category.toUpperCase(),
      'priority': report.priority.toUpperCase(),
      'latitude': report.location['lat'],
      'longitude': report.location['lng'],
      'address': report.address,
      'ai_analysis_confidence': 0.0,
      'ai_suggestions': <String>[],
      'emergency_analysis': {
        'isEmergency': report.priority.toUpperCase() == 'HIGH',
        'emergencyScore': report.priority.toUpperCase() == 'HIGH' ? 0.8 : 0.2,
        'detectedKeywords': <String>[],
        'suggestedPriority': report.priority.toUpperCase(),
      },
      'is_emergency': report.priority.toUpperCase() == 'HIGH',
      'emergency_keywords': <String>[],
    };

    // Handle image file
    File? imageFile;
    if (report.imagePath != null && report.imagePath!.isNotEmpty) {
      imageFile = File(report.imagePath!);
      if (!await imageFile.exists()) {
        if (kDebugMode) print('⚠️ Image file not found: ${report.imagePath}');
        imageFile = null;
      }
    }

    // Create a placeholder image file if none exists
    if (imageFile == null) {
      // Create a temporary placeholder file
      imageFile = File('${report.imagePath ?? ''}_placeholder.jpg');
      await imageFile.writeAsBytes([
        0xFF,
        0xD8,
        0xFF,
        0xE0,
      ]); // Minimal JPEG header
    }

    // Upload to Supabase
    await authService.createReport(reportData, imageFile);

    // Mark as synced in local storage
    await OfflineStorageService.updateReportSyncStatus(
      report.reportId,
      SyncStatus.synced,
    );

    // Clean up placeholder file if created
    if (report.imagePath == null && await imageFile.exists()) {
      await imageFile.delete();
    }
  }

  // Get sync statistics
  static Map<String, int> getSyncStats() {
    return OfflineStorageService.getStorageStats();
  }

  // Check if sync is currently running
  static bool get isSyncing => _isSyncing;

  // Force sync all pending reports (for manual trigger)
  static Future<void> forceSyncAll() async {
    if (kDebugMode) print('🚀 Force sync triggered by user');
    await syncNow();
  }

  // Retry failed reports
  static Future<void> retryFailedReports() async {
    if (kDebugMode) print('🔄 Retrying failed reports...');

    // Get all failed reports
    final allReports = OfflineStorageService.getAllOfflineReports();
    final failedReports = allReports
        .where((report) => report.syncStatus == SyncStatus.failed)
        .toList();

    if (failedReports.isEmpty) {
      if (kDebugMode) print('✅ No failed reports to retry');
      return;
    }

    // Reset them to pending and sync
    for (final report in failedReports) {
      await OfflineStorageService.updateReportSyncStatus(
        report.reportId,
        SyncStatus.pending,
      );
    }

    await syncNow();
  }
}
