class AppUser {
  final String id;
  final String email;
  final String displayName;
  final String? photoUrl;
  final DateTime createdAt;
  final DateTime? lastLogin;
  final int totalPoints;
  final List<String> badges;
  final int reportsSubmitted;
  final int reportsResolved;
  final bool isAnonymous;
  final bool isBanned;

  AppUser({
    required this.id,
    required this.email,
    required this.displayName,
    this.photoUrl,
    required this.createdAt,
    this.lastLogin,
    this.totalPoints = 0,
    this.badges = const [],
    this.reportsSubmitted = 0,
    this.reportsResolved = 0,
    this.isAnonymous = false,
    this.isBanned = false,
  });

  factory AppUser.fromJson(Map<String, dynamic> data, String id) {
    return AppUser(
      id: id,
      email: data['email'] ?? '',
      displayName: data['display_name'] ?? '',
      photoUrl: data['photo_url'],
      createdAt: DateTime.parse(data['created_at'] ?? DateTime.now().toIso8601String()),
      lastLogin: data['last_login'] != null 
          ? DateTime.parse(data['last_login']) 
          : null,
      totalPoints: data['total_points'] ?? 0,
      badges: List<String>.from(data['badges'] ?? []),
      reportsSubmitted: data['reports_submitted'] ?? 0,
      reportsResolved: data['reports_resolved'] ?? 0,
      isAnonymous: data['is_anonymous'] ?? false,
      isBanned: data['is_banned'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'email': email,
      'display_name': displayName,
      'photo_url': photoUrl,
      'created_at': createdAt.toIso8601String(),
      'last_login': lastLogin?.toIso8601String(),
      'total_points': totalPoints,
      'badges': badges,
      'reports_submitted': reportsSubmitted,
      'reports_resolved': reportsResolved,
      'is_anonymous': isAnonymous,
      'is_banned': isBanned,
    };
  }

  AppUser copyWith({
    String? email,
    String? displayName,
    String? photoUrl,
    DateTime? lastLogin,
    int? totalPoints,
    List<String>? badges,
    int? reportsSubmitted,
    int? reportsResolved,
    bool? isAnonymous,
    bool? isBanned,
  }) {
    return AppUser(
      id: id,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
      createdAt: createdAt,
      lastLogin: lastLogin ?? this.lastLogin,
      totalPoints: totalPoints ?? this.totalPoints,
      badges: badges ?? this.badges,
      reportsSubmitted: reportsSubmitted ?? this.reportsSubmitted,
      reportsResolved: reportsResolved ?? this.reportsResolved,
      isAnonymous: isAnonymous ?? this.isAnonymous,
      isBanned: isBanned ?? this.isBanned,
    );
  }

  bool get canRedeemReward => totalPoints >= 100;
  
  double get progressToNextReward {
    if (totalPoints >= 100) return 1.0;
    return totalPoints / 100.0;
  }
}