import 'package:hive/hive.dart';
import '../models/report.dart';
import '../utils/constants.dart';
import 'hive_adapters.dart';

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
  SyncStatus syncStatus; // pending, syncing, synced, failed

  @HiveField(8)
  int retryCount;

  @HiveField(9)
  String category;

  @HiveField(10)
  String userId;

  @HiveField(11)
  String userName;

  @HiveField(12)
  String? userEmail;

  @HiveField(13)
  String? address;

  @HiveField(14)
  List<String> imageUrls;

  OfflineReport({
    required this.reportId,
    required this.title,
    required this.description,
    required this.location,
    this.imagePath,
    required this.priority,
    required this.createdAt,
    this.syncStatus = SyncStatus.pending,
    this.retryCount = 0,
    required this.category,
    required this.userId,
    required this.userName,
    this.userEmail,
    this.address,
    this.imageUrls = const [],
  });

  // Getter for id (for compatibility)
  String get id => reportId;

  // Getter for latitude
  double get latitude => location['lat'] ?? 0.0;

  // Getter for longitude  
  double get longitude => location['lng'] ?? 0.0;

  // Setter for serverId (for sync operations)
  String? _serverId;
  String? get serverId => _serverId;
  set serverId(String? value) => _serverId = value;

  // Convert to Report model for Supabase
  Report toReport() {
    return Report(
      id: reportId,
      title: title,
      description: description,
      category: _stringToCategory(category),
      priority: _stringToPriority(priority),
      status: ReportStatus.submitted,
      userId: userId,
      userName: userName,
      userEmail: userEmail ?? '',
      location: location.isNotEmpty 
          ? Location(location['lat']!, location['lng']!)
          : null,
      address: address ?? '',
      imageUrls: imageUrls,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
      votes: 0,
      viewCount: 0,
      comments: [],
    );
  }

  // Create from Report model
  factory OfflineReport.fromReport(Report report, {String? localImagePath}) {
    return OfflineReport(
      reportId: report.id,
      title: report.title,
      description: report.description,
      location: {
        'lat': report.location?.latitude ?? 0.0,
        'lng': report.location?.longitude ?? 0.0,
      },
      imagePath: localImagePath,
      priority: report.priority.toString().split('.').last,
      createdAt: report.createdAt,
      category: report.category.toString().split('.').last,
      userId: report.userId,
      userName: report.userName,
      userEmail: report.userEmail,
      address: report.address,
      imageUrls: report.imageUrls,
    );
  }

  // Helper methods for enum conversion
  ReportCategory _stringToCategory(String categoryString) {
    try {
      return ReportCategory.values.firstWhere(
        (e) => e.toString().split('.').last == categoryString,
        orElse: () => ReportCategory.other,
      );
    } catch (e) {
      return ReportCategory.other;
    }
  }

  Priority _stringToPriority(String priorityString) {
    try {
      return Priority.values.firstWhere(
        (e) => e.toString().split('.').last == priorityString,
        orElse: () => Priority.medium,
      );
    } catch (e) {
      return Priority.medium;
    }
  }

  // Get priority weight for sorting (emergency first)
  int get priorityWeight {
    switch (priority.toLowerCase()) {
      case 'emergency':
        return 0;
      case 'high':
        return 1;
      case 'medium':
        return 2;
      case 'low':
        return 3;
      default:
        return 4;
    }
  }

  // Check if this is an emergency report
  bool get isEmergency => priority.toLowerCase() == 'emergency';

  // Get display status with emoji
  String get statusDisplay {
    return syncStatus.display;
  }

  // Get priority display with emoji
  String get priorityDisplay {
    switch (priority.toLowerCase()) {
      case 'emergency':
        return '🚨 Emergency';
      case 'high':
        return '🔴 High';
      case 'medium':
        return '🟡 Medium';
      case 'low':
        return '🟢 Low';
      default:
        return '⚪ Unknown';
    }
  }

  // Check if report needs retry
  bool get needsRetry => syncStatus == SyncStatus.failed && retryCount < 3;

  // Check if report should be given up on
  bool get shouldGiveUp => syncStatus == SyncStatus.failed && retryCount >= 3;

  @override
  String toString() {
    return 'OfflineReport{id: $reportId, title: $title, status: $syncStatus, priority: $priority}';
  }
}