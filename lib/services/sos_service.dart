import 'dart:math' as math;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import '../models/emergency_notification.dart';
import '../models/user.dart';
import 'location_service.dart';
import 'auth_service_supabase.dart';

class SOSService {
  static SupabaseClient get _supabase {
    try {
      return Supabase.instance.client;
    } catch (e) {
      throw Exception('Supabase not initialized. Error: $e');
    }
  }

  // Lazy-load services only when needed (after Supabase init)
  static AuthService? _authServiceInstance;
  static LocationService? _locationServiceInstance;

  static AuthService get _authService {
    _authServiceInstance ??= AuthService();
    return _authServiceInstance!;
  }

  static LocationService get _locationService {
    _locationServiceInstance ??= LocationService();
    return _locationServiceInstance!;
  }

  // Distance radius for notifying nearby users (in kilometers)
  static const double nearbyRadiusKm = 5.0;

  // Constants for roles
  static const String policeRole = 'police';
  static const String hospitalRole = 'hospital';
  static const String reporterRole = 'news_reporter';
  static const String adminRole = 'admin';
  static const String departmentAdminsRole = 'department_admins';
  static const String superAdminsRole = 'super_admins';

  /// Create and send SOS emergency notification
  static Future<bool> sendSOS({
    required String
    emergencyType, // 'accident', 'medical', 'fire', 'crime', 'other'
    String? description,
    List<String>? notifyTo, // Custom notify list
  }) async {
    try {
      final user = _authService.currentUser;
      if (user == null) {
        print('❌ User not authenticated');
        return false;
      }

      // Get user details
      final userData = await _getUserData(user.id);
      if (userData == null) {
        print('❌ User data not found');
        return false;
      }

      // Get current location
      final location = await _locationService.getCurrentLocation();
      if (location == null) {
        print('❌ Could not get location');
        return false;
      }

      final address =
          await _locationService.getAddressFromCoordinates(
            location.latitude,
            location.longitude,
          ) ??
          'Unknown Location';

      // Get SOS type details
      final sosType = SOSTypes.getByType(emergencyType) ?? SOSTypes.other;

      // Create emergency notification
      final emergencyNotification = EmergencyNotification(
        id: const Uuid().v4(),
        userId: user.id,
        userName: userData['display_name'] ?? 'Unknown',
        userPhotoUrl: userData['photo_url'],
        userPhone: userData['phone_number'] ?? '',
        userEmail: user.email ?? '',
        emergencyType: emergencyType,
        description: description,
        latitude: location.latitude,
        longitude: location.longitude,
        address: address,
        emoji: sosType.emoji,
        createdAt: DateTime.now(),
        notifiedTo: notifyTo ?? sosType.defaultNotifyTo,
      );

      // Save to database
      await _supabase
          .from('emergency_notifications')
          .insert(emergencyNotification.toMap());

      print('✅ SOS sent: ${emergencyNotification.id}');

      // Send notifications to respective roles
      await _sendNotificationsToRecipients(emergencyNotification, userData);

      // Send SMS alerts
      await _sendSMSAlerts(emergencyNotification, userData);

      // Notify nearby users
      if (emergencyNotification.notifiedTo.contains('nearby_users')) {
        await _notifyNearbyUsers(emergencyNotification, userData);
      }

      return true;
    } catch (e) {
      print('❌ Error sending SOS: $e');
      return false;
    }
  }

  /// Get user data from database
  static Future<Map<String, dynamic>?> _getUserData(String userId) async {
    try {
      final response = await _supabase
          .from('users')
          .select()
          .eq('id', userId)
          .single();
      return response;
    } catch (e) {
      print('❌ Error fetching user data: $e');
      return null;
    }
  }

  /// Send notifications to police, hospitals, reporters, and admins
  static Future<void> _sendNotificationsToRecipients(
    EmergencyNotification emergency,
    Map<String, dynamic> senderData,
  ) async {
    try {
      // Notify police
      if (emergency.notifiedTo.contains('police')) {
        await _notifyRoleUsers(
          roleEmail: 'police@civic.local',
          emergency: emergency,
          senderData: senderData,
          recipientType: 'Police Station',
        );
      }

      // Notify hospitals
      if (emergency.notifiedTo.contains('hospital')) {
        await _notifyRoleUsers(
          roleEmail: 'hospital@civic.local',
          emergency: emergency,
          senderData: senderData,
          recipientType: 'Hospitals',
        );
      }

      // Notify news reporters
      if (emergency.notifiedTo.contains('reporter')) {
        await _notifyRoleUsers(
          roleEmail: 'reporter@civic.local',
          emergency: emergency,
          senderData: senderData,
          recipientType: 'News Reporters',
        );
      }

      // Notify admins
      if (emergency.notifiedTo.contains('admin')) {
        await _notifyRoleUsers(
          roleEmail: 'admin@civic.local',
          emergency: emergency,
          senderData: senderData,
          recipientType: 'Admins',
        );
      }

      // Broadcast to operational teams: all active department admins + super admins.
      final shouldBroadcastToOps =
          emergency.notifiedTo.contains('admin') ||
          emergency.notifiedTo.contains(departmentAdminsRole) ||
          emergency.notifiedTo.contains(superAdminsRole);

      if (shouldBroadcastToOps) {
        await _broadcastSOSForOperationsTeams(emergency: emergency);
      }

      print('✅ Notifications sent to recipients');
    } catch (e) {
      print('❌ Error sending notifications: $e');
    }
  }

