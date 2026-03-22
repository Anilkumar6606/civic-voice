import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/report.dart';
import '../utils/constants.dart';
import 'emergency_service.dart';

class EmergencyAlertService {
  static SupabaseClient get supabase {
    try {
      return Supabase.instance.client;
    } catch (e) {
      throw Exception('Supabase not initialized. Error: $e');
    }
  }

  /// Sends emergency alerts via Supabase Edge Function
  static Future<bool> sendEmergencyAlert({
    required Report report,
    required String reporterName,
    required EmergencyAnalysis analysis,
    List<String>? customRecipients,
    List<String>? customWhatsAppRecipients,
  }) async {
    try {
      if (kDebugMode) {
        print('🚨 Sending emergency alert for report: ${report.id}');
        print('   Priority: ${report.priority.displayName}');
        print('   Keywords: ${analysis.detectedKeywords}');
      }

      // Prepare alert data
      final alertData = {
        'reportId': report.id,
        'title': report.title,
        'description': report.description,
        'location': report.address,
        'reporterName': reporterName,
        'priority': report.priority.displayName,
        'emergencyKeywords': analysis.detectedKeywords,
        'recipientNumbers': customRecipients ?? [],
        'recipientWhatsApp': customWhatsAppRecipients ?? [],
      };

      // Call Supabase Edge Function
      final response = await supabase.functions.invoke(
        'emergency-alert',
        body: alertData,
      );

      if (response.error != null) {
        if (kDebugMode) {
          print('❌ Emergency alert function error: ${response.error}');
        }
        return false;
      }

      final result = response.data;
      final success = result['success'] == true;

      if (kDebugMode) {
        if (success) {
          print('✅ Emergency alerts sent successfully');
          print('   SMS sent: ${result['alertsSent']['sms']}');
          print('   WhatsApp sent: ${result['alertsSent']['whatsapp']}');
        } else {
          print('❌ Emergency alert failed: ${result['error']}');
        }
      }

      return success;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Emergency alert service error: $e');
      }
      return false;
    }
  }

  /// Gets emergency contacts from database
  static Future<List<EmergencyContact>> getEmergencyContacts() async {
    try {
      final response = await supabase
          .from('emergency_contacts')
          .select('*')
          .eq('active', true)
          .order('priority');

      return (response as List)
          .map((contact) => EmergencyContact.fromMap(contact))
          .toList();
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error fetching emergency contacts: $e');
      }
      return [];
    }
  }

  /// Logs emergency response
  static Future<bool> logEmergencyResponse({
    required String emergencyLogId,
    required String responderName,
    required String responderRole,
    required String
    responseType, // 'acknowledged', 'dispatched', 'on_scene', 'resolved'
    String? responseMessage,
    double? locationLat,
    double? locationLng,
    DateTime? estimatedArrival,
    DateTime? actualArrival,
    List<String>? responseImages,
  }) async {
    try {
      final responseData = {
        'emergency_log_id': emergencyLogId,
        'responder_id': supabase.auth.currentUser?.id,
        'responder_name': responderName,
        'responder_role': responderRole,
        'response_type': responseType,
        'response_message': responseMessage,
        'location_lat': locationLat,
        'location_lng': locationLng,
        'estimated_arrival': estimatedArrival?.toIso8601String(),
        'actual_arrival': actualArrival?.toIso8601String(),
        'response_images': responseImages,
      };

      await supabase.from('emergency_responses').insert(responseData);

      // Update emergency log status
      final updateData = <String, dynamic>{};
      if (responseType == 'acknowledged') {
        updateData['acknowledged_at'] = DateTime.now().toIso8601String();
        updateData['acknowledged_by'] = supabase.auth.currentUser?.id;
      } else if (responseType == 'resolved') {
        updateData['resolved_at'] = DateTime.now().toIso8601String();
        updateData['resolved_by'] = supabase.auth.currentUser?.id;
      }

      if (updateData.isNotEmpty) {
        await supabase
            .from('emergency_logs')
            .update(updateData)
            .eq('id', emergencyLogId);
      }

      if (kDebugMode) {
        print('✅ Emergency response logged: $responseType');
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error logging emergency response: $e');
      }
      return false;
    }
  }

  /// Gets emergency dashboard data
  static Future<List<EmergencyDashboardItem>> getEmergencyDashboard() async {
    try {
      final response = await supabase
          .from('emergency_dashboard')
          .select('*')
          .order('reported_at', ascending: false)
          .limit(50);

      return (response as List)
          .map((item) => EmergencyDashboardItem.fromMap(item))
          .toList();
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error fetching emergency dashboard: $e');
      }
      return [];
    }
  }

  /// Subscribes to real-time emergency updates
  static Stream<List<EmergencyDashboardItem>> subscribeToEmergencyUpdates() {
    return supabase
        .from('emergency_logs')
        .stream(primaryKey: ['id'])
        .asyncMap((_) async => await getEmergencyDashboard());
  }
}

