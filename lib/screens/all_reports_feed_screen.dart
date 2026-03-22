import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/report.dart';
import '../utils/constants.dart';
import '../utils/theme.dart';
import 'report_detail_screen.dart';

class AllReportsFeedScreen extends StatefulWidget {
  const AllReportsFeedScreen({super.key});

  @override
  State<AllReportsFeedScreen> createState() => _AllReportsFeedScreenState();
}

class _AllReportsFeedScreenState extends State<AllReportsFeedScreen> {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background gradient (matching login/auth screen - dark purple)
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF1E1B4B), // Dark purple
                  Color(0xFF312E81), // Medium purple
                  Color(0xFF1E3A8A), // Blue-indigo
                ],
                stops: [0.0, 0.5, 1.0],
              ),
            ),
          ),
          // Main content
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppTheme.spacingLG),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),
                  const SizedBox(height: AppTheme.spacingLG),
                  Expanded(child: _buildReportsList()),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Community Reports 📋',
              style: AppTheme.bodyText.copyWith(
                fontSize: 16,
                color: Colors.white70,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'CivicVoice Feed',
              style: AppTheme.bodyText.copyWith(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
        const Spacer(),
        IconButton(
          tooltip: 'Refresh feed',
          onPressed: () => setState(() {}),
          icon: const Icon(Icons.refresh, color: Colors.white),
        ),
      ],
    );
  }

  Widget _buildReportsList() {
    return StreamBuilder<List<Report>>(
      stream: Supabase.instance.client
          .from('reports')
          .stream(primaryKey: ['id'])
          .order('created_at', ascending: false)
          .limit(50)
          .map((rows) {
            final reports = <Report>[];
            for (final row in rows) {
              try {
                reports.add(Report.fromMap(Map<String, dynamic>.from(row)));
              } catch (e) {
                if (kDebugMode) {
                  print('⚠️ Skipping invalid feed row: $e');
                }
              }
            }
            return reports;
          }),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
            ),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 64,
                  color: AppTheme.textSecondary,
                ),
                const SizedBox(height: 16),
                Text(
                  'Error loading reports: ${snapshot.error}',
                  style: AppTheme.bodyText.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => setState(() {}),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTheme.radiusSmall),
                    ),
                  ),
                  child: const Text(
                    'Retry',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          );
        }

        final reports = snapshot.data ?? [];

        if (reports.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.inbox_outlined,
                  size: 64,
                  color: AppTheme.textSecondary,
                ),
                const SizedBox(height: 16),
                Text(
                  'No reports found',
                  style: AppTheme.bodyText.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Be the first to report a civic issue!',
                  style: AppTheme.bodyText.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            setState(() {}); // Trigger rebuild to refresh stream
          },
          color: AppTheme.primaryColor,
          child: ListView.builder(
            padding: const EdgeInsets.only(bottom: 120),
            itemCount: reports.length,
            itemBuilder: (context, index) {
              final report = reports[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: AppTheme.spacingMD),
                child: _buildFeedCard(report),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildFeedCard(Report report) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(30),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  ReportDetailScreen(report: report, reportId: report.id),
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.12),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildReportImage(report),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          report.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF342B78),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          report.address.isEmpty
                              ? 'Location unavailable'
                              : report.address,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            height: 1.35,
                            color: Color(0xFF5F5A8A),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          report.description,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            height: 1.45,
                            color: Color(0xFF4C4874),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _buildReporterText(report),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF6B6795),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _buildTag(
                                icon: report.category.icon,
                                label: _shortCategoryLabel(report.category),
                                color: _categoryColor(report.category),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _buildTag(
                                icon: Icons.account_balance,
                                label: _departmentLabel(report.category),
                                color: const Color(0xFF2A3B8F),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _buildProgressTimeline(report.status),
            ],
          ),
        ),
      ),
    );
  }

  String _buildReporterText(Report report) {
    if (report.isAnonymous) {
      return 'Posted by Anonymous';
    }

    final normalizedName = _normalizedReporterName(report);
    if (report.userEmail.trim().isNotEmpty) {
      return 'Posted by $normalizedName • ${report.userEmail.trim()}';
    }

    return 'Posted by $normalizedName';
  }

  String _normalizedReporterName(Report report) {
    final name = report.userName.trim();
    final lower = name.toLowerCase();
    if (name.isNotEmpty && lower != 'anonymous' && lower != 'anonymous user') {
      return name;
    }

    final email = report.userEmail.trim();
    if (email.contains('@')) {
      final prefix = email.split('@').first.trim();
      if (prefix.isNotEmpty) {
        return prefix;
      }
    }

    return 'Citizen';
  }

  Widget _buildReportImage(Report report) {
    final imageUrl = report.imageUrls.isNotEmpty ? report.imageUrls.first : '';
    final isLocalFile =
        imageUrl.startsWith('file://') ||
        imageUrl.startsWith('/') ||
        (imageUrl.length > 2 && imageUrl[1] == ':');

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(
        width: 124,
        height: 124,
        child: imageUrl.isEmpty
            ? Container(
                color: const Color(0xFFE8E7F5),
                child: Icon(
                  report.category.icon,
                  size: 34,
                  color: const Color(0xFF6A63B8),
                ),
              )
            : isLocalFile
            ? kIsWeb
                  ? Container(
                      color: const Color(0xFFE8E7F5),
                      child: Icon(
                        report.category.icon,
                        size: 34,
                        color: const Color(0xFF6A63B8),
                      ),
                    )
                  : Image.file(
                      File(imageUrl.replaceFirst('file://', '')),
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: const Color(0xFFE8E7F5),
                        child: Icon(
                          report.category.icon,
                          size: 34,
                          color: const Color(0xFF6A63B8),
                        ),
                      ),
                    )
            : CachedNetworkImage(
                imageUrl: imageUrl,
                fit: BoxFit.cover,
                errorWidget: (context, url, error) => Container(
                  color: const Color(0xFFE8E7F5),
                  child: Icon(
                    report.category.icon,
                    size: 34,
                    color: const Color(0xFF6A63B8),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildTag({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProgressTimeline(ReportStatus status) {
    final currentStep = _currentStep(status);

    return Row(
      children: [
        _buildStep(
          title: status == ReportStatus.rejected
              ? 'Rejected'
              : (status == ReportStatus.submitted ? 'Pending' : 'Accepted'),
          color: status == ReportStatus.rejected
              ? const Color(0xFFD53E6A)
              : const Color(0xFFEF4E96),
          icon: status == ReportStatus.rejected
              ? Icons.cancel
              : (status == ReportStatus.submitted
                    ? Icons.schedule
                    : Icons.check_circle),
          active: true,
        ),
        _buildConnector(active: currentStep >= 2),
        _buildStep(
          title: 'Initiated',
          color: const Color(0xFF3EA55F),
          icon: Icons.check_circle,
          active: currentStep >= 2,
        ),
        _buildConnector(active: currentStep >= 3),
        _buildStep(
          title: 'Processing',
          color: const Color(0xFFDFAB12),
          icon: currentStep >= 3
              ? Icons.check_circle
              : Icons.radio_button_unchecked,
          active: currentStep >= 3,
        ),
        _buildConnector(active: currentStep >= 4),
        _buildStep(
          title: 'Work Finished',
          color: const Color(0xFF5F73E6),
          icon: Icons.check_circle,
          active: currentStep >= 4,
        ),
      ],
    );
  }

  Widget _buildStep({
    required String title,
    required Color color,
    required IconData icon,
    required bool active,
  }) {
    final displayColor = active ? color : const Color(0xFFB5AEDB);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 20, color: displayColor),
        const SizedBox(width: 4),
        Text(
          title,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: displayColor,
          ),
        ),
      ],
    );
  }

  Widget _buildConnector({required bool active}) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 6),
        height: 3,
        decoration: BoxDecoration(
          color: active ? const Color(0xFF7AA35A) : const Color(0xFFD0C9ED),
          borderRadius: BorderRadius.circular(3),
        ),
      ),
    );
  }

  int _currentStep(ReportStatus status) {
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
        return 1;
    }
  }

  String _shortCategoryLabel(ReportCategory category) {
    switch (category) {
      case ReportCategory.water:
        return 'Water Issue';
      case ReportCategory.utilities:
        return 'Streetlight Issue';
      case ReportCategory.sanitation:
        return 'Garbage Issue';
      case ReportCategory.traffic:
        return 'Road Issue';
      case ReportCategory.infrastructure:
        return 'Infrastructure';
      case ReportCategory.environment:
        return 'Environment';
      case ReportCategory.security:
        return 'Safety Issue';
      case ReportCategory.publicSpaces:
        return 'Public Space';
      case ReportCategory.transport:
        return 'Transport';
      case ReportCategory.roadProblems:
        return 'Road Problem';
      case ReportCategory.other:
        return 'Other Issue';
    }
  }

  String _departmentLabel(ReportCategory category) {
    switch (category) {
      case ReportCategory.water:
        return 'Water Supply & Sewerage Department';
      case ReportCategory.utilities:
        return 'Electricity Department';
      case ReportCategory.sanitation:
        return 'Sanitation & Waste Management Department';
      case ReportCategory.traffic:
        return 'Traffic Department';
      case ReportCategory.infrastructure:
        return 'Public Works Department (PWD)';
      case ReportCategory.environment:
        return 'Environment & Parks Department';
      case ReportCategory.security:
        return 'Law & Order (Police) Department';
      case ReportCategory.publicSpaces:
        return 'Environment & Parks Department';
      case ReportCategory.transport:
        return 'Traffic Department';
      case ReportCategory.roadProblems:
        return 'Public Works Department (PWD)';
      case ReportCategory.other:
        return 'Public Health Department';
    }
  }

  Color _categoryColor(ReportCategory category) {
    switch (category) {
      case ReportCategory.water:
        return const Color(0xFF355CF5);
      case ReportCategory.utilities:
        return const Color(0xFF835E09);
      case ReportCategory.sanitation:
        return const Color(0xFF5666DB);
      case ReportCategory.traffic:
        return const Color(0xFF4B7D1D);
      case ReportCategory.infrastructure:
        return const Color(0xFF4D56D5);
      case ReportCategory.environment:
        return const Color(0xFF2E8B57);
      case ReportCategory.security:
        return const Color(0xFFB04747);
      case ReportCategory.publicSpaces:
        return const Color(0xFF4A9B5F);
      case ReportCategory.transport:
        return const Color(0xFF375A9E);
      case ReportCategory.roadProblems:
        return const Color(0xFF8B7355);
      case ReportCategory.other:
        return const Color(0xFF6B66A3);
    }
  }
}
