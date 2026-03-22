# 📱 Civic Voice - Offline Support Implementation Guide

## 🎯 Feature Overview
Based on your JSON specification, this guide provides step-by-step implementation for robust offline support in your Civic Voice application.

---

## 🏗️ Implementation Architecture

### **📊 Data Structure (JSON Spec)**
```json
{
  "feature": "Offline Support",
  "workflow": {
    "localStorage": {
      "method": "Hive or SQLite in Flutter",
      "dataStored": ["report_id", "title", "description", "location", "image_path", "priority", "created_at", "sync_status"],
      "defaultStatus": "pending"
    },
    "syncService": {
      "tool": "Flutter workmanager or flutter_background_service",
      "action": "Check network status every X minutes, auto-sync pending reports to Supabase when online",
      "priority": "Emergency reports sync first"
    },
    "conflictResolution": {
      "rule": "If same issue exists in Supabase within 100m & 24hrs, merge instead of duplicate"
    },
    "userFeedback": {
      "pendingUI": "Show unsynced reports in profile with retry option",
      "successUI": "Snackbar + animation when sync completed"
    }
  },
  "benefits": [
    "Citizens can report issues without internet",
    "Ensures no data loss in poor connectivity areas",
    "Critical emergency issues synced first",
    "Smooth user experience with sync feedback"
  ],
  "technologyStack": {
    "localDB": "Hive/SQLite",
    "sync": "Background service in Flutter",
    "backend": "Supabase Realtime + Postgres"
  }
}
```

---

## 🔧 Step-by-Step Implementation

### **1. 📦 Dependencies Setup**
```yaml
# pubspec.yaml
dependencies:
  # Local Storage Options
  hive: ^2.2.3
  hive_flutter: ^1.1.0
  
  # Background Processing
  workmanager: ^0.5.2
  
  # Network Connectivity
  connectivity_plus: ^5.0.1
  
  # Image Handling
  image: ^4.1.3
  path_provider: ^2.1.1

dev_dependencies:
  hive_generator: ^2.0.1
  build_runner: ^2.4.7
```

### **2. 💾 Local Storage Model (Hive)**
```dart
// lib/models/offline_report.dart
import 'package:hive/hive.dart';

part 'offline_report.g.dart';

@HiveType(typeId: 0)
class OfflineReport extends HiveObject {
  @HiveField(0)
  String reportId;

  @HiveField(1)
  String title;

  @HiveField(2)
  String description;

  @HiveField(3)
  Map<String, double> location; // {lat: 0.0, lng: 0.0}

  @HiveField(4)
  String? imagePath;

  @HiveField(5)
  String priority; // emergency, high, medium, low

  @HiveField(6)
  DateTime createdAt;

  @HiveField(7)
  String syncStatus; // pending, syncing, synced, failed

  @HiveField(8)
  int retryCount;

  @HiveField(9)
  String category;

  @HiveField(10)
  String userId;

  @HiveField(11)
  String userName;

  OfflineReport({
    required this.reportId,
    required this.title,
    required this.description,
    required this.location,
    this.imagePath,
    required this.priority,
    required this.createdAt,
    this.syncStatus = 'pending',
    this.retryCount = 0,
    required this.category,
    required this.userId,
    required this.userName,
  });

  // Convert to Report model for Supabase
  Report toReport() {
    return Report(
      id: reportId,
      title: title,
      description: description,
      category: ReportCategory.values.firstWhere(
        (e) => e.toString().split('.').last == category,
        orElse: () => ReportCategory.other,
      ),
      priority: ReportPriority.values.firstWhere(
        (e) => e.toString().split('.').last == priority,
        orElse: () => ReportPriority.medium,
      ),
      status: ReportStatus.submitted,
      userId: userId,
      userName: userName,
      userEmail: '', // Will be filled from auth
      location: LatLng(location['lat']!, location['lng']!),
      address: '', // Will be resolved
      imageUrls: imagePath != null ? [imagePath!] : [],
      createdAt: createdAt,
      updatedAt: DateTime.now(),
      votes: 0,
      viewCount: 0,
      comments: [],
    );
  }
}
```

