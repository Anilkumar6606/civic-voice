import '../utils/constants.dart';

class Location {
  final double latitude;
  final double longitude;

  const Location(this.latitude, this.longitude);

  Map<String, dynamic> toMap() => {
    'latitude': latitude,
    'longitude': longitude,
  };

  static Location fromMap(Map<String, dynamic> map) => Location(
    map['latitude']?.toDouble() ?? 0.0,
    map['longitude']?.toDouble() ?? 0.0,
  );
}

class Report {
  final String id;
  final String userId;
  final String userName;
  final String userEmail;
  final String title;
  final String description;
  final ReportCategory category;
  final Priority priority;
  final ReportStatus status;
  final List<String> imageUrls;
  final Location? location;
  final String address;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final int votes;
  final int viewCount;
  final List<String> comments;
  final List<String> likedBy;
  final int commentsCount;
  final String? assignedTo;
  final List<ReportUpdate> updates;
  final List<String>? resolutionImageUrls;
  final bool isResolved;
  final String? rejectionReason;
  final bool isAnonymous;

  Report({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userEmail,
    required this.title,
    required this.description,
    required this.category,
    required this.priority,
    required this.status,
    required this.imageUrls,
    this.location,
    required this.address,
    required this.createdAt,
    this.updatedAt,
    required this.votes,
    required this.viewCount,
    required this.comments,
    this.likedBy = const [],
    this.commentsCount = 0,
    this.assignedTo,
    this.updates = const [],
    this.resolutionImageUrls,
    this.isResolved = false,
    this.rejectionReason,
    this.isAnonymous = false,
  });

  factory Report.fromMap(Map<String, dynamic> data) {
    final latitude = (data['latitude'] as num?)?.toDouble();
    final longitude = (data['longitude'] as num?)?.toDouble();
    final rawName = (data['user_name'] ?? '').toString().trim();
    final rawEmail = (data['user_email'] ?? '').toString().trim();
    final parsedAnonymous = _parseBool(
      data['is_anonymous'] ?? data['isAnonymous'],
    );
    final inferredAnonymous =
        parsedAnonymous || (rawEmail.isEmpty && _isAnonymousLabel(rawName));
    final resolvedName = inferredAnonymous
        ? 'Anonymous'
        : _resolveReporterName(rawName, rawEmail);

    final location = data['location'] is Map<String, dynamic>
        ? Location.fromMap(data['location'])
        : (latitude != null && longitude != null
              ? Location(latitude, longitude)
              : null);

    return Report(
      id: data['id'] ?? '',
      userId: data['user_id'] ?? '',
      userName: resolvedName,
      userEmail: inferredAnonymous ? '' : rawEmail,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      category: _parseCategory(data['category']),
      priority: _parsePriority(data['priority']),
      status: _parseStatus(data['status']),
      imageUrls:
          _parseImageUrls(data['image_urls']) +
          _parseImageUrls(data['image_url']),
      location: location,
      address: data['address'] ?? '',
      createdAt: _parseDateTime(data['created_at']) ?? DateTime.now(),
      updatedAt: _parseDateTime(data['updated_at']),
      votes: _parseInt(data['votes'] ?? data['votes_count']),
      viewCount: _parseInt(data['view_count'] ?? data['views_count']),
      comments: List<String>.from(data['comments'] ?? []),
      likedBy: List<String>.from(data['liked_by'] ?? data['likedBy'] ?? []),
      commentsCount: _parseInt(data['comments_count'] ?? data['commentsCount']),
      assignedTo: data['assigned_to'] ?? data['assignedTo'],
      updates:
          (data['updates'] as List<dynamic>?)
              ?.map((e) => ReportUpdate.fromMap(e))
              .toList() ??
          [],
      resolutionImageUrls: data['resolution_image_urls'] != null
          ? List<String>.from(data['resolution_image_urls'])
          : (data['resolutionImageUrls'] != null
                ? List<String>.from(data['resolutionImageUrls'])
                : null),
      isResolved: data['is_resolved'] ?? data['isResolved'] ?? false,
      rejectionReason: data['rejection_reason'] ?? data['rejectionReason'],
      isAnonymous: inferredAnonymous,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'user_name': userName,
      'user_email': userEmail,
      'title': title,
      'description': description,
      'category': category.toString(),
      'priority': priority.toString(),
      'status': status.toString(),
      'image_urls': imageUrls,
      'location': location?.toMap(),
      'address': address,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
      'votes': votes,
      'view_count': viewCount,
      'comments': comments,
      'liked_by': likedBy,
      'comments_count': commentsCount,
      'assigned_to': assignedTo,
      'updates': updates.map((e) => e.toMap()).toList(),
      'resolution_image_urls': resolutionImageUrls,
      'is_resolved': isResolved,
      'rejection_reason': rejectionReason,
      'is_anonymous': isAnonymous,
    };
  }

