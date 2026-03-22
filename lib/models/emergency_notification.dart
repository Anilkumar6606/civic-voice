class EmergencyNotification {
  final String id;
  final String userId;
  final String userName;
  final String? userPhotoUrl;
  final String userPhone;
  final String userEmail;
  final String emergencyType; // 'accident', 'medical', 'fire', 'crime', 'other'
  final String? description;
  final double latitude;
  final double longitude;
  final String address;
  final String emoji; // 🚨, 🔥, 🚗, 🏥, etc.
  final DateTime createdAt;
  final DateTime? resolvedAt;
  final List<String>
  notifiedTo; // ['police', 'hospital', 'reporter', 'admin', 'nearby_users']
  final bool isResolved;
  final int responsesCount;
  final List<String> respondentIds; // Users who responded to this SOS

  EmergencyNotification({
    required this.id,
    required this.userId,
    required this.userName,
    this.userPhotoUrl,
    required this.userPhone,
    required this.userEmail,
    required this.emergencyType,
    this.description,
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.emoji,
    required this.createdAt,
    this.resolvedAt,
    required this.notifiedTo,
    this.isResolved = false,
    this.responsesCount = 0,
    this.respondentIds = const [],
  });

  // Convert to map for database
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'user_name': userName,
      'user_photo_url': userPhotoUrl,
      'user_phone': userPhone,
      'user_email': userEmail,
      'emergency_type': emergencyType,
      'description': description,
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'emoji': emoji,
      'created_at': createdAt.toIso8601String(),
      'resolved_at': resolvedAt?.toIso8601String(),
      'notified_to': notifiedTo,
      'is_resolved': isResolved,
      'responses_count': responsesCount,
      'respondent_ids': respondentIds,
    };
  }

  // Create from map
  factory EmergencyNotification.fromMap(Map<String, dynamic> map) {
    // Handle notified_to which can be a String or List
    List<String> notifiedToList = [];
    final notifiedToRaw = map['notified_to'];
    if (notifiedToRaw != null) {
      if (notifiedToRaw is List) {
        notifiedToList = List<String>.from(notifiedToRaw);
      } else if (notifiedToRaw is String) {
        // Split comma-separated string into list
        notifiedToList = notifiedToRaw
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
      }
    }

    return EmergencyNotification(
      id: map['id'] ?? '',
      userId: map['user_id'] ?? '',
      userName: map['user_name'] ?? 'Unknown',
      userPhotoUrl: map['user_photo_url'],
      userPhone: map['user_phone'] ?? '',
      userEmail: map['user_email'] ?? '',
      emergencyType: map['emergency_type'] ?? 'other',
      description: map['description'],
      latitude: (map['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 0.0,
      address: map['address'] ?? '',
      emoji: map['emoji'] ?? '🚨',
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'])
          : DateTime.now(),
      resolvedAt: map['resolved_at'] != null
          ? DateTime.parse(map['resolved_at'])
          : null,
      notifiedTo: notifiedToList,
      isResolved: map['is_resolved'] ?? false,
      responsesCount: map['responses_count'] ?? 0,
      respondentIds: _parseStringOrList(map['respondent_ids']),
    );
  }

  /// Helper to parse fields that might be stored as String or List in database
  static List<String> _parseStringOrList(dynamic value) {
    if (value == null) return [];
    if (value is List) return List<String>.from(value);
    if (value is String) {
      return value
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    return [];
  }

  // Copy with
  EmergencyNotification copyWith({
    String? id,
    String? userId,
    String? userName,
    String? userPhotoUrl,
    String? userPhone,
    String? userEmail,
    String? emergencyType,
    String? description,
    double? latitude,
    double? longitude,
    String? address,
    String? emoji,
    DateTime? createdAt,
    DateTime? resolvedAt,
    List<String>? notifiedTo,
    bool? isResolved,
    int? responsesCount,
    List<String>? respondentIds,
  }) {
    return EmergencyNotification(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userPhotoUrl: userPhotoUrl ?? this.userPhotoUrl,
      userPhone: userPhone ?? this.userPhone,
      userEmail: userEmail ?? this.userEmail,
      emergencyType: emergencyType ?? this.emergencyType,
      description: description ?? this.description,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      address: address ?? this.address,
      emoji: emoji ?? this.emoji,
      createdAt: createdAt ?? this.createdAt,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      notifiedTo: notifiedTo ?? this.notifiedTo,
      isResolved: isResolved ?? this.isResolved,
      responsesCount: responsesCount ?? this.responsesCount,
      respondentIds: respondentIds ?? this.respondentIds,
    );
  }
}

// SOS Types with emojis and colors
class SOSType {
  final String type;
  final String emoji;
  final String name;
  final String description;
  final List<String>
  defaultNotifyTo; // police, hospital, reporter, admin, nearby_users

  const SOSType({
    required this.type,
    required this.emoji,
    required this.name,
    required this.description,
    required this.defaultNotifyTo,
  });
}

class SOSTypes {
  static const accident = SOSType(
    type: 'accident',
    emoji: '🚗',
    name: 'Traffic Accident',
    description: 'Report a road accident',
    defaultNotifyTo: ['police', 'hospital', 'nearby_users', 'admin'],
  );

  static const medical = SOSType(
    type: 'medical',
    emoji: '🏥',
    name: 'Medical Emergency',
    description: 'Report a medical emergency',
    defaultNotifyTo: ['hospital', 'police', 'admin', 'nearby_users'],
  );

  static const fire = SOSType(
    type: 'fire',
    emoji: '🔥',
    name: 'Fire Emergency',
    description: 'Report a fire',
    defaultNotifyTo: ['police', 'hospital', 'admin', 'nearby_users'],
  );

  static const crime = SOSType(
    type: 'crime',
    emoji: '🚨',
    name: 'Crime/Safety',
    description: 'Report a crime or safety threat',
    defaultNotifyTo: ['police', 'admin', 'nearby_users'],
  );

  static const other = SOSType(
    type: 'other',
    emoji: '⚠️',
    name: 'Other Emergency',
    description: 'Other emergency',
    defaultNotifyTo: ['admin', 'nearby_users'],
  );

  static List<SOSType> getAll() => [accident, medical, fire, crime, other];

  static SOSType? getByType(String type) {
    try {
      return getAll().firstWhere((sos) => sos.type == type);
    } catch (e) {
      return other;
    }
  }
}