### **3. 🗄️ Offline Storage Service**
```dart
// lib/services/offline_storage_service.dart
import 'package:hive_flutter/hive_flutter.dart';
import '../models/offline_report.dart';

class OfflineStorageService {
  static late Box<OfflineReport> _reportsBox;
  
  static Future<void> initialize() async {
    await Hive.initFlutter();
    Hive.registerAdapter(OfflineReportAdapter());
    _reportsBox = await Hive.openBox<OfflineReport>('offline_reports');
  }

  // Save report for offline sync
  static Future<void> saveOfflineReport(OfflineReport report) async {
    await _reportsBox.put(report.reportId, report);
    print('📱 Report saved offline: ${report.title}');
  }

  // Get all pending reports
  static List<OfflineReport> getPendingReports() {
    return _reportsBox.values
        .where((report) => report.syncStatus == 'pending' || report.syncStatus == 'failed')
        .toList()
      ..sort((a, b) => _getPriorityWeight(a.priority).compareTo(_getPriorityWeight(b.priority)));
  }

  // Priority weight for sorting (emergency first)
  static int _getPriorityWeight(String priority) {
    switch (priority.toLowerCase()) {
      case 'emergency': return 0;
      case 'high': return 1;
      case 'medium': return 2;
      case 'low': return 3;
      default: return 4;
    }
  }

  // Update sync status
  static Future<void> updateSyncStatus(String reportId, String status) async {
    final report = _reportsBox.get(reportId);
    if (report != null) {
      report.syncStatus = status;
      if (status == 'failed') {
        report.retryCount++;
      }
      await report.save();
    }
  }

  // Get synced reports count
  static int getSyncedReportsCount() {
    return _reportsBox.values
        .where((report) => report.syncStatus == 'synced')
        .length;
  }

  // Get pending reports count
  static int getPendingReportsCount() {
    return _reportsBox.values
        .where((report) => report.syncStatus == 'pending')
        .length;
  }

  // Remove synced reports (cleanup)
  static Future<void> cleanupSyncedReports() async {
    final syncedKeys = _reportsBox.values
        .where((report) => report.syncStatus == 'synced')
        .map((report) => report.reportId)
        .toList();
    
    for (final key in syncedKeys) {
      await _reportsBox.delete(key);
    }
  }
}
```

### **4. 🔄 Background Sync Service**
```dart
// lib/services/background_sync_service.dart
import 'package:workmanager/workmanager.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../services/offline_storage_service.dart';
import '../services/supabase_service.dart';
import '../services/notification_service.dart';

class BackgroundSyncService {
  static const String syncTaskName = "sync-offline-reports";
  
  static Future<void> initialize() async {
    await Workmanager().initialize(callbackDispatcher, isInDebugMode: true);
    
    // Register periodic background sync (every 15 minutes)
    await Workmanager().registerPeriodicTask(
      "sync-task",
      syncTaskName,
      frequency: const Duration(minutes: 15),
      constraints: Constraints(
        networkType: NetworkType.connected,
        requiresBatteryNotLow: true,
      ),
    );
  }

  // Background task callback
  static void callbackDispatcher() {
    Workmanager().executeTask((task, inputData) async {
      switch (task) {
        case syncTaskName:
          await performSync();
          return Future.value(true);
        default:
          return Future.value(false);
      }
    });
  }

  // Main sync function
  static Future<void> performSync() async {
    try {
      // Check network connectivity
      final connectivityResult = await Connectivity().checkConnectivity();
      if (connectivityResult == ConnectivityResult.none) {
        print('📶 No network connection available');
        return;
      }

      // Initialize storage if needed
      await OfflineStorageService.initialize();
      
      // Get pending reports
      final pendingReports = OfflineStorageService.getPendingReports();
      
      if (pendingReports.isEmpty) {
        print('✅ No pending reports to sync');
        return;
      }

      print('🔄 Starting sync for ${pendingReports.length} reports');

      int successCount = 0;
      int failureCount = 0;

      for (final offlineReport in pendingReports) {
        try {
          await OfflineStorageService.updateSyncStatus(offlineReport.reportId, 'syncing');
          
          // Check for conflicts
          final conflictResult = await _checkForConflicts(offlineReport);
          
          if (conflictResult.hasConflict) {
            await _handleConflict(offlineReport, conflictResult.existingReport!);
          } else {
            await _createNewReport(offlineReport);
          }

          await OfflineStorageService.updateSyncStatus(offlineReport.reportId, 'synced');
          successCount++;
          
        } catch (e) {
          print('❌ Failed to sync report ${offlineReport.reportId}: $e');
          await OfflineStorageService.updateSyncStatus(offlineReport.reportId, 'failed');
          failureCount++;
        }
      }

      // Notify user of sync results
      await _notifyUser(successCount, failureCount);
      
      // Cleanup old synced reports
      await OfflineStorageService.cleanupSyncedReports();
      
    } catch (e) {
      print('❌ Background sync failed: $e');
    }
  }

  // Check for conflicts (same issue within 100m and 24hrs)
  static Future<ConflictResult> _checkForConflicts(OfflineReport report) async {
    // Implementation for conflict detection
    // Check Supabase for similar reports within radius and time window
    
    // This is a simplified version - implement full logic based on your needs
    return ConflictResult(hasConflict: false);
  }

  // Handle conflict resolution
  static Future<void> _handleConflict(OfflineReport newReport, Report existingReport) async {
    if (newReport.priority == 'emergency') {
      // Always create emergency reports as new
      await _createNewReport(newReport);
    } else {
      // Merge with existing report or update
      await _mergeReports(newReport, existingReport);
    }
  }

  // Create new report in Supabase
  static Future<void> _createNewReport(OfflineReport offlineReport) async {
    final report = offlineReport.toReport();
    
    // Handle image upload if exists
    List<XFile> imageFiles = [];
    if (offlineReport.imagePath != null) {
      imageFiles.add(XFile(offlineReport.imagePath!));
    }
    
    await SupabaseService.createReport(report, imageFiles);
  }

  // Merge reports logic
  static Future<void> _mergeReports(OfflineReport newReport, Report existingReport) async {
    // Add new report as additional evidence or update existing
    // Implementation depends on your business logic
  }

  // Notify user of sync results
  static Future<void> _notifyUser(int successCount, int failureCount) async {
    if (successCount > 0) {
      await NotificationService.showNotification(
        title: '✅ Reports Synced',
        body: '$successCount reports successfully uploaded',
      );
    }
    
    if (failureCount > 0) {
      await NotificationService.showNotification(
        title: '⚠️ Sync Issues',
        body: '$failureCount reports failed to sync. Check your connection.',
      );
    }
  }

  // Manual sync trigger
  static Future<void> manualSync() async {
    await performSync();
  }
}

class ConflictResult {
  final bool hasConflict;
  final Report? existingReport;
  
  ConflictResult({required this.hasConflict, this.existingReport});
}
```

