import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/report.dart';
import '../models/comment.dart';
import '../utils/constants.dart';

class RealtimeService {
  static SupabaseClient get supabase {
    try {
      return Supabase.instance.client;
    } catch (e) {
      throw Exception('Supabase not initialized. Error: $e');
    }
  }

  static SupabaseClient get _supabase =>
      supabase; // Alias for backwards compatibility

  // Stream controllers for different real-time events
  static final StreamController<Report> _newReportController =
      StreamController<Report>.broadcast();
  static final StreamController<Report> _reportUpdateController =
      StreamController<Report>.broadcast();
  static final StreamController<Comment> _newCommentController =
      StreamController<Comment>.broadcast();
  static final StreamController<Map<String, dynamic>> _notificationController =
      StreamController<Map<String, dynamic>>.broadcast();
  static final StreamController<Map<String, dynamic>>
  _dashboardStatsController =
      StreamController<Map<String, dynamic>>.broadcast();

  // Subscription references for cleanup
  static RealtimeChannel? _reportsChannel;
  static RealtimeChannel? _commentsChannel;
  static RealtimeChannel? _notificationsChannel;

  // Stream getters
  static Stream<Report> get newReportStream => _newReportController.stream;
  static Stream<Report> get reportUpdateStream =>
      _reportUpdateController.stream;
  static Stream<Comment> get newCommentStream => _newCommentController.stream;
  static Stream<Map<String, dynamic>> get notificationStream =>
      _notificationController.stream;
  static Stream<Map<String, dynamic>> get dashboardStatsStream =>
      _dashboardStatsController.stream;

  // Initialize real-time subscriptions
  static Future<void> initialize() async {
    try {
      await _setupReportsSubscription();
      await _setupCommentsSubscription();
      await _setupNotificationsSubscription();

      if (kDebugMode) {
        print('✅ Real-time service initialized successfully');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Real-time service initialization failed: $e');
      }
      rethrow;
    }
  }

  // Setup reports real-time subscription
  static Future<void> _setupReportsSubscription() async {
    _reportsChannel = supabase
        .channel('reports_channel')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'reports',
          callback: (payload) {
            _handleNewReport(payload.newRecord);
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'reports',
          callback: (payload) {
            _handleReportUpdate(payload.newRecord);
          },
        )
        .subscribe();

    if (kDebugMode) {
      print('📡 Reports real-time subscription established');
    }
  }

  // Setup comments real-time subscription
  static Future<void> _setupCommentsSubscription() async {
    _commentsChannel = supabase
        .channel('comments_channel')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'comments',
          callback: (payload) {
            _handleNewComment(payload.newRecord);
          },
        )
        .subscribe();

