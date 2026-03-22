class Comment {
  final String id;
  final String reportId;
  final String userId;
  final String userName;
  final String? userPhotoUrl;
  final String content;
  final DateTime createdAt;
  final List<String> likedBy;
  final String? parentCommentId; // For replies

  Comment({
    required this.id,
    required this.reportId,
    required this.userId,
    required this.userName,
    this.userPhotoUrl,
    required this.content,
    required this.createdAt,
    this.likedBy = const [],
    this.parentCommentId,
  });

  factory Comment.fromMap(Map<String, dynamic> data) {
    return Comment(
      id: data['id'] ?? '',
      reportId: data['report_id'] ?? '',
      userId: data['user_id'] ?? '',
      userName: data['user_name'] ?? data['user_avatar'] ?? 'Anonymous',
      userPhotoUrl: data['user_photo_url'] ?? data['user_avatar'],
      content: data['content'] ?? '',
      createdAt: DateTime.parse(data['created_at'] ?? DateTime.now().toIso8601String()),
      likedBy: List<String>.from(data['liked_by'] ?? []),
      parentCommentId: data['parent_comment_id'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'report_id': reportId,
      'user_id': userId,
      'user_name': userName,
      'user_photo_url': userPhotoUrl,
      'content': content,
      'created_at': createdAt.toIso8601String(),
      'liked_by': likedBy,
      'parent_comment_id': parentCommentId,
    };
  }

  Comment copyWith({
    String? content,
    List<String>? likedBy,
  }) {
    return Comment(
      id: id,
      reportId: reportId,
      userId: userId,
      userName: userName,
      userPhotoUrl: userPhotoUrl,
      content: content ?? this.content,
      createdAt: createdAt,
      likedBy: likedBy ?? this.likedBy,
      parentCommentId: parentCommentId,
    );
  }

  bool isLikedBy(String userId) => likedBy.contains(userId);
  bool get isReply => parentCommentId != null;
}