  Report copyWith({
    String? title,
    String? description,
    ReportCategory? category,
    Priority? priority,
    ReportStatus? status,
    List<String>? imageUrls,
    Location? location,
    String? address,
    DateTime? updatedAt,
    int? votes,
    int? viewCount,
    List<String>? comments,
    List<String>? likedBy,
    int? commentsCount,
    String? assignedTo,
    List<ReportUpdate>? updates,
    List<String>? resolutionImageUrls,
    bool? isResolved,
    String? rejectionReason,
    bool? isAnonymous,
  }) {
    return Report(
      id: id,
      userId: userId,
      userName: userName,
      userEmail: userEmail,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      imageUrls: imageUrls ?? this.imageUrls,
      location: location ?? this.location,
      address: address ?? this.address,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      votes: votes ?? this.votes,
      viewCount: viewCount ?? this.viewCount,
      comments: comments ?? this.comments,
      likedBy: likedBy ?? this.likedBy,
      commentsCount: commentsCount ?? this.commentsCount,
      assignedTo: assignedTo ?? this.assignedTo,
      updates: updates ?? this.updates,
      resolutionImageUrls: resolutionImageUrls ?? this.resolutionImageUrls,
      isResolved: isResolved ?? this.isResolved,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      isAnonymous: isAnonymous ?? this.isAnonymous,
    );
  }

  bool isLikedBy(String userId) => likedBy.contains(userId);

  double get progressPercentage {
    switch (status) {
      case ReportStatus.submitted:
        return 0.25; // Stage 1: Report submitted by user
      case ReportStatus.underReview:
        return 0.5; // Stage 2: Under review by admin
      case ReportStatus.inProgress:
        return 0.75; // Stage 3: Work started by admin
      case ReportStatus.resolved:
        return 1.0; // Stage 4: Resolved
      case ReportStatus.rejected:
        return 0.0; // Rejected - no progress
    }
  }

