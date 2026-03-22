import 'package:share_plus/share_plus.dart';
import '../models/report.dart';
import '../utils/constants.dart';

class ShareService {
  /// Share a report with other apps
  static Future<void> shareReport(Report report) async {
    try {
      final String shareText = _buildShareText(report);
      
      await Share.share(
        shareText,
        subject: 'Civic Report: ${report.title}',
      );
    } catch (e) {
      print('Error sharing report: $e');
      rethrow;
    }
  }

  /// Share a report with image attachments
  static Future<void> shareReportWithImage(Report report) async {
    try {
      final String shareText = _buildShareText(report);
      
      if (report.imageUrls.isNotEmpty) {
        await Share.share(
          shareText,
          subject: 'Civic Report: ${report.title}',
        );
      } else {
        await shareReport(report);
      }
    } catch (e) {
      print('Error sharing report with image: $e');
      rethrow;
    }
  }

  /// Build formatted share text for a report
  static String _buildShareText(Report report) {
    final StringBuffer buffer = StringBuffer();
    
    buffer.writeln('🏛️ Civic Report: ${report.title}');
    buffer.writeln();
    buffer.writeln('📍 Location: ${report.location}');
    buffer.writeln('📊 Status: ${_getStatusEmoji(report.status)} ${report.status.displayName}');
    buffer.writeln('📅 Reported: ${_formatDate(report.createdAt)}');
    buffer.writeln();
    buffer.writeln('📝 Description:');
    buffer.writeln(report.description);
    buffer.writeln();
    buffer.writeln('💡 Help make your community better!');
    buffer.writeln('📱 Download CivicVoice: https://civicvoice.app');
    
    return buffer.toString();
  }

  /// Get appropriate emoji for report status
  static String _getStatusEmoji(ReportStatus status) {
    switch (status) {
      case ReportStatus.submitted:
        return '📋';
      case ReportStatus.underReview:
        return '⏳';
      case ReportStatus.inProgress:
        return '🔄';
      case ReportStatus.resolved:
        return '✅';
      case ReportStatus.rejected:
        return '❌';
    }
  }

  /// Format date for sharing
  static String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  /// Share app invitation
  static Future<void> shareAppInvitation() async {
    try {
      const String shareText = '''
🏛️ Join CivicVoice - Your Voice for Change!

Report civic issues, track their progress, and make your community better.

📱 Download CivicVoice today:
🔗 https://civicvoice.app

Together, we can build stronger communities! 🤝
''';

      await Share.share(
        shareText,
        subject: 'Join CivicVoice - Make Your Voice Heard!',
      );
    } catch (e) {
      print('Error sharing app invitation: $e');
      rethrow;
    }
  }
}