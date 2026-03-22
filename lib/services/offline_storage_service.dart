import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import '../models/offline_report.dart';
import '../models/hive_adapters.dart';

class OfflineStorageService {
  static late Box<OfflineReport> _reportsBox;
  static late Box<String> _imagesBox; // Store image paths
  static late Box<Map<String, dynamic>> _actionsBox; // Store user actions
  
  static const String _reportsBoxName = 'offline_reports';
  static const String _imagesBoxName = 'offline_images';
  static const String _actionsBoxName = 'offline_actions';

  /// Initialize Hive and open boxes
  static Future<void> initialize() async {
    try {
      // Initialize Hive
      await Hive.initFlutter();
      
      // Register adapters
      if (!Hive.isAdapterRegistered(0)) {
        Hive.registerAdapter(OfflineReportAdapter());
      }
      
      // Open boxes
      _reportsBox = await Hive.openBox<OfflineReport>(_reportsBoxName);
      _imagesBox = await Hive.openBox<String>(_imagesBoxName);
      _actionsBox = await Hive.openBox<Map<String, dynamic>>(_actionsBoxName);
      
      if (kDebugMode) {
        print('💾 Offline storage initialized successfully');
        print('📊 Current reports in storage: ${_reportsBox.length}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error initializing offline storage: $e');
      }
      rethrow;
    }
  }

  /// Save report for offline sync
  static Future<void> saveOfflineReport(OfflineReport report) async {
    try {
      await _reportsBox.put(report.reportId, report);
      
      if (kDebugMode) {
        print('📱 Report saved offline: ${report.title}');
        print('📊 Total offline reports: ${_reportsBox.length}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error saving offline report: $e');
      }
      rethrow;
    }
  }