    if (kDebugMode) {
      print('💬 Comments real-time subscription established');
    }
  }

  // Setup notifications real-time subscription
  static Future<void> _setupNotificationsSubscription() async {
    _notificationsChannel = supabase
        .channel('notifications_channel')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'notifications',
          callback: (payload) {
            _handleNewNotification(payload.newRecord);
          },
        )
        .subscribe();

    if (kDebugMode) {
      print('🔔 Notifications real-time subscription established');
    }
  }

  // Handle new report creation
  static void _handleNewReport(Map<String, dynamic> data) {
    try {
      final report = Report.fromMap(data);
      _newReportController.add(report);

      // Broadcast to dashboard stats
      _updateDashboardStats();

      // Create notification for departments
      _createDepartmentNotification(report);

      if (kDebugMode) {
        print('📊 New report broadcasted: ${report.id}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error handling new report: $e');
      }
    }
  }

  // Handle report status updates
  static void _handleReportUpdate(Map<String, dynamic> data) {
    try {
      final report = Report.fromMap(data);
      _reportUpdateController.add(report);

      // Update dashboard stats
      _updateDashboardStats();

      // Create notification for report owner
      _createUserNotification(report);

      if (kDebugMode) {
        print('🔄 Report update broadcasted: ${report.id}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error handling report update: $e');
      }
    }
  }

  // Handle new comments
  static void _handleNewComment(Map<String, dynamic> data) {
    try {
      final comment = Comment.fromMap(data);
      _newCommentController.add(comment);

      if (kDebugMode) {
        print('💬 New comment broadcasted: ${comment.id}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error handling new comment: $e');
      }
    }
  }

  // Handle new notifications
  static void _handleNewNotification(Map<String, dynamic> data) {
    try {
      _notificationController.add(data);

      if (kDebugMode) {
        print('🔔 New notification broadcasted: ${data['id']}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error handling new notification: $e');
      }
    }
  }

  // Create notification for departments when new report is submitted
  static Future<void> _createDepartmentNotification(Report report) async {
    try {
      final notification = {
        'id': 'dept_${DateTime.now().millisecondsSinceEpoch}',
        'type': 'new_report',
        'title': 'New Report Submitted',
        'message':
            'A new ${_getCategoryName(report.category)} report has been submitted in your area.',
        'report_id': report.id,
        'priority': report.priority.toString(),
        'category': report.category.toString(),
        'location': report.address,
        'created_at': DateTime.now().toIso8601String(),
        'target_type': 'department',
        'is_read': false,
      };

      // In a real implementation, this would insert into Supabase notifications table
      _notificationController.add(notification);

      if (kDebugMode) {
        print('🏢 Department notification created for report: ${report.id}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error creating department notification: $e');
      }
    }
  }

  // Create notification for user when their report is updated
  static Future<void> _createUserNotification(Report report) async {
    try {
      final notification = {
        'id': 'user_${DateTime.now().millisecondsSinceEpoch}',
        'type': 'report_update',
        'title': 'Report Status Updated',
        'message':
            'Your report "${report.title}" has been updated to: ${_getStatusName(report.status)}',
        'report_id': report.id,
        'user_id': report.userId,
        'status': report.status.toString(),
        'created_at': DateTime.now().toIso8601String(),
        'target_type': 'user',
        'is_read': false,
      };

      // In a real implementation, this would insert into Supabase notifications table
      _notificationController.add(notification);

      if (kDebugMode) {
        print('👤 User notification created for report: ${report.id}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error creating user notification: $e');
      }
    }
  }

  // Update dashboard statistics in real-time
  static void _updateDashboardStats() {
    try {
      // Mock dashboard stats - in real implementation, this would query Supabase
      final stats = {
        'total_reports': 0, // Would be calculated from database
        'pending_reports': 0,
        'in_progress_reports': 0,
        'resolved_reports': 0,
        'rejected_reports': 0,
        'high_priority_reports': 0,
        'timestamp': DateTime.now().toIso8601String(),
      };

      _dashboardStatsController.add(stats);

      if (kDebugMode) {
        print('📈 Dashboard stats updated');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error updating dashboard stats: $e');
      }
    }
  }

  // Broadcast report to all connected users
  static Future<void> broadcastNewReport(Report report) async {
    try {
      // Emit through the new report stream
      _newReportController.add(report);

      // Create notifications for departments
      await _createDepartmentNotification(report);

      // Update dashboard stats
      _updateDashboardStats();

      if (kDebugMode) {
        print('📡 Report broadcasted to all users: ${report.id}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error broadcasting new report: $e');
      }
      rethrow;
    }
  }

  // Broadcast report update to all connected users
  static Future<void> broadcastReportUpdate(Report report) async {
    try {
      // Emit through the update stream
      _reportUpdateController.add(report);

      // Create notification for report owner
      await _createUserNotification(report);

      // Update dashboard stats
      _updateDashboardStats();

      if (kDebugMode) {
        print('🔄 Report update broadcasted: ${report.id}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error broadcasting report update: $e');
      }
      rethrow;
    }
  }

  // Broadcast new comment to all connected users
  static Future<void> broadcastNewComment(Comment comment) async {
    try {
      _newCommentController.add(comment);

      if (kDebugMode) {
        print('💬 Comment broadcasted: ${comment.id}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error broadcasting new comment: $e');
      }
      rethrow;
    }
  }

  // Get all active users count (mock implementation)
  static Future<int> getActiveUsersCount() async {
    // In real implementation, this would query Supabase for active connections
    return 42; // Mock number
  }

  // Get department-specific report count
  static Future<Map<String, int>> getDepartmentReportCounts() async {
    // In real implementation, this would query Supabase
    return {
      'infrastructure': 15,
      'utilities': 8,
      'environment': 12,
      'transport': 6,
      'security': 3,
    };
  }

  // Helper methods
  static String _getCategoryName(ReportCategory category) {
    switch (category) {
      case ReportCategory.infrastructure:
        return 'Infrastructure';
      case ReportCategory.utilities:
        return 'Utilities';
      case ReportCategory.environment:
        return 'Environment';
      case ReportCategory.transport:
        return 'Transport';
      case ReportCategory.security:
        return 'Security';
      case ReportCategory.water:
        return 'Water';
      case ReportCategory.sanitation:
        return 'Sanitation';
      case ReportCategory.traffic:
        return 'Traffic';
      case ReportCategory.publicSpaces:
        return 'Public Spaces';
      case ReportCategory.roadProblems:
        return 'Road Problems';
      case ReportCategory.other:
        return 'Other';
    }
  }

  static String _getStatusName(ReportStatus status) {
    switch (status) {
      case ReportStatus.submitted:
        return 'Submitted';
      case ReportStatus.underReview:
        return 'Under Review';
      case ReportStatus.inProgress:
        return 'Work Started';
      case ReportStatus.resolved:
        return 'Resolved';
      case ReportStatus.rejected:
        return 'Rejected';
    }
  }

  // Cleanup subscriptions
  static Future<void> dispose() async {
    try {
      await _reportsChannel?.unsubscribe();
      await _commentsChannel?.unsubscribe();
      await _notificationsChannel?.unsubscribe();

      await _newReportController.close();
      await _reportUpdateController.close();
      await _newCommentController.close();
      await _notificationController.close();
      await _dashboardStatsController.close();

      if (kDebugMode) {
        print('🧹 Real-time service disposed');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error disposing real-time service: $e');
      }
    }
  }

  // Get connection status
  static bool get isConnected {
    try {
      return supabase.realtime.channels.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  // Force reconnection
  static Future<void> reconnect() async {
    try {
      await dispose();
      await initialize();

      if (kDebugMode) {
        print('🔄 Real-time service reconnected');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error reconnecting real-time service: $e');
      }
      rethrow;
    }
  }
}