  String get progressStage {
    switch (status) {
      case ReportStatus.submitted:
        return 'Report Submitted';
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

  int get currentStageNumber {
    switch (status) {
      case ReportStatus.submitted:
        return 1;
      case ReportStatus.underReview:
        return 2;
      case ReportStatus.inProgress:
        return 3;
      case ReportStatus.resolved:
        return 4;
      case ReportStatus.rejected:
        return 0;
    }
  }

  /// Helper method to parse image URLs from database, handling null values
  static List<String> _parseImageUrls(dynamic imageUrlsData) {
    if (imageUrlsData == null) {
      // Return empty list, will be handled by fallback logic
      return [];
    }

    if (imageUrlsData is List) {
      return List<String>.from(imageUrlsData);
    }

    if (imageUrlsData is String) {
      // Handle single URL string
      return [imageUrlsData];
    }

    return [];
  }

  static String _normalizeEnumValue(dynamic value) {
    if (value == null) return '';
    final raw = value.toString().trim();
    if (raw.isEmpty) return '';
    final withoutPrefix = raw.contains('.') ? raw.split('.').last : raw;
    return withoutPrefix.replaceAll(RegExp(r'[_\s-]'), '').toLowerCase();
  }

  static ReportCategory _parseCategory(dynamic value) {
    final normalized = _normalizeEnumValue(value);
    switch (normalized) {
      case 'infrastructure':
        return ReportCategory.infrastructure;
      case 'utilities':
      case 'utility':
      case 'electric':
      case 'electricity':
        return ReportCategory.utilities;
      case 'water':
        return ReportCategory.water;
      case 'sanitation':
      case 'waste':
      case 'garbage':
        return ReportCategory.sanitation;
      case 'traffic':
      case 'road':
      case 'roads':
        return ReportCategory.traffic;
      case 'environment':
        return ReportCategory.environment;
      case 'security':
      case 'safety':
        return ReportCategory.security;
      case 'publicspaces':
      case 'publicspace':
      case 'park':
      case 'parks':
        return ReportCategory.publicSpaces;
      case 'transport':
        return ReportCategory.transport;
      default:
        return ReportCategory.other;
    }
  }

  static Priority _parsePriority(dynamic value) {
    final normalized = _normalizeEnumValue(value);
    switch (normalized) {
      case 'low':
        return Priority.low;
      case 'medium':
        return Priority.medium;
      case 'high':
        return Priority.high;
      case 'urgent':
      case 'critical':
        return Priority.urgent;
      case 'emergency':
        return Priority.emergency;
      default:
        return Priority.medium;
    }
  }

  static ReportStatus _parseStatus(dynamic value) {
    final normalized = _normalizeEnumValue(value);
    switch (normalized) {
      case 'submitted':
      case 'pending':
      case 'new':
        return ReportStatus.submitted;
      case 'underreview':
      case 'review':
        return ReportStatus.underReview;
      case 'inprogress':
      case 'inprocess':
      case 'processing':
        return ReportStatus.inProgress;
      case 'resolved':
      case 'closed':
        return ReportStatus.resolved;
      case 'rejected':
        return ReportStatus.rejected;
      default:
        return ReportStatus.submitted;
    }
  }

  static int _parseInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString()) ?? 0;
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString());
  }

  static bool _parseBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    final text = value?.toString().trim().toLowerCase() ?? '';
    return text == 'true' || text == '1' || text == 'yes';
  }

  static bool _isAnonymousLabel(String value) {
    final name = value.trim().toLowerCase();
    return name == 'anonymous' || name == 'anonymous user' || name == 'anon';
  }

  static String _resolveReporterName(String name, String email) {
    final trimmedName = name.trim();
    if (trimmedName.isNotEmpty && !_isAnonymousLabel(trimmedName)) {
      return trimmedName;
    }

    final trimmedEmail = email.trim();
    if (trimmedEmail.contains('@')) {
      final emailPrefix = trimmedEmail.split('@').first.trim();
      if (emailPrefix.isNotEmpty) {
        return emailPrefix;
      }
    }

    return 'Citizen';
  }
}

class ReportUpdate {
  final String id;
  final ReportStatus status;
  final String message;
  final DateTime timestamp;
  final String? updatedBy;
  final List<String>? imageUrls;

  ReportUpdate({
    required this.id,
    required this.status,
    required this.message,
    required this.timestamp,
    this.updatedBy,
    this.imageUrls,
  });

  factory ReportUpdate.fromMap(Map<String, dynamic> map) {
    return ReportUpdate(
      id: map['id'],
      status: ReportStatus.values.firstWhere(
        (e) => e.toString() == map['status'],
        orElse: () => ReportStatus.submitted,
      ),
      message: map['message'],
      timestamp: DateTime.parse(
        map['timestamp'] ?? DateTime.now().toIso8601String(),
      ),
      updatedBy: map['updatedBy'],
      imageUrls: map['imageUrls'] != null
          ? List<String>.from(map['imageUrls'])
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'status': status.toString(),
      'message': message,
      'timestamp': timestamp.toIso8601String(),
      'updatedBy': updatedBy,
      'imageUrls': imageUrls,
    };
  }
}
