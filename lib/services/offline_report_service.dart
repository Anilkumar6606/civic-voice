import 'package:flutter/foundation.dart';
import '../models/offline_report.dart';
import '../models/hive_adapters.dart';
import '../services/offline_storage_service.dart';

class OfflineReportService {
  // Create offline report
  static Future<bool> createOfflineReport({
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
      final report = OfflineReport(
        reportId: 'offline_${DateTime.now().millisecondsSinceEpoch}',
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

      await OfflineStorageService.saveOfflineReport(report);
      
      if (kDebugMode) {
        print('✅ Offline report created: ${report.title}');
      }

      return true;
    } catch (e) {
      if (kDebugMode) print('❌ Error creating offline report: $e');
      return false;
    }
  }

  // Get pending reports count
  static int getPendingReportsCount() {
    return OfflineStorageService.getPendingReportsCount();
  }

  // Get all pending reports
  static List<OfflineReport> getAllPendingReports() {
    return OfflineStorageService.getPendingReports();
  }

  // Delete offline report
  static Future<bool> deleteOfflineReport(String reportId) async {
    try {
      await OfflineStorageService.deleteReport(reportId);
      if (kDebugMode) print('✅ Deleted offline report: $reportId');
      return true;
    } catch (e) {
      if (kDebugMode) print('❌ Error deleting offline report: $e');
      return false;
    }
  }

  // Cleanup old synced reports
  static Future<void> cleanupOldReports({int days = 7}) async {
    try {
      await OfflineStorageService.deleteSyncedReportsOlderThan(Duration(days: days));
      if (kDebugMode) print('✅ Cleaned up old reports');
    } catch (e) {
      if (kDebugMode) print('❌ Error cleaning up: $e');
    }
  }
}