  /// Get all pending reports sorted by priority
  static List<OfflineReport> getPendingReports() {
    try {
      final pendingReports = _reportsBox.values
          .where((report) => 
              report.syncStatus == SyncStatus.pending || 
              report.syncStatus == SyncStatus.failed)
          .toList();

      // Sort by priority (emergency first) and then by creation time
      pendingReports.sort((a, b) {
        final priorityComparison = a.priorityWeight.compareTo(b.priorityWeight);
        if (priorityComparison != 0) return priorityComparison;
        return a.createdAt.compareTo(b.createdAt);
      });

      return pendingReports;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getting pending reports: $e');
      }
      return [];
    }
  }

  /// Get emergency reports that need immediate sync
  static List<OfflineReport> getEmergencyReports() {
    try {
      return _reportsBox.values
          .where((report) => 
              report.isEmergency && 
              (report.syncStatus == SyncStatus.pending || report.syncStatus == SyncStatus.failed))
          .toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getting emergency reports: $e');
      }
      return [];
    }
  }

  /// Get all reports by status
  static List<OfflineReport> getReportsByStatus(String status) {
    try {
      return _reportsBox.values
          .where((report) => report.syncStatus == status)
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getting reports by status: $e');
      }
      return [];
    }
  }

  /// Update sync status of a report (alias for updateSyncStatus)
  static Future<void> updateReportSyncStatus(String reportId, SyncStatus status) async {
    await updateSyncStatus(reportId, status);
  }

  /// Get all offline reports
  static List<OfflineReport> getAllOfflineReports() {
    try {
      return _reportsBox.values.toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getting all offline reports: $e');
      }
      return [];
    }
  }

  /// Update sync status of a report
  static Future<void> updateSyncStatus(String reportId, SyncStatus status) async {
    try {
      final report = _reportsBox.get(reportId);
      if (report != null) {
        report.syncStatus = status;
        
        // Increment retry count if failed
        if (status == SyncStatus.failed) {
          report.retryCount++;
        } else if (status == SyncStatus.synced) {
          // Reset retry count on successful sync
          report.retryCount = 0;
        }
        
        await report.save();
        
        if (kDebugMode) {
          print('🔄 Updated sync status for ${report.title}: $status');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error updating sync status: $e');
      }
      rethrow;
    }
  }

  /// Update a report (for use by background sync service)
  static Future<void> updateReport(OfflineReport updatedReport) async {
    try {
      await _reportsBox.put(updatedReport.reportId, updatedReport);
      
      if (kDebugMode) {
        print('🔄 Updated report: ${updatedReport.title}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error updating report: $e');
      }
      rethrow;
    }
  }

  /// Save a report (alias for saveOfflineReport for compatibility)
  static Future<void> saveReport(OfflineReport report) async {
    await saveOfflineReport(report);
  }

  /// Get pending reports count
  static int getPendingReportsCount() {
    try {
      return _reportsBox.values
          .where((report) => 
              report.syncStatus == SyncStatus.pending || 
              report.syncStatus == SyncStatus.failed)
          .length;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getting pending reports count: $e');
      }
      return 0;
    }
  }

  /// Get synced reports count
  static int getSyncedReportsCount() {
    try {
      return _reportsBox.values
          .where((report) => report.syncStatus == SyncStatus.synced)
          .length;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getting synced reports count: $e');
      }
      return 0;
    }
  }

  /// Get failed reports count
  static int getFailedReportsCount() {
    try {
      return _reportsBox.values
          .where((report) => report.syncStatus == SyncStatus.failed)
          .length;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getting failed reports count: $e');
      }
      return 0;
    }
  }

  /// Get failed reports
  static List<OfflineReport> getFailedReports() {
    try {
      return _reportsBox.values
          .where((report) => report.syncStatus == SyncStatus.failed)
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getting failed reports: $e');
      }
      return [];
    }
  }

  /// Delete synced reports older than specified duration
  static Future<void> deleteSyncedReportsOlderThan(Duration duration) async {
    try {
      final cutoffDate = DateTime.now().subtract(duration);
      final reportsToDelete = <String>[];
      
      for (final report in _reportsBox.values) {
        if (report.syncStatus == SyncStatus.synced && 
            report.createdAt.isBefore(cutoffDate)) {
          reportsToDelete.add(report.reportId);
        }
      }
      
      for (final reportId in reportsToDelete) {
        await deleteReport(reportId);
      }
      
      if (kDebugMode) {
        print('🧹 Deleted ${reportsToDelete.length} old synced reports');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error deleting old synced reports: $e');
      }
      rethrow;
    }
  }

  /// Get report by ID
  static OfflineReport? getReport(String reportId) {
    try {
      return _reportsBox.get(reportId);
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getting report: $e');
      }
      return null;
    }
  }

  /// Delete a report
  static Future<void> deleteReport(String reportId) async {
    try {
      final report = _reportsBox.get(reportId);
      if (report != null) {
        // Delete associated image if exists
        if (report.imagePath != null) {
          await deleteOfflineImage(report.imagePath!);
        }
        
        await _reportsBox.delete(reportId);
        
        if (kDebugMode) {
          print('🗑️ Deleted offline report: ${report.title}');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error deleting report: $e');
      }
      rethrow;
    }
  }

  /// Save image locally for offline report
  static Future<String> saveOfflineImage(String sourcePath, String reportId) async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final offlineImagesDir = Directory('${appDir.path}/offline_images');
      
      if (!await offlineImagesDir.exists()) {
        await offlineImagesDir.create(recursive: true);
      }
      
      final fileName = '${reportId}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final targetPath = '${offlineImagesDir.path}/$fileName';
      
      // Copy image to offline storage
      final sourceFile = File(sourcePath);
      await sourceFile.copy(targetPath);
      
      // Store in images box
      await _imagesBox.put(reportId, targetPath);
      
      if (kDebugMode) {
        print('📸 Image saved offline: $targetPath');
      }
      
      return targetPath;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error saving offline image: $e');
      }
      rethrow;
    }
  }

  /// Delete offline image
  static Future<void> deleteOfflineImage(String imagePath) async {
    try {
      final imageFile = File(imagePath);
      if (await imageFile.exists()) {
        await imageFile.delete();
        
        if (kDebugMode) {
          print('🗑️ Deleted offline image: $imagePath');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error deleting offline image: $e');
      }
    }
  }

  /// Save user action for offline sync (like, comment, etc.)
  static Future<void> saveOfflineAction({
    required String actionType,
    required String targetId,
    required Map<String, dynamic> actionData,
  }) async {
    try {
      final actionId = 'action_${DateTime.now().millisecondsSinceEpoch}';
      final action = {
        'id': actionId,
        'type': actionType,
        'targetId': targetId,
        'data': actionData,
        'createdAt': DateTime.now().toIso8601String(),
        'syncStatus': 'pending',
      };
      
      await _actionsBox.put(actionId, action);
      
      if (kDebugMode) {
        print('💾 Action saved offline: $actionType for $targetId');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error saving offline action: $e');
      }
      rethrow;
    }
  }

  /// Get pending actions for sync
  static List<Map<String, dynamic>> getPendingActions() {
    try {
      return _actionsBox.values
          .where((action) => action['syncStatus'] == 'pending')
          .toList();
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getting pending actions: $e');
      }
      return [];
    }
  }

  /// Update action sync status
  static Future<void> updateActionSyncStatus(String actionId, String status) async {
    try {
      final action = _actionsBox.get(actionId);
      if (action != null) {
        action['syncStatus'] = status;
        await _actionsBox.put(actionId, action);
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error updating action sync status: $e');
      }
    }
  }

  /// Get storage statistics
  static Map<String, int> getStorageStats() {
    try {
      final totalReports = _reportsBox.length;
      final pendingReports = _reportsBox.values
          .where((r) => r.syncStatus == SyncStatus.pending)
          .length;
      final syncedReports = _reportsBox.values
          .where((r) => r.syncStatus == SyncStatus.synced)
          .length;
      final failedReports = _reportsBox.values
          .where((r) => r.syncStatus == SyncStatus.failed)
          .length;
      final emergencyReports = _reportsBox.values
          .where((r) => r.isEmergency && r.syncStatus != SyncStatus.synced)
          .length;
      
      return {
        'total': totalReports,
        'pending': pendingReports,
        'synced': syncedReports,
        'failed': failedReports,
        'emergency': emergencyReports,
        'actions': _actionsBox.length,
      };
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getting storage stats: $e');
      }
      return {};
    }
  }

  /// Clean up synced reports older than specified days
  static Future<void> cleanupOldSyncedReports({int olderThanDays = 7}) async {
    try {
      final cutoffDate = DateTime.now().subtract(Duration(days: olderThanDays));
      final reportsToDelete = <String>[];
      
      for (final report in _reportsBox.values) {
        if (report.syncStatus == SyncStatus.synced && 
            report.createdAt.isBefore(cutoffDate)) {
          reportsToDelete.add(report.reportId);
        }
      }
      
      for (final reportId in reportsToDelete) {
        await deleteReport(reportId);
      }
      
      if (kDebugMode) {
        print('🧹 Cleaned up ${reportsToDelete.length} old synced reports');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error during cleanup: $e');
      }
    }
  }

  /// Get total storage size (approximate)
  static Future<double> getStorageSizeInMB() async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final offlineImagesDir = Directory('${appDir.path}/offline_images');
      
      double totalSize = 0;
      
      // Calculate size of Hive boxes (approximate)
      totalSize += _reportsBox.length * 0.001; // ~1KB per report
      totalSize += _actionsBox.length * 0.0005; // ~0.5KB per action
      
      // Calculate images size
      if (await offlineImagesDir.exists()) {
        await for (final file in offlineImagesDir.list()) {
          if (file is File) {
            final stat = await file.stat();
            totalSize += stat.size / (1024 * 1024); // Convert to MB
          }
        }
      }
      
      return totalSize;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error calculating storage size: $e');
      }
      return 0;
    }
  }

  /// Close all boxes (call when app is closing)
  static Future<void> close() async {
    try {
      await _reportsBox.close();
      await _imagesBox.close();
      await _actionsBox.close();
      
      if (kDebugMode) {
        print('📦 Offline storage closed');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error closing offline storage: $e');
      }
    }
  }

  /// Clear all offline data (for debugging or reset)
  static Future<void> clearAllData() async {
    try {
      await _reportsBox.clear();
      await _imagesBox.clear();
      await _actionsBox.clear();
      
      // Delete offline images directory
      final appDir = await getApplicationDocumentsDirectory();
      final offlineImagesDir = Directory('${appDir.path}/offline_images');
      if (await offlineImagesDir.exists()) {
        await offlineImagesDir.delete(recursive: true);
      }
      
      if (kDebugMode) {
        print('🗑️ All offline data cleared');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error clearing offline data: $e');
      }
      rethrow;
    }
  }
}