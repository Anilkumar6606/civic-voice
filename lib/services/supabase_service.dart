// Supabase Service for real-time civic reporting platform
// This service handles all database operations with Supabase and real-time broadcasting

import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/report.dart';
import '../models/comment.dart';
import '../utils/constants.dart';
import 'realtime_service.dart';

class SupabaseService {
  static SupabaseClient get _supabase {
    try {
      return Supabase.instance.client;
    } catch (e) {
      throw Exception(
        'Supabase not initialized. Make sure to call Supabase.initialize() in main(). Error: $e',
      );
    }
  }

  // Upload image to Supabase Storage - supports both File and Uint8List
  static Future<String> uploadImage(dynamic imageData, String path) async {
    try {
      final String fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
      final String filePath = '$path/$fileName';

      if (imageData is Uint8List) {
        await _supabase.storage
            .from('report-images')
            .uploadBinary(filePath, imageData);
      } else if (imageData is File) {
        await _supabase.storage
            .from('report-images')
            .upload(filePath, imageData);
      } else {
        throw ArgumentError('imageData must be File or Uint8List');
      }

      final String publicUrl = _supabase.storage
          .from('report-images')
          .getPublicUrl(filePath);

      return publicUrl;
    } catch (e) {
      throw Exception('Failed to upload image to Supabase Storage: $e');
    }
  }

  // Upload multiple images
  static Future<List<String>> uploadImages(
    List<dynamic> imageFiles,
    String basePath,
  ) async {
    final List<String> urls = [];

    for (int i = 0; i < imageFiles.length; i++) {
      final url = await uploadImage(imageFiles[i], '$basePath/image_$i');
      urls.add(url);
    }

    return urls;
  }

  // Create a new report with real-time broadcasting
  static Future<String> createReport(
    Report report,
    List<XFile> imageFiles,
  ) async {
    try {
      await _ensureReportUserRow(report);

      // Upload images to Supabase Storage
      List<String> imageUrls = [];
      if (imageFiles.isNotEmpty) {
        for (int i = 0; i < imageFiles.length; i++) {
          try {
            final imageData = await imageFiles[i].readAsBytes();
            final url = await uploadImage(
              imageData,
              'reports/${report.userId}',
            );
            imageUrls.add(url);
          } catch (e) {
            if (kDebugMode) {
              print('⚠️ Image upload skipped for report ${report.userId}: $e');
            }
          }
        }

        if (kDebugMode && imageUrls.isEmpty) {
          print(
            '⚠️ Report will be submitted without image URLs. Configure Supabase bucket "report-images" to enable cloud image uploads.',
          );
        }

        if (imageUrls.isEmpty) {
          throw Exception(
            'Image upload failed. Please try again after confirming report-images bucket setup.',
          );
        }
      }

      final insertCandidates = _buildReportInsertCandidates(report, imageUrls);

      Map<String, dynamic>? response;
      Object? lastInsertError;
      for (final reportData in insertCandidates) {
        try {
          response = await _insertReportWithAdaptiveColumns(reportData);
          break;
        } catch (e) {
          lastInsertError = e;
          if (kDebugMode) {
            print('⚠️ Insert variant failed, trying next: $e');
          }
        }
      }

      if (response == null) {
        throw Exception('Report insert failed: $lastInsertError');
      }

      // Create Report object from response
      final newReport = Report.fromMap(response);

      await _createSubmissionNotifications(newReport);

      // 🚀 REAL-TIME BROADCASTING: Instantly broadcast to all users and departments
      await RealtimeService.broadcastNewReport(newReport);

      return newReport.id;
    } catch (e) {
      throw Exception('Failed to create report in Supabase: $e');
    }
  }

