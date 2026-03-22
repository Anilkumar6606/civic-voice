import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

class NotificationService {
  // Static list to store notifications (in real app this would be from database)
  static final List<Map<String, dynamic>> _notifications = [];
  
  // ValueNotifier to notify UI of changes
  static final ValueNotifier<List<Map<String, dynamic>>> notificationsNotifier = 
      ValueNotifier<List<Map<String, dynamic>>>([]);

  static Future<void> initialize() async {
    if (kDebugMode) {
      print('NotificationService initialized');
    }
    // Initialize with empty list
    notificationsNotifier.value = List.from(_notifications);
  }

  // Show local notification (simplified implementation for web/basic platforms)
  static Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    try {
      // Add to internal notification list for UI display
      final notification = {
        'id': 'notif_$id',
        'title': title,
        'message': body,
        'timestamp': DateTime.now(),
        'type': 'geo_fence_alert',
        'isRead': false,
        'icon': Icons.location_on,
        'color': Colors.orange,
        'payload': payload,
      };
      
      _notifications.insert(0, notification); // Add to top
      notificationsNotifier.value = List.from(_notifications);
      
      if (kDebugMode) {
        print('📱 Notification shown: $title - $body');
      }
      
      // In a real implementation, you would use flutter_local_notifications here
      // For now, we'll just add to the UI notification list
    } catch (e) {
      if (kDebugMode) {
        print('❌ Failed to show notification: $e');
      }
    }
  }

  // Get all notifications
  static List<Map<String, dynamic>> getAllNotifications() {
    return List.from(_notifications);
  }

  // Create demo notifications for testing
  static void createDemoNotifications() {
    if (_notifications.isEmpty) {
      _notifications.addAll([
        {
          'id': 'notif_001',
          'title': 'Report Update',
          'message': 'Your pothole report has been assigned to the Public Works department.',
          'timestamp': DateTime.now().subtract(const Duration(hours: 2)),
          'type': 'report_update',
          'isRead': false,
          'icon': Icons.assignment,
          'color': Colors.blue,
        },
        {
          'id': 'notif_002',
          'title': 'New Comment',
          'message': 'Someone commented on your street light repair report.',
          'timestamp': DateTime.now().subtract(const Duration(hours: 5)),
          'type': 'comment',
          'isRead': false,
          'icon': Icons.comment,
          'color': Colors.green,
        },
        {
          'id': 'notif_003',
          'title': 'System Update',
          'message': 'Welcome to Civic Voice! Start reporting issues in your community.',
          'timestamp': DateTime.now().subtract(const Duration(days: 1)),
          'type': 'system',
          'isRead': true,
          'icon': Icons.info,
          'color': Colors.orange,
        },
        {
          'id': 'notif_004',
          'title': 'Report Resolved',
          'message': 'Your water leak report has been marked as resolved.',
          'timestamp': DateTime.now().subtract(const Duration(days: 2)),
          'type': 'report_update',
          'isRead': true,
          'icon': Icons.check_circle,
          'color': Colors.green,
        },
      ]);
      
      // Update the notifier
      notificationsNotifier.value = List.from(_notifications);
    }
  }

  // Mark a notification as read
  static void markAsRead(String notificationId) {
    final index = _notifications.indexWhere((n) => n['id'] == notificationId);
    if (index != -1) {
      _notifications[index]['isRead'] = true;
      notificationsNotifier.value = List.from(_notifications);
    }
  }

  // Mark all notifications as read
  static void markAllAsRead() {
    for (var notification in _notifications) {
      notification['isRead'] = true;
    }
    notificationsNotifier.value = List.from(_notifications);
  }

  // Add a new notification
  static void addNotification(Map<String, dynamic> notification) {
    _notifications.insert(0, notification); // Add to beginning
    notificationsNotifier.value = List.from(_notifications);
  }

  // Get unread notification count
  static int getUnreadCount() {
    return _notifications.where((n) => !(n['isRead'] as bool)).length;
  }

  // Clear all notifications
  static void clearAll() {
    _notifications.clear();
    notificationsNotifier.value = [];
  }

  // Remove a specific notification
  static void removeNotification(String notificationId) {
    _notifications.removeWhere((n) => n['id'] == notificationId);
    notificationsNotifier.value = List.from(_notifications);
  }

  // Create a notification for report updates
  static void createReportNotification({
    required String reportTitle,
    required String status,
    required String department,
  }) {
    final notification = {
      'id': 'notif_${DateTime.now().millisecondsSinceEpoch}',
      'title': 'Report Update',
      'message': 'Your report "$reportTitle" has been $status by $department department.',
      'timestamp': DateTime.now(),
      'type': 'report_update',
      'isRead': false,
      'icon': Icons.assignment,
      'color': Colors.blue,
    };
    addNotification(notification);
  }

  // Create a notification for new comments
  static void createCommentNotification({
    required String reportTitle,
    required String commenterName,
  }) {
    final notification = {
      'id': 'notif_${DateTime.now().millisecondsSinceEpoch}',
      'title': 'New Comment',
      'message': '$commenterName commented on your report "$reportTitle".',
      'timestamp': DateTime.now(),
      'type': 'comment',
      'isRead': false,
      'icon': Icons.comment,
      'color': Colors.green,
    };
    addNotification(notification);
  }
}