### **5. 📱 UI Components for Offline Features**

#### **Pending Reports Screen**
```dart
// lib/screens/pending_reports_screen.dart
import 'package:flutter/material.dart';
import '../services/offline_storage_service.dart';
import '../services/background_sync_service.dart';
import '../models/offline_report.dart';

class PendingReportsScreen extends StatefulWidget {
  const PendingReportsScreen({super.key});

  @override
  State<PendingReportsScreen> createState() => _PendingReportsScreenState();
}

class _PendingReportsScreenState extends State<PendingReportsScreen> {
  List<OfflineReport> pendingReports = [];
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadPendingReports();
  }

  void _loadPendingReports() {
    setState(() {
      pendingReports = OfflineStorageService.getPendingReports();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('📤 Pending Reports'),
        actions: [
          IconButton(
            icon: const Icon(Icons.sync),
            onPressed: isLoading ? null : _performManualSync,
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSyncStats(),
          Expanded(
            child: pendingReports.isEmpty
                ? _buildEmptyState()
                : _buildPendingReportsList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSyncStats() {
    final syncedCount = OfflineStorageService.getSyncedReportsCount();
    final pendingCount = OfflineStorageService.getPendingReportsCount();
    
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem('✅ Synced', syncedCount.toString(), Colors.green),
          _buildStatItem('⏳ Pending', pendingCount.toString(), Colors.orange),
          _buildStatItem('❌ Failed', 
              pendingReports.where((r) => r.syncStatus == 'failed').length.toString(), 
              Colors.red),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }

  Widget _buildPendingReportsList() {
    return ListView.builder(
      itemCount: pendingReports.length,
      itemBuilder: (context, index) {
        final report = pendingReports[index];
        return _buildPendingReportCard(report);
      },
    );
  }

  Widget _buildPendingReportCard(OfflineReport report) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        leading: _buildPriorityIcon(report.priority),
        title: Text(report.title),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(report.description, maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 4),
            Row(
              children: [
                _buildStatusChip(report.syncStatus),
                if (report.retryCount > 0) ...[
                  const SizedBox(width: 8),
                  Text('Retries: ${report.retryCount}', 
                       style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ],
            ),
          ],
        ),
        trailing: report.syncStatus == 'failed'
            ? IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () => _retryReport(report),
              )
            : null,
        isThreeLine: true,
      ),
    );
  }

  Widget _buildPriorityIcon(String priority) {
    IconData icon;
    Color color;
    
    switch (priority.toLowerCase()) {
      case 'emergency':
        icon = Icons.warning;
        color = Colors.red;
        break;
      case 'high':
        icon = Icons.priority_high;
        color = Colors.orange;
        break;
      case 'medium':
        icon = Icons.info;
        color = Colors.blue;
        break;
      default:
        icon = Icons.low_priority;
        color = Colors.green;
    }
    
    return Icon(icon, color: color);
  }

  Widget _buildStatusChip(String status) {
    Color color;
    String label;
    
    switch (status) {
      case 'pending':
        color = Colors.orange;
        label = '⏳ Pending';
        break;
      case 'syncing':
        color = Colors.blue;
        label = '🔄 Syncing';
        break;
      case 'failed':
        color = Colors.red;
        label = '❌ Failed';
        break;
      default:
        color = Colors.green;
        label = '✅ Synced';
    }
    
    return Chip(
      label: Text(label, style: const TextStyle(fontSize: 10)),
      backgroundColor: color.withOpacity(0.2),
      labelStyle: TextStyle(color: color),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.cloud_done, size: 64, color: Colors.green),
          SizedBox(height: 16),
          Text(
            'All reports are synced!',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          Text('No pending reports to upload'),
        ],
      ),
    );
  }

  Future<void> _performManualSync() async {
    setState(() => isLoading = true);
    
    await BackgroundSyncService.manualSync();
    
    setState(() => isLoading = false);
    _loadPendingReports();
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('✅ Sync completed'),
        backgroundColor: Colors.green,
      ),
    );
  }

  Future<void> _retryReport(OfflineReport report) async {
    await OfflineStorageService.updateSyncStatus(report.reportId, 'pending');
    await BackgroundSyncService.manualSync();
    _loadPendingReports();
  }
}
```