  static Future<void> _ensureReportUserRow(Report report) async {
    final currentUser = _supabase.auth.currentUser;
    if (currentUser == null) {
      return;
    }

    // Only self-heal for the authenticated user to satisfy typical RLS policies.
    if (currentUser.id != report.userId) {
      return;
    }

    Future<bool> hasUsersRow() async {
      final row = await _supabase
          .from('users')
          .select('id')
          .eq('id', currentUser.id)
          .maybeSingle();
      return row != null;
    }

    try {
      if (await hasUsersRow()) {
        return;
      }

      final displayName =
          (report.userName.isNotEmpty &&
              report.userName.toLowerCase() != 'anonymous')
          ? report.userName
          : ((currentUser.userMetadata?['display_name'] as String?) ??
                (currentUser.userMetadata?['full_name'] as String?) ??
                'Citizen');
      final resolvedEmail = (currentUser.email ?? '').trim().isNotEmpty
          ? currentUser.email!.trim()
          : '${currentUser.id}@no-email.local';

      final nowIso = DateTime.now().toIso8601String();
      final payloads = <Map<String, dynamic>>[
        {
          'id': currentUser.id,
          'email': resolvedEmail,
          'display_name': displayName,
          'role': 'user',
          'created_at': nowIso,
          'updated_at': nowIso,
        },
        {
          'id': currentUser.id,
          'email': resolvedEmail,
          'full_name': displayName,
          'role': 'user',
          'created_at': nowIso,
          'updated_at': nowIso,
        },
        {
          'id': currentUser.id,
          'email': resolvedEmail,
          'name': displayName,
          'role': 'user',
          'created_at': nowIso,
          'updated_at': nowIso,
        },
        {
          'id': currentUser.id,
          'email': resolvedEmail,
          'display_name': displayName,
        },
        {'id': currentUser.id, 'email': resolvedEmail},
      ];

      Object? lastError;
      for (final payload in payloads) {
        try {
          await _supabase.from('users').upsert(payload, onConflict: 'id');
          if (await hasUsersRow()) {
            if (kDebugMode) {
              print('✅ Auto-created missing users row for ${currentUser.id}');
            }
            return;
          }
        } catch (e) {
          lastError = e;
        }
      }

      if (!await hasUsersRow()) {
        throw Exception(
          'Missing public.users row for current auth account. Run fix_missing_users_rows.sql in Supabase SQL Editor. Last error: $lastError',
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ Unable to auto-create users row: $e');
      }
      rethrow;
    }
  }

  static List<Map<String, dynamic>> _buildReportInsertCandidates(
    Report report,
    List<String> imageUrls,
  ) {
    final nowIso = DateTime.now().toIso8601String();
    final selectedDepartment = report.assignedTo?.trim();
    final department =
        (selectedDepartment != null && selectedDepartment.isNotEmpty)
        ? selectedDepartment
        : _mapDepartmentFromCategory(report.category);

    final base = <String, dynamic>{
      'user_id': report.userId,
      'title': report.title,
      'description': report.description,
      'category': report.category.name,
      'priority': _priorityForDb(report.priority),
      'status': _statusForDb(report.status),
      'department': department,
      'assigned_department': department,
      'assigned_to': department,
      'created_at': nowIso,
      'updated_at': nowIso,
    };

    final identityBase = <String, dynamic>{
      ...base,
      'is_anonymous': report.isAnonymous,
    };
    if (report.userName.isNotEmpty) identityBase['user_name'] = report.userName;
    if (report.userEmail.isNotEmpty)
      identityBase['user_email'] = report.userEmail;
    if (report.address.isNotEmpty) identityBase['address'] = report.address;
    if (imageUrls.isNotEmpty) identityBase['image_urls'] = imageUrls;

    final noEmailBase = <String, dynamic>{...identityBase}
      ..remove('user_email');
    final legacyBase = <String, dynamic>{...noEmailBase}
      ..remove('is_anonymous');

    final withJsonLocation = <String, dynamic>{
      ...identityBase,
      'location': report.location?.toMap(),
    };

    final withJsonLocationNoEmail = <String, dynamic>{
      ...noEmailBase,
      'location': report.location?.toMap(),
    };

    final withJsonLocationLegacy = <String, dynamic>{
      ...legacyBase,
      'location': report.location?.toMap(),
    };

    final withLatLng = <String, dynamic>{
      ...identityBase,
      'latitude': report.location?.latitude,
      'longitude': report.location?.longitude,
      'votes_count': 0,
      'views_count': 0,
    };

    final withLatLngNoEmail = <String, dynamic>{
      ...noEmailBase,
      'latitude': report.location?.latitude,
      'longitude': report.location?.longitude,
      'votes_count': 0,
      'views_count': 0,
    };

    final withLatLngLegacy = <String, dynamic>{
      ...legacyBase,
      'latitude': report.location?.latitude,
      'longitude': report.location?.longitude,
      'votes_count': 0,
      'views_count': 0,
    };

    final minimal = <String, dynamic>{
      'user_id': report.userId,
      'title': report.title,
      'description': report.description,
      'category': report.category.name,
      'priority': _priorityForDb(report.priority),
      'status': _statusForDb(report.status),
      'created_at': nowIso,
      'updated_at': nowIso,
      'is_anonymous': report.isAnonymous,
    };

    if (report.userName.isNotEmpty) minimal['user_name'] = report.userName;
    if (report.userEmail.isNotEmpty) minimal['user_email'] = report.userEmail;
    if (report.address.isNotEmpty) minimal['address'] = report.address;
    if (imageUrls.isNotEmpty) minimal['image_urls'] = imageUrls;

    final minimalNoEmail = <String, dynamic>{...minimal}..remove('user_email');
    final minimalLegacy = <String, dynamic>{...minimalNoEmail}
      ..remove('is_anonymous');

    return [
      withJsonLocation,
      withJsonLocationNoEmail,
      withJsonLocationLegacy,
      withLatLng,
      withLatLngNoEmail,
      withLatLngLegacy,
      minimal,
      minimalNoEmail,
      minimalLegacy,
    ];
  }

  static Future<Map<String, dynamic>> _insertReportWithAdaptiveColumns(
    Map<String, dynamic> initialPayload,
  ) async {
    final payload = Map<String, dynamic>.from(initialPayload);
    Object? lastError;

    for (int i = 0; i < 20; i++) {
      try {
        final inserted = await _supabase
            .from('reports')
            .insert(payload)
            .select()
            .single();
        return Map<String, dynamic>.from(inserted);
      } catch (e) {
        lastError = e;
        final missingColumn = _extractMissingColumnName(e);

        if (missingColumn != null && payload.containsKey(missingColumn)) {
          payload.remove(missingColumn);
          if (kDebugMode) {
            print(
              '⚠️ Column "$missingColumn" not in reports schema. Retrying without it.',
            );
          }
          continue;
        }

        rethrow;
      }
    }

    throw Exception('Report insert failed after adaptive retries: $lastError');
  }

  static String? _extractMissingColumnName(Object error) {
    final text = error.toString();
    final match = RegExp(
      r"Could not find the '([^']+)' column",
    ).firstMatch(text);
    return match?.group(1);
  }

  static String _statusForDb(ReportStatus status) {
    switch (status) {
      case ReportStatus.submitted:
        return 'pending';
      case ReportStatus.underReview:
        return 'under_review';
      case ReportStatus.inProgress:
        return 'in_progress';
      case ReportStatus.resolved:
        return 'resolved';
      case ReportStatus.rejected:
        return 'rejected';
    }
  }

  static String _priorityForDb(Priority priority) {
    switch (priority) {
      case Priority.low:
        return 'low';
      case Priority.medium:
        return 'medium';
      case Priority.high:
        return 'high';
      case Priority.urgent:
      case Priority.emergency:
        return 'critical';
    }
  }

  // Update report with real-time broadcasting
  static Future<void> updateReport(Report report) async {
    try {
      print('📝 Updating report ${report.id} with status: ${report.status}');

      // Update in Supabase database
      await _supabase
          .from('reports')
          .update({
            'status': report.status.toString(),
            'updates': report.updates.map((u) => u.toMap()).toList(),
            'resolution_image_urls': report.resolutionImageUrls,
            'is_resolved': report.isResolved,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', report.id);

      print('✅ Database updated for report ${report.id}');

      // 🚀 REAL-TIME BROADCASTING: Instantly broadcast status updates to all users
      await RealtimeService.broadcastReportUpdate(report);

      await _createStatusUpdateNotification(report);

      print('🔔 Real-time broadcast sent for report ${report.id}');
    } catch (e) {
      print('❌ Error updating report ${report.id}: $e');
      // Fallback for development - still broadcast the update
      await RealtimeService.broadcastReportUpdate(report);
      print('📢 Fallback broadcast sent for report ${report.id}');
    }
  }

  // Update report status (simplified for department admins)
  static Future<bool> updateReportStatus({
    required String reportId,
    required String userId,
    required ReportStatus newStatus,
    String? updateMessage,
    int? rewardPoints,
  }) async {
    try {
      if (kDebugMode) {
        print('📝 Updating report $reportId status to: $newStatus');
      }

      // First fetch the complete report
      final reportData = await _supabase
          .from('reports')
          .select()
          .eq('id', reportId)
          .single();

      final report = Report.fromMap(reportData);

      // Create update entry
      final update = ReportUpdate(
        id: const Uuid().v4(),
        status: newStatus,
        message:
            updateMessage ?? 'Status updated to ${_statusLabel(newStatus)}',
        timestamp: DateTime.now(),
        updatedBy: _supabase.auth.currentUser?.email ?? 'Department Admin',
      );

      // Update the report
      final updatedReport = Report(
        id: report.id,
        userId: report.userId,
        userName: report.userName,
        userEmail: report.userEmail,
        title: report.title,
        description: report.description,
        category: report.category,
        priority: report.priority,
        status: newStatus,
        imageUrls: report.imageUrls,
        location: report.location,
        address: report.address,
        createdAt: report.createdAt,
        updatedAt: DateTime.now(),
        votes: report.votes,
        viewCount: report.viewCount,
        comments: report.comments,
        updates: [...report.updates, update],
        isResolved: newStatus == ReportStatus.resolved,
      );

      // Use existing updateReport method
      await updateReport(updatedReport);

      // Award points if resolved and points specified
      if (newStatus == ReportStatus.resolved &&
          rewardPoints != null &&
          rewardPoints > 0) {
        await _awardPointsToUser(userId, rewardPoints);

        // Create notification about the reward
        try {
          await _supabase.from('notifications').insert({
            'user_id': userId,
            'title': '🎉 Reward Earned!',
            'message':
                'You earned $rewardPoints points for your resolved report: "${report.title}"',
            'type': 'reward',
            'is_read': false,
            'metadata': {'report_id': reportId, 'points': rewardPoints},
            'created_at': DateTime.now().toIso8601String(),
          });
        } catch (e) {
          if (kDebugMode) {
            print('⚠️ Failed to create reward notification: $e');
          }
        }

        if (kDebugMode) {
          print('🎁 Awarded $rewardPoints points to user $userId');
        }
      }

      if (kDebugMode) {
        print('✅ Report $reportId status updated successfully');
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error updating report status: $e');
      }
      return false;
    }
  }

  /// Award points to user
  static Future<void> _awardPointsToUser(String userId, int points) async {
    try {
      // Try to get current points
      final response = await _supabase
          .from('profiles')
          .select('reward_points')
          .eq('id', userId)
          .maybeSingle();

      int currentPoints = 0;
      if (response != null && response['reward_points'] != null) {
        currentPoints = response['reward_points'] as int;
      }

      final newTotalPoints = currentPoints + points;

      // Update or insert profile with new points
      await _supabase.from('profiles').upsert({
        'id': userId,
        'reward_points': newTotalPoints,
        'updated_at': DateTime.now().toIso8601String(),
      });

      if (kDebugMode) {
        print('✅ Points updated: $currentPoints + $points = $newTotalPoints');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error awarding points: $e');
      }
      rethrow;
    }
  }

  // Get reports stream with real-time updates
  static Stream<List<Report>> getReports({
    ReportCategory? category,
    ReportStatus? status,
    int limit = 20,
  }) async* {
    try {
      // Build query
      var query = _supabase.from('reports').select();

      if (category != null) {
        query = query.eq('category', category.toString());
      }

      if (status != null) {
        query = query.eq('status', status.toString());
      }

      // Get initial data
      final response = await query
          .order('created_at', ascending: false)
          .limit(limit);
      final reports = _safeParseReports(response);

      print('📊 Initial reports loaded: ${reports.length}');
      yield reports;

      // Set up real-time subscription for updates
      final subscription = _supabase
          .from('reports')
          .stream(primaryKey: ['id'])
          .order('created_at', ascending: false)
          .limit(limit);

      await for (final data in subscription) {
        var updatedReports = _safeParseReports(data);

        // Apply filters to the real-time data since Supabase stream doesn't support .eq()
        if (category != null) {
          updatedReports = updatedReports
              .where((r) => r.category == category)
              .toList();
        }

        if (status != null) {
          updatedReports = updatedReports
              .where((r) => r.status == status)
              .toList();
        }

        print('📊 Real-time reports update: ${updatedReports.length} reports');
        yield updatedReports;
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error in getReports: $e');
        print('❌ Supabase reports stream failed');
      }
      throw Exception('Unable to load reports from Supabase: $e');
    }
  }

  static List<Report> _safeParseReports(List<dynamic> rows) {
    final parsed = <Report>[];

    for (final row in rows) {
      try {
        parsed.add(Report.fromMap(Map<String, dynamic>.from(row as Map)));
      } catch (e) {
        if (kDebugMode) {
          print('⚠️ Skipping malformed report row: $e');
        }
      }
    }

    return parsed;
  }

  // Get single report (non-streaming)
  static Future<Report?> getReportById(String reportId) async {
    try {
      final response = await _supabase
          .from('reports')
          .select()
          .eq('id', reportId)
          .single();

      return Report.fromMap(response);
    } catch (e) {
      print('Error fetching report by ID: $e');
      return null;
    }
  }

  // Get single report with real-time updates
  static Stream<Report?> getReport(String reportId) async* {
    try {
      // Get initial data from Supabase
      final response = await _supabase
          .from('reports')
          .select()
          .eq('id', reportId)
          .single();

      final report = Report.fromMap(response);
      yield report;

      // Listen to real-time updates for this specific report
      await for (final updatedReport in RealtimeService.reportUpdateStream) {
        if (updatedReport.id == reportId) {
          yield updatedReport;
        }
      }
    } catch (e) {
      yield null;

      // Still listen to real-time updates
      await for (final updatedReport in RealtimeService.reportUpdateStream) {
        if (updatedReport.id == reportId) {
          yield updatedReport;
        }
      }
    }
  }

  // Add comment with real-time broadcasting
  static Future<String> addComment(Comment comment) async {
    try {
      final commentData = {
        'report_id': comment.reportId,
        'user_id': comment.userId,
        'user_name': comment.userName,
        'content': comment.content,
        'created_at': DateTime.now().toIso8601String(),
      };

      final response = await _supabase
          .from('comments')
          .insert(commentData)
          .select()
          .single();

      final newComment = Comment.fromMap(response);

      // 🚀 REAL-TIME BROADCASTING: Instantly broadcast new comments
      await RealtimeService.broadcastNewComment(newComment);

      return newComment.id;
    } catch (e) {
      // Fallback for development
      final mockComment = Comment(
        id: 'comment_${DateTime.now().millisecondsSinceEpoch}',
        reportId: comment.reportId,
        userId: comment.userId,
        userName: comment.userName,
        content: comment.content,
        createdAt: DateTime.now(),
        likedBy: const [],
      );

      await RealtimeService.broadcastNewComment(mockComment);
      return mockComment.id;
    }
  }

  // Get comments stream with real-time updates
  static Stream<List<Comment>> getReportComments(String reportId) async* {
    try {
      // Get initial comments from Supabase
      final response = await _supabase
          .from('comments')
          .select()
          .eq('report_id', reportId)
          .order('created_at', ascending: true);

      final comments = response.map((data) => Comment.fromMap(data)).toList();
      yield comments;

      // Listen to real-time new comments
      await for (final newComment in RealtimeService.newCommentStream) {
        if (newComment.reportId == reportId) {
          final updatedComments = [...comments, newComment];
          yield updatedComments;
        }
      }
    } catch (e) {
      yield [];

      // Still listen to real-time updates
      await for (final newComment in RealtimeService.newCommentStream) {
        if (newComment.reportId == reportId) {
          yield [newComment];
        }
      }
    }
  }

  // Get user reports with real-time updates
  static Stream<List<Report>> getUserReports(String userId) async* {
    try {
      final response = await _supabase
          .from('reports')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      final reports = response.map((data) => Report.fromMap(data)).toList();
      yield reports;

      // Real-time stream from database (captures inserts + updates)
      final subscription = _supabase
          .from('reports')
          .stream(primaryKey: ['id'])
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      await for (final rows in subscription) {
        final fromDb = rows.map((item) => Report.fromMap(item)).toList();
        yield fromDb;
      }
    } catch (e) {
      throw Exception('Unable to load user reports from Supabase: $e');
    }
  }

  // Toggle like on report
  static Future<void> toggleReportLike(String reportId, String userId) async {
    try {
      // This would implement the like/unlike logic in Supabase
      await _supabase.rpc(
        'toggle_report_like',
        params: {'report_id': reportId, 'user_id': userId},
      );
    } catch (e) {
      print('Mock: Toggled like for report $reportId by user $userId');
    }
  }

  // Toggle like on comment
  static Future<void> toggleCommentLike(String commentId, String userId) async {
    try {
      await _supabase.rpc(
        'toggle_comment_like',
        params: {'comment_id': commentId, 'user_id': userId},
      );
    } catch (e) {
      print('Mock: Toggled like for comment $commentId by user $userId');
    }
  }

  // Get real-time dashboard statistics
  static Stream<Map<String, dynamic>> getDashboardStats() async* {
    try {
      // Get initial stats by counting rows
      final totalReportsData = await _supabase.from('reports').select('id');

      final pendingReportsData = await _supabase
          .from('reports')
          .select('id')
          .eq('status', ReportStatus.submitted.toString());

      final inProgressReportsData = await _supabase
          .from('reports')
          .select('id')
          .eq('status', ReportStatus.inProgress.toString());

      final resolvedReportsData = await _supabase
          .from('reports')
          .select('id')
          .eq('status', ReportStatus.resolved.toString());

      final stats = {
        'total_reports': totalReportsData.length,
        'pending_reports': pendingReportsData.length,
        'in_progress_reports': inProgressReportsData.length,
        'resolved_reports': resolvedReportsData.length,
        'timestamp': DateTime.now().toIso8601String(),
      };

      yield stats;

      // Listen to real-time updates
      await for (final updatedStats in RealtimeService.dashboardStatsStream) {
        yield updatedStats;
      }
    } catch (e) {
      // Fallback to real-time stream
      await for (final stats in RealtimeService.dashboardStatsStream) {
        yield stats;
      }
    }
  }

  // Initialize Supabase service
  static Future<void> initialize() async {
    try {
      // Initialize real-time subscriptions
      await RealtimeService.initialize();
      print('✅ Supabase service initialized successfully');
    } catch (e) {
      print('❌ Supabase service initialization failed: $e');
      rethrow;
    }
  }

  // Create test reports for demonstration
  static Future<void> createTestReports() async {
    try {
      final testReports = [
        {
          'user_id': 'test-user-1',
          'user_name': 'John Doe',
          'user_email': 'john@example.com',
          'title': 'Broken streetlight on Main St',
          'description':
              'The streetlight on Main St & 5th Ave has been broken for 3 days. It creates a safety hazard for pedestrians and drivers.',
          'category': 'ReportCategory.infrastructure',
          'priority': 'Priority.medium',
          'status': 'ReportStatus.submitted',
          'image_urls': [],
          'location': {'latitude': 40.7128, 'longitude': -74.0060},
          'address': 'Main St & 5th Ave',
          'created_at': DateTime.now()
              .subtract(const Duration(days: 2))
              .toIso8601String(),
          'votes': 23,
          'view_count': 45,
          'comments': [],
          'likedBy': [],
          'commentsCount': 5,
          'assignedTo': null,
          'updates': [],
          'resolutionImageUrls': null,
          'isResolved': false,
          'rejectionReason': null,
        },
        {
          'user_id': 'test-user-2',
          'user_name': 'Jane Smith',
          'user_email': 'jane@example.com',
          'title': 'Pothole on Highway 101',
          'description':
              'Large pothole causing damage to vehicles at Highway 101 Mile 15.',
          'category': 'ReportCategory.roads',
          'priority': 'Priority.high',
          'status': 'ReportStatus.inProgress',
          'image_urls': [],
          'location': {'latitude': 40.7589, 'longitude': -73.9851},
          'address': 'Highway 101 Mile 15',
          'created_at': DateTime.now()
              .subtract(const Duration(days: 1))
              .toIso8601String(),
          'votes': 45,
          'view_count': 89,
          'comments': [],
          'likedBy': [],
          'commentsCount': 12,
          'assignedTo': 'admin-1',
          'updates': [],
          'resolutionImageUrls': null,
          'isResolved': false,
          'rejectionReason': null,
        },
        {
          'user_id': 'test-user-3',
          'user_name': 'Mike Johnson',
          'user_email': 'mike@example.com',
          'title': 'Park bench vandalism',
          'description':
              'Several park benches in Central Park have been vandalized with graffiti.',
          'category': 'ReportCategory.safety',
          'priority': 'Priority.low',
          'status': 'ReportStatus.resolved',
          'image_urls': [],
          'location': {'latitude': 40.7829, 'longitude': -73.9654},
          'address': 'Central Park',
          'created_at': DateTime.now()
              .subtract(const Duration(days: 5))
              .toIso8601String(),
          'votes': 15,
          'view_count': 32,
          'comments': [],
          'likedBy': [],
          'commentsCount': 3,
          'assignedTo': 'admin-2',
          'updates': [],
          'resolutionImageUrls': [],
          'isResolved': true,
          'rejectionReason': null,
        },
        {
          'user_id': 'test-user-4',
          'user_name': 'Sarah Wilson',
          'user_email': 'sarah@example.com',
          'title': 'Water main leak',
          'description':
              'Water leak detected on Oak Street causing flooding on the sidewalk.',
          'category': 'ReportCategory.utilities',
          'priority': 'Priority.urgent',
          'status': 'ReportStatus.submitted',
          'image_urls': [],
          'location': {'latitude': 40.7505, 'longitude': -73.9934},
          'address': 'Oak Street',
          'created_at': DateTime.now()
              .subtract(const Duration(hours: 6))
              .toIso8601String(),
          'votes': 67,
          'view_count': 123,
          'comments': [],
          'likedBy': [],
          'commentsCount': 18,
          'assignedTo': null,
          'updates': [],
          'resolutionImageUrls': null,
          'isResolved': false,
          'rejectionReason': null,
        },
      ];

      for (final reportData in testReports) {
        await _supabase.from('reports').insert(reportData);
      }

      print('✅ Test reports created successfully');
    } catch (e) {
      print('❌ Error creating test reports: $e');
    }
  }

  // Cleanup
  static Future<void> dispose() async {
    await RealtimeService.dispose();
  }

  static Future<void> _createSubmissionNotifications(Report report) async {
    final department = _resolveDepartmentForNotification(report);

    try {
      await _supabase.from('notifications').insert({
        'user_id': report.userId,
        'title': 'Report submitted',
        'message':
            'Your report "${report.title}" has been submitted and directed to $department.',
        'type': 'info',
        'is_read': false,
        'metadata': {
          'report_id': report.id,
          'department': department,
          'status': report.status.toString(),
        },
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (_) {}

    try {
      final admins = await _supabase
          .from('department_admins')
          .select('user_id, department, status');

      final adminIds = (admins as List)
          .where((row) {
            final dep = (row['department'] ?? '').toString();
            final status = (row['status'] ?? '').toString().toLowerCase();
            return _sameDepartment(dep, department) && status == 'active';
          })
          .map((row) => row['user_id']?.toString())
          .whereType<String>()
          .where((id) => id.isNotEmpty)
          .toSet();

      for (final userId in adminIds) {
        await _supabase.from('notifications').insert({
          'user_id': userId,
          'title': 'New assigned report',
          'message':
              'A new report "${report.title}" was assigned to your department.',
          'type': 'warning',
          'is_read': false,
          'metadata': {
            'report_id': report.id,
            'department': department,
            'status': report.status.toString(),
          },
          'created_at': DateTime.now().toIso8601String(),
        });
      }
    } catch (_) {}
  }

  static String _resolveDepartmentForNotification(Report report) {
    final selectedDepartment = report.assignedTo?.trim();
    if (selectedDepartment != null && selectedDepartment.isNotEmpty) {
      final mapped = DepartmentExtension.fromString(selectedDepartment);
      return mapped?.displayName ?? selectedDepartment;
    }
    return _mapDepartmentFromCategory(report.category);
  }

  static bool _sameDepartment(String a, String b) {
    final normalizedA = a.trim();
    final normalizedB = b.trim();
    if (normalizedA.isEmpty || normalizedB.isEmpty) return false;

    final aMapped = DepartmentExtension.fromString(normalizedA);
    final bMapped = DepartmentExtension.fromString(normalizedB);
    if (aMapped != null && bMapped != null) {
      return aMapped == bMapped;
    }

    return normalizedA.toLowerCase() == normalizedB.toLowerCase();
  }

  static Future<void> _createStatusUpdateNotification(Report report) async {
    try {
      await _supabase.from('notifications').insert({
        'user_id': report.userId,
        'title': 'Report status updated',
        'message':
            'Your report "${report.title}" is now ${_statusLabel(report.status)}.',
        'type': 'success',
        'is_read': false,
        'metadata': {
          'report_id': report.id,
          'status': report.status.toString(),
        },
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (_) {}
  }

  static String _mapDepartmentFromCategory(ReportCategory category) {
    switch (category) {
      case ReportCategory.water:
        return 'Water Supply & Sewerage Department';
      case ReportCategory.utilities:
        return 'Electricity Department';
      case ReportCategory.sanitation:
        return 'Sanitation & Waste Management Department';
      case ReportCategory.traffic:
        return 'Traffic Department';
      case ReportCategory.environment:
        return 'Environment & Parks Department';
      case ReportCategory.security:
        return 'Law & Order (Police) Department';
      case ReportCategory.publicSpaces:
        return 'Public Works Department (PWD)';
      case ReportCategory.transport:
        return 'Traffic Department';
      case ReportCategory.roadProblems:
        return 'Public Works Department (PWD)';
      case ReportCategory.infrastructure:
      case ReportCategory.other:
        return 'Public Health Department';
    }
  }

  static String _statusLabel(ReportStatus status) {
    switch (status) {
      case ReportStatus.submitted:
        return 'Accepted';
      case ReportStatus.underReview:
        return 'Initiated';
      case ReportStatus.inProgress:
        return 'Processing';
      case ReportStatus.resolved:
        return 'Work Finished';
      case ReportStatus.rejected:
        return 'Rejected';
    }
  }
}
