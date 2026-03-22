import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/report.dart';
import '../utils/constants.dart';
import '../models/offline_report.dart';
import '../models/hive_adapters.dart';
import '../services/offline_storage_service.dart';
import '../services/background_sync_service.dart';
import '../services/supabase_service.dart';
import '../utils/network_helper.dart';

class EnhancedReportService {
  // Create report with online-first approach
  static Future<bool> createReport({
    required String title,
    required String description,
    required String category,
    required String priority,
    required String userId,
    required String userName,
    String? userEmail,
    Map<String, double>? location,
    String? address,
    String? imagePath,
  }) async {
    try {
      final reportId = 'report_${DateTime.now().millisecondsSinceEpoch}';
      final now = DateTime.now().toIso8601String();

      // Try to upload to Supabase first (ONLINE-FIRST approach)
      try {
        final response = await Supabase.instance.client.from('reports').insert({
          'user_id': userId,
          'title': title,
          'description': description,
          'category': category, // This will match department names!
          'priority': priority.toLowerCase(),
          'status': 'pending', // Use valid status values
          'latitude': location?['lat'] ?? 0.0,
          'longitude': location?['lng'] ?? 0.0,
          'address': address ?? '',
          'image_urls': imagePath != null && imagePath.isNotEmpty
              ? [imagePath]
              : [],
        });

        if (kDebugMode) {
          print('✅ Report uploaded to Supabase: $title');
          print('🔔 Department will be notified automatically!');
        }

        return true;
      } catch (e) {
        if (kDebugMode) print('⚠️ Supabase upload failed: $e');

        // FALLBACK: Save offline if upload fails
        if (kDebugMode) print('💾 Saving to offline storage as backup...');

        final offlineReport = OfflineReport(
          reportId: reportId,
          title: title,
          description: description,
          location: location ?? {'lat': 0.0, 'lng': 0.0},
          imagePath: imagePath,
          priority: priority,
          createdAt: DateTime.now(),
          syncStatus: SyncStatus.pending,
          category: category,
          userId: userId,
          userName: userName,
          userEmail: userEmail,
          address: address,
        );

        await OfflineStorageService.saveOfflineReport(offlineReport);

        // Attempt background sync
        await BackgroundSyncService.syncNow();

        if (kDebugMode) print('📲 Offline report queued for sync');
        return true;
      }
    } catch (e) {
      if (kDebugMode) print('❌ Critical error creating report: $e');
      return false;
    }
  }

  static ReportCategory _toReportCategory(String category) {
    final normalized = category.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
    switch (normalized) {
      case 'infrastructure':
        return ReportCategory.infrastructure;
      case 'utilities':
      case 'utility':
      case 'electric':
      case 'electricity':
        return ReportCategory.utilities;
      case 'water':
        return ReportCategory.water;
      case 'sanitation':
      case 'waste':
      case 'garbage':
        return ReportCategory.sanitation;
      case 'traffic':
      case 'road':
      case 'roads':
        return ReportCategory.traffic;
      case 'environment':
        return ReportCategory.environment;
      case 'security':
      case 'safety':
        return ReportCategory.security;
      case 'publicspaces':
      case 'publicspace':
      case 'parks':
      case 'park':
        return ReportCategory.publicSpaces;
      case 'transport':
        return ReportCategory.transport;
      default:
        return ReportCategory.other;
    }
  }

  static Priority _toPriority(String priority) {
    final normalized = priority.toLowerCase();
    if (normalized.contains('emergency')) return Priority.emergency;
    if (normalized.contains('urgent') || normalized.contains('critical')) {
      return Priority.urgent;
    }
    if (normalized.contains('high')) return Priority.high;
    if (normalized.contains('low')) return Priority.low;
    return Priority.medium;
  }

  // Get pending reports count
  static int getPendingReportsCount() {
    return OfflineStorageService.getPendingReportsCount();
  }

  // Check if device has pending reports
  static bool hasPendingReports() {
    return getPendingReportsCount() > 0;
  }

  // Get all pending reports
  static List<OfflineReport> getAllPendingReports() {
    return OfflineStorageService.getPendingReports();
  }

  // Delete all synced reports older than specified days
  static Future<void> cleanupOldReports({int days = 7}) async {
    try {
      await OfflineStorageService.deleteSyncedReportsOlderThan(
        Duration(days: days),
      );
      if (kDebugMode) print('✅ Cleaned up old reports');
    } catch (e) {
      if (kDebugMode) print('❌ Error cleaning up old reports: $e');
    }
  }

  // Get storage statistics
  static Map<String, int> getStorageStats() {
    return OfflineStorageService.getStorageStats();
  }
}
