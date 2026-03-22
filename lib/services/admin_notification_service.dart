// ✅ Supabase-based Admin Notification Service (disabled Firebase)
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';

enum NotificationType {
  adminRequest('admin_request'),
  adminApproval('admin_approval'),
  adminRejection('admin_rejection'),
  reportAssignment('report_assignment'),
  reportUpdate('report_update'),
  systemAnnouncement('system_announcement'),
  departmentUpdate('department_update');

  const NotificationType(this.value);
  final String value;
}

class NotificationData {
  final String id;
  final String userId;
  final String title;
  final String message;
  final NotificationType type;
  final bool isRead;
  final DateTime createdAt;
  final DateTime? readAt;
  final Map<String, dynamic>? metadata;

  NotificationData({
    required this.id,
    required this.userId,
    required this.title,
    required this.message,
    required this.type,
    this.isRead = false,
    required this.createdAt,
    this.readAt,
    this.metadata,
  });

  factory NotificationData.fromMap(Map<String, dynamic> map) {
    return NotificationData(
      id: map['id'],
      userId: map['user_id'],
      title: map['title'],
      message: map['message'],
      type: NotificationType.values.firstWhere(
        (e) => e.value == map['type'],
        orElse: () => NotificationType.systemAnnouncement,
      ),
      isRead: map['is_read'] ?? false,
      createdAt: DateTime.parse(map['created_at']),
      readAt: map['read_at'] != null ? DateTime.parse(map['read_at']) : null,
      metadata: map['metadata'],
    );
  }
}

/// Supabase-based AdminNotificationService
class AdminNotificationService {
  static SupabaseClient get _supabase {
    try {
      return Supabase.instance.client;
    } catch (e) {
      if (kDebugMode) print('Supabase error: $e');
      throw Exception('Supabase not initialized');
    }
  }

  Future<bool> sendNotification({
    required String userId,
    required String title,
    required String message,
    required NotificationType type,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      await _supabase.from('notifications').insert({
        'user_id': userId,
        'title': title,
        'message': message,
        'type': type.value,
        'metadata': metadata,
        'is_read': false,
        'created_at': DateTime.now().toIso8601String(),
      });
      return true;
    } catch (e) {
      if (kDebugMode) print('Error sending notification: $e');
      return false;
    }
  }

  Future<bool> sendBulkNotification({
    required List<String> userIds,
    required String title,
    required String message,
    required NotificationType type,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      final notifications = userIds.map((userId) => {
        'user_id': userId,
        'title': title,
        'message': message,
        'type': type.value,
        'metadata': metadata,
        'is_read': false,
        'created_at': DateTime.now().toIso8601String(),
      }).toList();

      await _supabase.from('notifications').insert(notifications);
      return true;
    } catch (e) {
      if (kDebugMode) print('Error sending bulk notification: $e');
      return false;
    }
  }

  Stream<List<NotificationData>> getUserNotifications(String userId) {
    return _supabase
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .map((data) => data.map((n) => NotificationData.fromMap(n)).toList());
  }

  Future<bool> markAsRead(String notificationId) async {
    try {
      await _supabase
          .from('notifications')
          .update({
            'is_read': true,
            'read_at': DateTime.now().toIso8601String(),
          })
          .eq('id', notificationId);
      return true;
    } catch (e) {
      if (kDebugMode) print('Error marking notification as read: $e');
      return false;
    }
  }

  Future<bool> markAllAsRead(String userId) async {
    try {
      await _supabase
          .from('notifications')
          .update({
            'is_read': true,
            'read_at': DateTime.now().toIso8601String(),
          })
          .eq('user_id', userId);
      return true;
    } catch (e) {
      if (kDebugMode) print('Error marking all notifications as read: $e');
      return false;
    }
  }

  Future<bool> deleteNotification(String notificationId) async {
    try {
      await _supabase
          .from('notifications')
          .delete()
          .eq('id', notificationId);
      return true;
    } catch (e) {
      if (kDebugMode) print('Error deleting notification: $e');
      return false;
    }
  }