/// Emergency contact model
class EmergencyContact {
  final String id;
  final String name;
  final String role;
  final String? phoneNumber;
  final String? whatsAppNumber;
  final String? email;
  final String? jurisdiction;
  final bool active;
  final int priority;

  EmergencyContact({
    required this.id,
    required this.name,
    required this.role,
    this.phoneNumber,
    this.whatsAppNumber,
    this.email,
    this.jurisdiction,
    required this.active,
    required this.priority,
  });

  factory EmergencyContact.fromMap(Map<String, dynamic> map) {
    return EmergencyContact(
      id: map['id'],
      name: map['name'],
      role: map['role'],
      phoneNumber: map['phone_number'],
      whatsAppNumber: map['whatsapp_number'],
      email: map['email'],
      jurisdiction: map['jurisdiction'],
      active: map['active'] ?? true,
      priority: map['priority'] ?? 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'role': role,
      'phone_number': phoneNumber,
      'whatsapp_number': whatsAppNumber,
      'email': email,
      'jurisdiction': jurisdiction,
      'active': active,
      'priority': priority,
    };
  }
}

/// Emergency dashboard item model
class EmergencyDashboardItem {
  final String reportId;
  final String title;
  final String description;
  final String priority;
  final bool isEmergency;
  final List<String> emergencyKeywords;
  final String address;
  final double? latitude;
  final double? longitude;
  final DateTime reportedAt;
  final String status;
  final String? emergencyLogId;
  final DateTime? triggeredAt;
  final DateTime? acknowledgedAt;
  final DateTime? resolvedAt;
  final int? responseTimeSeconds;
  final int? resolutionTimeSeconds;
  final bool? alertSuccess;
  final String? reporterName;
  final String? reporterEmail;

  EmergencyDashboardItem({
    required this.reportId,
    required this.title,
    required this.description,
    required this.priority,
    required this.isEmergency,
    required this.emergencyKeywords,
    required this.address,
    this.latitude,
    this.longitude,
    required this.reportedAt,
    required this.status,
    this.emergencyLogId,
    this.triggeredAt,
    this.acknowledgedAt,
    this.resolvedAt,
    this.responseTimeSeconds,
    this.resolutionTimeSeconds,
    this.alertSuccess,
    this.reporterName,
    this.reporterEmail,
  });

  factory EmergencyDashboardItem.fromMap(Map<String, dynamic> map) {
    return EmergencyDashboardItem(
      reportId: map['report_id'],
      title: map['title'],
      description: map['description'],
      priority: map['priority'],
      isEmergency: map['is_emergency'] ?? false,
      emergencyKeywords: List<String>.from(map['emergency_keywords'] ?? []),
      address: map['address'] ?? '',
      latitude: map['latitude']?.toDouble(),
      longitude: map['longitude']?.toDouble(),
      reportedAt: DateTime.parse(map['reported_at']),
      status: map['status'],
      emergencyLogId: map['emergency_log_id'],
      triggeredAt: map['triggered_at'] != null
          ? DateTime.parse(map['triggered_at'])
          : null,
      acknowledgedAt: map['acknowledged_at'] != null
          ? DateTime.parse(map['acknowledged_at'])
          : null,
      resolvedAt: map['resolved_at'] != null
          ? DateTime.parse(map['resolved_at'])
          : null,
      responseTimeSeconds: map['response_time_seconds'],
      resolutionTimeSeconds: map['resolution_time_seconds'],
      alertSuccess: map['alert_success'],
      reporterName: map['reporter_name'],
      reporterEmail: map['reporter_email'],
    );
  }

  Duration? get responseTime {
    if (responseTimeSeconds != null) {
      return Duration(seconds: responseTimeSeconds!);
    }
    return null;
  }

  Duration? get resolutionTime {
    if (resolutionTimeSeconds != null) {
      return Duration(seconds: resolutionTimeSeconds!);
    }
    return null;
  }

  bool get isAcknowledged => acknowledgedAt != null;
  bool get isResolved => resolvedAt != null;

  String get statusDisplay {
    if (isResolved) return 'Resolved';
    if (isAcknowledged) return 'Acknowledged';
    return 'Pending Response';
  }
}