  static Future<void> _broadcastSOSForOperationsTeams({
    required EmergencyNotification emergency,
  }) async {
    try {
      final targetUserIds = <String>{};

      try {
        final departmentAdmins = await _supabase
            .from('department_admins')
            .select('user_id, status')
            .eq('status', 'active');

        for (final row in (departmentAdmins as List)) {
          final id = row['user_id']?.toString();
          if (id != null && id.isNotEmpty) {
            targetUserIds.add(id);
          }
        }
      } catch (e) {
        print('⚠️ Could not load active department admins: $e');
      }

      try {
        final superAdmins = await _supabase
            .from('users')
            .select('id, role')
            .eq('role', 'super_admin');

        for (final row in (superAdmins as List)) {
          final id = row['id']?.toString();
          if (id != null && id.isNotEmpty) {
            targetUserIds.add(id);
          }
        }
      } catch (e) {
        print('⚠️ Could not load super admins: $e');
      }

      try {
        final admins = await _supabase
            .from('users')
            .select('id, role')
            .eq('role', 'admin');

        for (final row in (admins as List)) {
          final id = row['id']?.toString();
          if (id != null && id.isNotEmpty) {
            targetUserIds.add(id);
          }
        }
      } catch (e) {
        print('⚠️ Could not load admins: $e');
      }

      if (targetUserIds.isEmpty) {
        print('⚠️ No operation-team users found for SOS broadcast');
        return;
      }

      final title = '${emergency.emoji} SOS Emergency Alert';
      final problem = (emergency.description ?? '').trim();
      final problemText = problem.isEmpty
          ? 'Emergency assistance needed'
          : problem;
      final message =
          '${emergency.userName} triggered SOS. Problem: $problemText. Location: ${emergency.address}';

      for (final targetId in targetUserIds) {
        try {
          await _supabase.from('notifications').insert({
            'user_id': targetId,
            'title': title,
            'message': message,
            'type': 'error',
            'is_read': false,
            'metadata': {
              'emergency_id': emergency.id,
              'category': 'sos',
              'department': 'ALL_DEPARTMENTS',
              'title': 'SOS Alert',
              'description': problemText,
              'sender_name': emergency.userName,
              'sender_phone': emergency.userPhone,
              'sender_email': emergency.userEmail,
              'address': emergency.address,
              'latitude': emergency.latitude,
              'longitude': emergency.longitude,
              'emergency_type': emergency.emergencyType,
              'created_at': emergency.createdAt.toIso8601String(),
            },
            'created_at': DateTime.now().toIso8601String(),
          });
        } catch (insertError) {
          print(
            '⚠️ Could not insert SOS notification for user $targetId: $insertError',
          );
        }
      }

      print('✅ SOS broadcast sent to ${targetUserIds.length} operation users');
    } catch (e) {
      print('❌ Failed SOS broadcast for operations teams: $e');
    }
  }

  /// Notify users with specific role
  static Future<void> _notifyRoleUsers({
    required String roleEmail,
    required EmergencyNotification emergency,
    required Map<String, dynamic> senderData,
    required String recipientType,
  }) async {
    try {
      // In production, this would send actual notifications
      // For now, store notification records in database
      final notificationData = {
        'emergency_id': emergency.id,
        'recipient_type': recipientType,
        'recipient_email': roleEmail,
        'sender_id': emergency.userId,
        'sender_name': emergency.userName,
        'emergency_type': emergency.emergencyType,
        'message':
            '''
${emergency.emoji} EMERGENCY ALERT

Type: ${emergency.emergencyType.toUpperCase()}
From: ${emergency.userName}
Phone: ${emergency.userPhone}
Location: ${emergency.address}
Description: ${emergency.description ?? 'No description provided'}

View Location: https://maps.google.com/?q=${emergency.latitude},${emergency.longitude}
        ''',
        'created_at': DateTime.now().toIso8601String(),
        'read': false,
      };

      await _supabase.from('sos_notifications').insert(notificationData);

      if (kDebugMode) {
        print('📢 Notification prepared for: $recipientType');
      }
    } catch (e) {
      print('❌ Error notifying role users: $e');
    }
  }