  Future<bool> deleteAllNotifications(String userId) async {
    try {
      await _supabase
          .from('notifications')
          .delete()
          .eq('user_id', userId);
      return true;
    } catch (e) {
      if (kDebugMode) print('Error deleting all notifications: $e');
      return false;
    }
  }
}
    required this.userId,
    required this.title,
    required this.message,
    required this.type,
    required this.isRead,
    required this.createdAt,
    this.readAt,
    this.metadata,
  });

  factory NotificationData.fromDocument(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return NotificationData(
      id: doc.id,
      userId: data['userId'] ?? '',
      title: data['title'] ?? '',
      message: data['message'] ?? '',
      type: NotificationType.values.firstWhere(
        (t) => t.value == data['type'],
        orElse: () => NotificationType.systemAnnouncement,
      ),
      isRead: data['isRead'] ?? false,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      readAt: data['readAt'] != null 
          ? (data['readAt'] as Timestamp).toDate() 
          : null,
      metadata: data['metadata'] as Map<String, dynamic>?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'title': title,
      'message': message,
      'type': type.value,
      'isRead': isRead,
      'createdAt': Timestamp.fromDate(createdAt),
      if (readAt != null) 'readAt': Timestamp.fromDate(readAt!),
      if (metadata != null) 'metadata': metadata,
    };
  }

  NotificationData copyWith({
    String? id,
    String? userId,
    String? title,
    String? message,
    NotificationType? type,
    bool? isRead,
    DateTime? createdAt,
    DateTime? readAt,
    Map<String, dynamic>? metadata,
  }) {
    return NotificationData(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      message: message ?? this.message,
      type: type ?? this.type,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
      readAt: readAt ?? this.readAt,
      metadata: metadata ?? this.metadata,
    );
  }
}