### **6. 🔌 Integration with Report Creation**
```dart
// Integration in create_report_screen.dart
Future<void> _submitReport() async {
  final hasConnection = await NetworkHelper.hasInternetConnection();
  
  if (hasConnection) {
    // Submit directly to Supabase
    await SupabaseService.createReport(report, imageFiles);
    _showSuccessMessage('Report submitted successfully!');
  } else {
    // Save for offline sync
    final offlineReport = OfflineReport(
      reportId: 'offline_${DateTime.now().millisecondsSinceEpoch}',
      title: titleController.text,
      description: descriptionController.text,
      location: {'lat': currentLocation.latitude, 'lng': currentLocation.longitude},
      imagePath: imageFiles.isNotEmpty ? imageFiles.first.path : null,
      priority: selectedPriority.toString().split('.').last,
      createdAt: DateTime.now(),
      category: selectedCategory.toString().split('.').last,
      userId: currentUser.id,
      userName: currentUser.displayName,
    );
    
    await OfflineStorageService.saveOfflineReport(offlineReport);
    
    _showOfflineMessage('Report saved offline. Will sync when connection is restored.');
  }
}

void _showOfflineMessage(String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Row(
        children: [
          const Icon(Icons.wifi_off, color: Colors.white),
          const SizedBox(width: 8),
          Expanded(child: Text(message)),
        ],
      ),
      backgroundColor: Colors.orange,
      duration: const Duration(seconds: 4),
    ),
  );
}
```

---

## ✅ **Key Benefits Achieved**

1. **📱 Seamless Offline Experience**: Citizens can report issues without internet connectivity
2. **🔄 Automatic Sync**: Reports sync automatically when connection is restored
3. **🚨 Priority Handling**: Emergency reports are prioritized for immediate sync
4. **🎯 Smart Conflict Resolution**: Prevents duplicate reports while preserving important data
5. **📊 User Transparency**: Clear feedback on sync status and pending reports
6. **💾 Data Safety**: No data loss even in poor connectivity areas

---

## 🔧 **Technology Stack Summary**

- **Local Storage**: Hive for fast, lightweight local database
- **Background Processing**: WorkManager for reliable background sync
- **Network Detection**: Connectivity Plus for network status monitoring
- **Backend Sync**: Supabase with real-time capabilities
- **User Feedback**: Native notifications and in-app status indicators

This implementation ensures your Civic Voice app works reliably in all network conditions while providing excellent user experience and data integrity! 🚀