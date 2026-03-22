// Supabase Service for real-time civic reporting platform
// This service handles all database operations with Supabase and real-time broadcasting

import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:io';
import 'dart:typed_data';
import '../models/report.dart';
import '../models/comment.dart';
import '../utils/constants.dart';
import 'realtime_service.dart';

class SupabaseService {
  static SupabaseClient get _supabase {
    try {
      return Supabase.instance.client;
    } catch (e) {
      throw Exception('Supabase not initialized. Error: $e');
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
      // Fallback to mock URL for development
      return 'https://picsum.photos/400/300?random=${DateTime.now().millisecondsSinceEpoch}';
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
      // Upload images to Supabase Storage
      List<String> imageUrls = [];
      if (imageFiles.isNotEmpty) {
        for (int i = 0; i < imageFiles.length; i++) {
          final imageData = await imageFiles[i].readAsBytes();
          final url = await uploadImage(imageData, 'reports/${report.userId}');
          imageUrls.add(url);
        }
      }

      // Create report data for Supabase
      final reportData = {
        'user_id': report.userId,
        'user_name': report.userName,
        'user_email': report.userEmail,
        'title': report.title,
        'description': report.description,
        'category': report.category.toString(),
        'priority': report.priority.toString(),
        'status': ReportStatus.submitted.toString(),
        'image_urls': imageUrls,
        'location': report.location?.toMap(),
        'address': report.address,
        'votes': 0,
        'view_count': 0,
        'comments_count': 0,
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      };

      // Insert into Supabase database
      final response = await _supabase
          .from('reports')
          .insert(reportData)
          .select()
          .single();

      // Create Report object from response
      final newReport = Report.fromMap(response);

      // 🚀 REAL-TIME BROADCASTING: Instantly broadcast to all users and departments
      await RealtimeService.broadcastNewReport(newReport);

      return newReport.id;
    } catch (e) {
      // Fallback to mock implementation for development
      final mockId = 'report_${DateTime.now().millisecondsSinceEpoch}';

      final mockReport = Report(
        id: mockId,
        title: report.title,
        description: report.description,
        category: report.category,
        priority: report.priority,
        status: ReportStatus.submitted,
        userId: report.userId,
        userName: report.userName,
        userEmail: report.userEmail,
        location: report.location,
        address: report.address,
        imageUrls: imageFiles.isEmpty
            ? []
            : List.generate(
                imageFiles.length,
                (index) =>
                    'https://picsum.photos/400/300?random=${DateTime.now().millisecondsSinceEpoch + index}',
              ),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        votes: 0,
        viewCount: 0,
        comments: [],
      );

      // Still broadcast even in mock mode
      await RealtimeService.broadcastNewReport(mockReport);

      return mockId;
    }
  }

  // Update report with real-time broadcasting
  static Future<void> updateReport(Report report) async {
    try {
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

      // 🚀 REAL-TIME BROADCASTING: Instantly broadcast status updates to all users
      await RealtimeService.broadcastReportUpdate(report);
    } catch (e) {
      // Fallback for development - still broadcast the update
      await RealtimeService.broadcastReportUpdate(report);
      print('Mock: Updated report ${report.id} with status ${report.status}');
    }
  }

  // Get reports stream with real-time updates
  static Stream<List<Report>> getReports({
    ReportCategory? category,
    ReportStatus? status,
    int limit = 20,
  }) async* {
    try {
      // Initial data from Supabase
      var query = _supabase.from('reports').select();

      if (category != null) {
        query = query.eq('category', category.toString());
      }

      if (status != null) {
        query = query.eq('status', status.toString());
      }

      final response = await query
          .order('created_at', ascending: false)
          .limit(limit);
      final reports = response.map((data) => Report.fromMap(data)).toList();

      yield reports;

      // Listen to real-time updates
      await for (final newReport in RealtimeService.newReportStream) {
        final updatedReports = [newReport, ...reports];
        yield updatedReports.take(limit).toList();
      }
    } catch (e) {
      // Fallback to real-time stream only
      await for (final newReport in RealtimeService.newReportStream) {
        yield [newReport];
      }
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

      // Listen to real-time updates for user reports
      await for (final updatedReport in RealtimeService.reportUpdateStream) {
        if (updatedReport.userId == userId) {
          final index = reports.indexWhere((r) => r.id == updatedReport.id);
          if (index != -1) {
            reports[index] = updatedReport;
            yield List.from(reports);
          }
        }
      }
    } catch (e) {
      yield [];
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

  // Cleanup
  static Future<void> dispose() async {
    await RealtimeService.dispose();
  }
}