class AdminNotificationService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Send notification to specific user
  static Future<void> sendNotification({
    required String userId,
    required String title,
    required String message,
    required NotificationType type,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      final notification = NotificationData(
        id: '',
        userId: userId,
        title: title,
        message: message,
        type: type,
        isRead: false,
        createdAt: DateTime.now(),
        metadata: metadata,
      );

      await _firestore.collection('notifications').add(notification.toMap());
    } catch (e) {
      if (kDebugMode) {
        print('Error sending notification: $e');
      }
    }
  }

  // Send notification for admin registration request
  static Future<void> notifyAdminRegistrationRequest({
    required String applicantId,
    required String applicantName,
    required String department,
    required String role,
  }) async {
    try {
      // Get all super admins
      final superAdmins = await _firestore
          .collection('admins')
          .where('role', isEqualTo: 'superadmin')
          .get();

      // Send notification to each super admin
      for (final adminDoc in superAdmins.docs) {
        await sendNotification(
          userId: adminDoc.id,
          title: 'New Admin Registration Request',
          message: '$applicantName has requested to become a $role for $department department.',
          type: NotificationType.adminRequest,
          metadata: {
            'applicantId': applicantId,
            'applicantName': applicantName,
            'department': department,
            'role': role,
          },
        );
      }

      // Send confirmation to applicant
      await sendNotification(
        userId: applicantId,
        title: 'Registration Request Submitted',
        message: 'Your department admin registration request has been submitted and is under review.',
        type: NotificationType.adminRequest,
        metadata: {
          'department': department,
          'role': role,
          'status': 'pending',
        },
      );
    } catch (e) {
      if (kDebugMode) {
        print('Error sending admin registration notifications: $e');
      }
    }
  }

  // Send notification for admin approval
  static Future<void> notifyAdminApproval({
    required String userId,
    required String userName,
    required String department,
    required String role,
    required String approvedBy,
  }) async {
    await sendNotification(
      userId: userId,
      title: 'Admin Registration Approved! 🎉',
      message: 'Congratulations! Your request to become a $role for $department department has been approved. You can now access the admin dashboard.',
      type: NotificationType.adminApproval,
      metadata: {
        'department': department,
        'role': role,
        'approvedBy': approvedBy,
        'approvedAt': DateTime.now().toIso8601String(),
      },
    );
  }

  // Send notification for admin rejection
  static Future<void> notifyAdminRejection({
    required String userId,
    required String userName,
    required String department,
    required String role,
    required String reason,
    required String rejectedBy,
  }) async {
    await sendNotification(
      userId: userId,
      title: 'Admin Registration Update',
      message: 'Your request to become a $role for $department department was not approved. Reason: $reason',
      type: NotificationType.adminRejection,
      metadata: {
        'department': department,
        'role': role,
        'reason': reason,
        'rejectedBy': rejectedBy,
        'rejectedAt': DateTime.now().toIso8601String(),
      },
    );
  }

  // Send notification for report assignment
  static Future<void> notifyReportAssignment({
    required String adminId,
    required String reportId,
    required String reportTitle,
    required String assignedBy,
  }) async {
    await sendNotification(
      userId: adminId,
      title: 'New Report Assigned',
      message: 'A new report "$reportTitle" has been assigned to you.',
      type: NotificationType.reportAssignment,
      metadata: {
        'reportId': reportId,
        'reportTitle': reportTitle,
        'assignedBy': assignedBy,
        'assignedAt': DateTime.now().toIso8601String(),
      },
    );
  }

  // Send notification for report status update
  static Future<void> notifyReportUpdate({
    required String userId,
    required String reportId,
    required String reportTitle,
    required String oldStatus,
    required String newStatus,
    required String updatedBy,
  }) async {
    await sendNotification(
      userId: userId,
      title: 'Report Status Updated',
      message: 'Your report "$reportTitle" status has been updated from $oldStatus to $newStatus.',
      type: NotificationType.reportUpdate,
      metadata: {
        'reportId': reportId,
        'reportTitle': reportTitle,
        'oldStatus': oldStatus,
        'newStatus': newStatus,
        'updatedBy': updatedBy,
        'updatedAt': DateTime.now().toIso8601String(),
      },
    );
  }

  // Send system announcement to department
  static Future<void> sendDepartmentAnnouncement({
    required String department,
    required String title,
    required String message,
    required String sentBy,
  }) async {
    try {
      // Get all department admins for this department
      final departmentAdmins = await _firestore
          .collection('department_admins')
          .where('department', isEqualTo: department)
          .where('status', isEqualTo: 'active')
          .get();

      // Send to all department admins
      for (final adminDoc in departmentAdmins.docs) {
        await sendNotification(
          userId: adminDoc.id,
          title: title,
          message: message,
          type: NotificationType.departmentUpdate,
          metadata: {
            'department': department,
            'sentBy': sentBy,
            'sentAt': DateTime.now().toIso8601String(),
          },
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error sending department announcement: $e');
      }
    }
  }

  // Get notifications for current user
  static Stream<List<NotificationData>> getUserNotifications(String userId) {
    return _firestore
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => NotificationData.fromDocument(doc))
            .toList());
  }

  // Get unread notifications count
  static Stream<int> getUnreadNotificationsCount(String userId) {
    return _firestore
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  // Mark notification as read
  static Future<void> markAsRead(String notificationId) async {
    try {
      await _firestore.collection('notifications').doc(notificationId).update({
        'isRead': true,
        'readAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      if (kDebugMode) {
        print('Error marking notification as read: $e');
      }
    }
  }

  // Mark all notifications as read for user
  static Future<void> markAllAsRead(String userId) async {
    try {
      final batch = _firestore.batch();
      
      final unreadNotifications = await _firestore
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .where('isRead', isEqualTo: false)
          .get();

      for (final doc in unreadNotifications.docs) {
        batch.update(doc.reference, {
          'isRead': true,
          'readAt': FieldValue.serverTimestamp(),
        });
      }

      await batch.commit();
    } catch (e) {
      if (kDebugMode) {
        print('Error marking all notifications as read: $e');
      }
    }
  }

  // Delete notification
  static Future<void> deleteNotification(String notificationId) async {
    try {
      await _firestore.collection('notifications').doc(notificationId).delete();
    } catch (e) {
      if (kDebugMode) {
        print('Error deleting notification: $e');
      }
    }
  }

  // Delete old notifications (cleanup)
  static Future<void> cleanupOldNotifications({int daysOld = 30}) async {
    try {
      final cutoffDate = DateTime.now().subtract(Duration(days: daysOld));
      
      final oldNotifications = await _firestore
          .collection('notifications')
          .where('createdAt', isLessThan: Timestamp.fromDate(cutoffDate))
          .get();

      final batch = _firestore.batch();
      for (final doc in oldNotifications.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
      
      if (kDebugMode) {
        print('Cleaned up ${oldNotifications.docs.length} old notifications');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error cleaning up old notifications: $e');
      }
    }
  }
}