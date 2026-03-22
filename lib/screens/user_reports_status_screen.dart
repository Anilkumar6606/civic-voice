import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/report.dart';
import '../services/supabase_service.dart';
import '../utils/constants.dart';

class UserReportsStatusScreen extends StatelessWidget {
  const UserReportsStatusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('My Reports')),
        body: const Center(child: Text('Please login to view your reports.')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('My Reports'), centerTitle: true),
      body: StreamBuilder<List<Report>>(
        stream: SupabaseService.getUserReports(user.id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Failed to load reports: ${snapshot.error}'),
            );
          }

          final reports = snapshot.data ?? [];

          if (reports.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.description_outlined,
                    size: 72,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'No reports yet',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                  ),
                  SizedBox(height: 8),
                  Text('Your submitted reports will appear here.'),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: reports.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final report = reports[index];
              final statusView = _statusView(report.status);

              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.06),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            report.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: statusView.color.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            statusView.label,
                            style: TextStyle(
                              color: statusView.color,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      report.address.isEmpty
                          ? 'Location unavailable'
                          : report.address,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.black54),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _formatDateTime(report.createdAt),
                      style: const TextStyle(
                        color: Colors.black45,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      report.description,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.black87,
                        height: 1.35,
                      ),
                    ),
                    if (report.imageUrls.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: SizedBox(
                          height: 120,
                          width: double.infinity,
                          child: _buildReportImage(report.imageUrls.first),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    _buildLifecycleBar(report.status),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildLifecycleBar(ReportStatus status) {
    final step = switch (status) {
      ReportStatus.submitted => 1,
      ReportStatus.underReview => 2,
      ReportStatus.inProgress => 3,
      ReportStatus.resolved => 4,
      ReportStatus.rejected => 1,
    };

    return Row(
      children: [
        _dot(
          step >= 1,
          status == ReportStatus.submitted ? 'Pending' : 'Accepted',
        ),
        _line(step >= 2),
        _dot(step >= 2, 'Initiated'),
        _line(step >= 3),
        _dot(step >= 3, 'Processing'),
        _line(step >= 4),
        _dot(step >= 4, 'Finished'),
      ],
    );
  }

  Widget _dot(bool active, String label) {
    final color = active ? const Color(0xFF3EA55F) : const Color(0xFFBEBCCF);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.check_circle, size: 16, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _line(bool active) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 6),
        height: 2,
        color: active ? const Color(0xFF7AA35A) : const Color(0xFFD8D4EB),
      ),
    );
  }

  _StatusView _statusView(ReportStatus status) {
    switch (status) {
      case ReportStatus.submitted:
        return _StatusView('Waiting for Acceptance', const Color(0xFFE0AE17));
      case ReportStatus.underReview:
        return _StatusView('Initiated', const Color(0xFF3EA55F));
      case ReportStatus.inProgress:
        return _StatusView('Processing', const Color(0xFFE0AE17));
      case ReportStatus.resolved:
        return _StatusView('Work Finished', const Color(0xFF4A6CF0));
      case ReportStatus.rejected:
        return _StatusView('Rejected', Colors.red);
    }
  }

  String _formatDateTime(DateTime dateTime) {
    final local = dateTime.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final year = local.year;
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/$year  $hour:$minute';
  }

  Widget _buildReportImage(String imageUrl) {
    final isLocalFile =
        imageUrl.startsWith('file://') ||
        imageUrl.startsWith('/') ||
        (imageUrl.length > 2 && imageUrl[1] == ':');

    if (imageUrl.isEmpty) {
      return Container(
        color: const Color(0xFFEDEAF7),
        child: const Icon(Icons.broken_image),
      );
    }

    if (isLocalFile) {
      if (kIsWeb) {
        return Container(
          color: const Color(0xFFEDEAF7),
          child: const Icon(Icons.image),
        );
      }
      return Image.file(
        File(imageUrl.replaceFirst('file://', '')),
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          color: const Color(0xFFEDEAF7),
          child: const Icon(Icons.broken_image),
        ),
      );
    }

    return CachedNetworkImage(
      imageUrl: imageUrl,
      fit: BoxFit.cover,
      errorWidget: (context, url, error) => Container(
        color: const Color(0xFFEDEAF7),
        child: const Icon(Icons.broken_image),
      ),
    );
  }
}

class _StatusView {
  final String label;
  final Color color;
  _StatusView(this.label, this.color);
}
