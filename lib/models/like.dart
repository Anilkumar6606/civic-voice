class Like {
  final String id;
  final String reportId;
  final String userId;
  final DateTime createdAt;

  Like({
    required this.id,
    required this.reportId,
    required this.userId,
    required this.createdAt,
  });

  factory Like.fromMap(Map<String, dynamic> map) {
    return Like(
      id: map['id'] ?? '',
      reportId: map['report_id'] ?? '',
      userId: map['user_id'] ?? '',
      createdAt: DateTime.parse(map['created_at'] ?? DateTime.now().toIso8601String()),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'report_id': reportId,
      'user_id': userId,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

class LikeCount {
  final String reportId;
  final int count;
  final bool isLikedByUser;

  LikeCount({
    required this.reportId,
    required this.count,
    required this.isLikedByUser,
  });

  factory LikeCount.fromMap(Map<String, dynamic> map, {bool isLikedByUser = false}) {
    return LikeCount(
      reportId: map['report_id'] ?? '',
      count: map['count'] ?? 0,
      isLikedByUser: isLikedByUser,
    );
  }
}