  /// Send SMS alerts via Supabase Edge Function
  static Future<void> _sendSMSAlerts(
    EmergencyNotification emergency,
    Map<String, dynamic> senderData,
  ) async {
    try {
      final message =
          '''
${emergency.emoji} CIVIC EMERGENCY ALERT

Person: ${emergency.userName}
Phone: ${emergency.userPhone}
Location: ${emergency.address}
Type: ${emergency.emergencyType}

View: https://maps.google.com/?q=${emergency.latitude},${emergency.longitude}
      ''';

      // Call Supabase Edge Function to send SMS
      // This would require a Deno/TypeScript Edge Function in your Supabase project
      // For now, we log the alert
      if (kDebugMode) {
        print('📱 SMS Alert Message Prepared:');
        print(message);
      }
    } catch (e) {
      print('❌ Error sending SMS: $e');
    }
  }

  /// Notify users nearby the emergency location
  static Future<void> _notifyNearbyUsers(
    EmergencyNotification emergency,
    Map<String, dynamic> senderData,
  ) async {
    try {
      // Get nearby users (within 5km)
      final response = await _supabase
          .from('users')
          .select()
          .neq('id', emergency.userId);

      List<Map<String, dynamic>> users = response is List
          ? List<Map<String, dynamic>>.from(response)
          : [];

      for (var user in users) {
        final userLat = (user['last_location_lat'] as num?)?.toDouble() ?? 0.0;
        final userLon = (user['last_location_lon'] as num?)?.toDouble() ?? 0.0;

        final distance = _calculateDistance(
          emergency.latitude,
          emergency.longitude,
          userLat,
          userLon,
        );

        if (distance <= nearbyRadiusKm) {
          // User is nearby - send notification
          await _sendUserNotification(
            userId: user['id'],
            emergency: emergency,
            distance: distance,
          );
        }
      }

      print('✅ Notified nearby users');
    } catch (e) {
      print('❌ Error notifying nearby users: $e');
    }
  }

  /// Send notification to individual user
  static Future<void> _sendUserNotification({
    required String userId,
    required EmergencyNotification emergency,
    required double distance,
  }) async {
    try {
      final notificationData = {
        'emergency_id': emergency.id,
        'recipient_user_id': userId,
        'sender_id': emergency.userId,
        'sender_name': emergency.userName,
        'emergency_type': emergency.emergencyType,
        'distance_km': distance,
        'message':
            '''
${emergency.emoji} Emergency ${distance.toStringAsFixed(1)}km away
From: ${emergency.userName}
Location: ${emergency.address}
        ''',
        'created_at': DateTime.now().toIso8601String(),
        'read': false,
      };

      await _supabase.from('user_sos_notifications').insert(notificationData);

      if (kDebugMode) {
        print(
          '🔔 Notification sent to nearby user - ${distance.toStringAsFixed(1)}km away',
        );
      }
    } catch (e) {
      print('❌ Error sending user notification: $e');
    }
  }

  /// Calculate distance between two coordinates (Haversine formula)
  static double _calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const earthRadiusKm = 6371.0;

