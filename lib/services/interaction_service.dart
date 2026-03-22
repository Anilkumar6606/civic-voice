import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/like.dart';
import '../models/comment.dart';

class InteractionService {
  static SupabaseClient get supabase {
    try {
      return Supabase.instance.client;
    } catch (e) {
      throw Exception('Supabase not initialized. Error: $e');
    }
  }

  static SupabaseClient get _supabase =>
      supabase; // Alias for backwards compatibility

  // Stream controllers for real-time updates
  static final StreamController<Map<String, LikeCount>> _likesController =
      StreamController<Map<String, LikeCount>>.broadcast();
  static final StreamController<List<Comment>> _commentsController =
      StreamController<List<Comment>>.broadcast();

  // Stream getters
  static Stream<Map<String, LikeCount>> get likesStream =>
      _likesController.stream;
  static Stream<List<Comment>> get commentsStream => _commentsController.stream;

  // Real-time channel for interactions
  static RealtimeChannel? _interactionsChannel;

  /// Initialize real-time subscriptions
  static void initialize() {
    _setupRealtimeSubscriptions();
  }

  /// Setup real-time subscriptions for likes and comments
  static void _setupRealtimeSubscriptions() {
    try {
      _interactionsChannel = supabase.channel('interactions')
        ..onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'likes',
          callback: (payload) {
            print('🔄 Real-time likes update: ${payload.eventType}');
            _handleLikeChange(payload);
          },
        )
        ..onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'comments',
          callback: (payload) {
            print('🔄 Real-time comment update: ${payload.eventType}');
            _handleCommentChange(payload);
          },
        )
        ..subscribe();

      print('✅ Real-time interactions subscription initialized');
    } catch (e) {
      print('❌ Error setting up real-time interactions: $e');
    }
  }

  /// Handle real-time like changes
  static void _handleLikeChange(PostgresChangePayload payload) {
    // Refresh like counts for affected reports
    if (payload.newRecord != null && payload.newRecord!['report_id'] != null) {
      _refreshLikeCount(payload.newRecord!['report_id']);
    }
    if (payload.oldRecord != null && payload.oldRecord!['report_id'] != null) {
      _refreshLikeCount(payload.oldRecord!['report_id']);
    }
  }

  /// Handle real-time comment changes
  static void _handleCommentChange(PostgresChangePayload payload) {
    // Refresh comments for affected reports
    if (payload.newRecord != null && payload.newRecord!['report_id'] != null) {
      _refreshComments(payload.newRecord!['report_id']);
    }
    if (payload.oldRecord != null && payload.oldRecord!['report_id'] != null) {
      _refreshComments(payload.oldRecord!['report_id']);
    }
  }

  /// Refresh like count for a specific report
  static void _refreshLikeCount(String reportId) async {
    try {
      final likeCount = await getLikeCount(reportId);
      final currentLikes = _likesController.hasListener
          ? await likesStream.first.timeout(Duration(milliseconds: 100))
          : <String, LikeCount>{};

      currentLikes[reportId] = likeCount;
      _likesController.add(currentLikes);
    } catch (e) {
      print('Error refreshing like count: $e');
    }
  }

  /// Refresh comments for a specific report
  static void _refreshComments(String reportId) async {
    try {
      final comments = await getComments(reportId);
      _commentsController.add(comments);
    } catch (e) {
      print('Error refreshing comments: $e');
    }
  }

  /// Toggle like for a report
  static Future<bool> toggleLike(String reportId) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      // Check if user already liked this report
      final existingLike = await supabase
          .from('likes')
          .select()
          .eq('report_id', reportId)
          .eq('user_id', userId)
          .maybeSingle();

      if (existingLike != null) {
        // Unlike - remove the like
        await _supabase
            .from('likes')
            .delete()
            .eq('report_id', reportId)
            .eq('user_id', userId);
        print('👎 Report unliked: $reportId');
        return false;
      } else {
        // Like - add the like
        await _supabase.from('likes').insert({
          'report_id': reportId,
          'user_id': userId,
          'created_at': DateTime.now().toIso8601String(),
        });
        print('👍 Report liked: $reportId');
        return true;
      }
    } catch (e) {
      print('❌ Error toggling like: $e');
      throw e;
    }
  }

  /// Get like count and user's like status for a report
  static Future<LikeCount> getLikeCount(String reportId) async {
    try {
      final userId = _supabase.auth.currentUser?.id;

      // Get total like count
      final countResponse = await _supabase
          .from('likes')
          .select('id')
          .eq('report_id', reportId);

      final count = countResponse.length;

      // Check if current user liked this report
      bool isLikedByUser = false;
      if (userId != null) {
        final userLike = await _supabase
            .from('likes')
            .select()
            .eq('report_id', reportId)
            .eq('user_id', userId)
            .maybeSingle();
        isLikedByUser = userLike != null;
      }

      return LikeCount(
        reportId: reportId,
        count: count,
        isLikedByUser: isLikedByUser,
      );
    } catch (e) {
      print('❌ Error getting like count: $e');
      return LikeCount(reportId: reportId, count: 0, isLikedByUser: false);
    }
  }

  /// Add a comment to a report
  static Future<Comment> addComment(String reportId, String content) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      // Get user profile for comment
      final userProfile = await _supabase
          .from('profiles')
          .select('full_name, avatar_url')
          .eq('id', userId)
          .single();

      final commentData = {
        'report_id': reportId,
        'user_id': userId,
        'content': content,
        'created_at': DateTime.now().toIso8601String(),
      };

      final response = await _supabase
          .from('comments')
          .insert(commentData)
          .select()
          .single();

      final comment = Comment.fromMap({
        ...response,
        'user_name': userProfile['full_name'] ?? 'Anonymous',
        'user_avatar': userProfile['avatar_url'],
      });

      print('💬 Comment added: $reportId');
      return comment;
    } catch (e) {
      print('❌ Error adding comment: $e');
      throw e;
    }
  }

  /// Get comments for a report
  static Future<List<Comment>> getComments(String reportId) async {
    try {
      final response = await _supabase
          .from('comments')
          .select('''
            *,
            profiles!inner(
              full_name,
              avatar_url
            )
          ''')
          .eq('report_id', reportId)
          .order('created_at', ascending: false);

      return response.map<Comment>((data) {
        return Comment.fromMap({
          ...data,
          'user_name': data['profiles']['full_name'] ?? 'Anonymous',
          'user_avatar': data['profiles']['avatar_url'],
        });
      }).toList();
    } catch (e) {
      print('❌ Error getting comments: $e');
      return [];
    }
  }

  /// Get real-time comments stream for a specific report
  static Stream<List<Comment>> getCommentsStream(String reportId) {
    return _supabase
        .from('comments')
        .stream(primaryKey: ['id'])
        .eq('report_id', reportId)
        .order('created_at', ascending: false)
        .map(
          (data) => data.map<Comment>((item) => Comment.fromMap(item)).toList(),
        );
  }

  /// Dispose resources
  static void dispose() {
    _interactionsChannel?.unsubscribe();
    _likesController.close();
    _commentsController.close();
  }
}