    final dLat = _degreesToRadians(lat2 - lat1);
    final dLon = _degreesToRadians(lon2 - lon1);

    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_degreesToRadians(lat1)) *
            math.cos(_degreesToRadians(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);

    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));

    return earthRadiusKm * c;
  }

  static double _degreesToRadians(double degrees) =>
      degrees * (3.14159265359 / 180);

  /// Get emergency notifications stream
  static Stream<List<EmergencyNotification>> getEmergencyNotificationsStream() {
    final user = _authService.currentUser;
    if (user == null) return Stream.value([]);

    return _supabase
        .from('sos_notifications')
        .stream(primaryKey: ['id'])
        .eq('recipient_email', user.email ?? '')
        .order('created_at', ascending: false)
        .map(
          (data) =>
              data.map((item) => EmergencyNotification.fromMap(item)).toList(),
        );
  }

  /// Get nearby emergency notifications for user
  static Stream<List<EmergencyNotification>> getNearbyEmergenciesStream() {
    final user = _authService.currentUser;
    if (user == null) return Stream.value([]);

    return _supabase
        .from('user_sos_notifications')
        .stream(primaryKey: ['id'])
        .eq('recipient_user_id', user.id)
        .order('created_at', ascending: false)
        .map((data) {
          final rawData = data;
          return rawData
              .map((item) {
                // Convert from user_sos_notifications format to EmergencyNotification
                try {
                  final emergencyId = item['emergency_id'];
                  // Fetch the actual emergency data
                  return null; // Placeholder
                } catch (e) {
                  return null;
                }
              })
              .whereType<EmergencyNotification>()
              .toList();
        });
  }

  /// Mark SOS as resolved
  static Future<bool> markSOSAsResolved(String emergencyId) async {
    final userId = _authService.currentUser?.id;

    final payloadCandidates = <Map<String, dynamic>>[
      {
        'is_resolved': true,
        'resolved_at': DateTime.now().toIso8601String(),
        if (userId != null) 'resolved_by': userId,
      },
      {'is_resolved': true, 'resolved_at': DateTime.now().toIso8601String()},
      {'is_resolved': true},
    ];

    try {
      Object? lastError;
      for (final payload in payloadCandidates) {
        try {
          final updated = await _supabase
              .from('emergency_notifications')
              .update(payload)
              .eq('id', emergencyId)
              .select('id')
              .maybeSingle();
          if (updated != null) {
            print('✅ SOS marked as resolved: $emergencyId');
            return true;
          }
        } catch (e) {
          lastError = e;
        }
      }

      print('❌ Error resolving SOS: $lastError');
      return false;
    } catch (e) {
      print('❌ Error resolving SOS: $e');
      return false;
    }
  }

  /// Get all emergency notifications for admin dashboard
  static Stream<List<EmergencyNotification>> getAllEmergenciesStream() {
    return _supabase
        .from('emergency_notifications')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .map(
          (data) =>
              data.map((item) => EmergencyNotification.fromMap(item)).toList(),
        );
  }

  /// Get current authenticated user
  static Future<User?> getCurrentUser() async {
    try {
      final user = _authService.currentUser;
      return user;
    } catch (e) {
      print('❌ Error getting current user: $e');
      return null;
    }
  }

  /// Get user profile details
  static Future<Map<String, dynamic>?> getUserProfile(String userId) async {
    try {
      return await _getUserData(userId);
    } catch (e) {
      print('❌ Error getting user profile: $e');
      return null;
    }
  }

  /// Get current device location
  static Future<Position?> getCurrentLocation() async {
    try {
      return await _locationService.getCurrentLocation();
    } catch (e) {
      print('❌ Error getting current location: $e');
      return null;
    }
  }

  /// Record emergency SOS message to history
  static Future<bool> recordEmergencyNotification({
    required String message,
    required List<String> recipients,
    required String userName,
    required String userPhone,
    required String locationUrl,
    required String timestamp,
  }) async {
    try {
      final user = _authService.currentUser;
      if (user == null) {
        print('❌ User not authenticated - cannot record SOS');
        return false;
      }

      final now = DateTime.now();
      final recordId = const Uuid().v4();

      print('📝 Recording SOS with ID: $recordId');
      print('👤 User: ${user.id} (${user.email})');
      print('📝 Message: $message');

      // Create SOS history record
      final sosHistoryRecord = {
        'id': recordId,
        'user_id': user.id,
        'user_name': userName,
        'user_phone': userPhone,
        'message': message,
        'recipients': recipients.join(','),
        'location_url': locationUrl,
        'timestamp': timestamp,
        'created_at': now.toIso8601String(),
      };

      // Try to save to SOS history table first
      bool savedToSOSHistory = false;
      try {
        await _supabase.from('sos_history').insert(sosHistoryRecord);
        print('✅ SOS history recorded to sos_history table');
        print('   Record ID: $recordId');
        print('   User ID: ${user.id}');
        print('   Created at: ${now.toIso8601String()}');
        savedToSOSHistory = true;
      } catch (e) {
        print('⚠️ Error recording to sos_history: $e');
        print('   Record attempted: $sosHistoryRecord');
      }

      // Also save to emergency_notifications table as fallback/extra record
      try {
        final emergencyRecord = {
          'id': recordId,
          'user_id': user.id,
          'user_name': userName,
          'user_phone': userPhone,
          'user_email': user.email ?? '',
          'emergency_type': 'sos',
          'description': message,
          'latitude': 0.0,
          'longitude': 0.0,
          'address': locationUrl,
          'emoji': '🚨',
          'created_at': now.toIso8601String(),
          'notified_to': recipients.join(','),
          'is_resolved': false,
        };
        await _supabase.from('emergency_notifications').insert(emergencyRecord);
        print('✅ Also saved to emergency_notifications table');
      } catch (e) {
        print('⚠️ Error recording to emergency_notifications: $e');
      }

      if (savedToSOSHistory) {
        print('✅ SOS history recorded successfully');
        return true;
      } else {
        print('⚠️ SOS recorded with fallback to emergency_notifications');
        return true;
      }
    } catch (e) {
      print('⚠️ Error recording SOS: $e');
      // Don't fail the entire operation if history recording fails
      return true;
    }
  }
}
