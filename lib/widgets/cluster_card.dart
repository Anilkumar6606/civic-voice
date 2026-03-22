import 'package:flutter/material.dart';
import '../models/report_cluster.dart';
import '../utils/constants.dart';
import '../utils/theme.dart';

class ClusterCard extends StatelessWidget {
  final ReportCluster cluster;
  final VoidCallback? onTap;
  final bool showFullDetails;

  const ClusterCard({
    Key? key,
    required this.cluster,
    this.onTap,
    this.showFullDetails = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 12),
              _buildTitle(),
              const SizedBox(height: 8),
              _buildDescription(),
              if (showFullDetails) ...[
                const SizedBox(height: 12),
                _buildMetrics(),
              ],
              const SizedBox(height: 12),
              _buildFooter(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        // Category icon with clustering indicator
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _getCategoryColor().withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Stack(
            children: [
              Icon(
                _getCategoryIcon(),
                color: _getCategoryColor(),
                size: 20,
              ),
              // Clustering indicator
              Positioned(
                right: -2,
                top: -2,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(
                    color: AppTheme.primaryColor,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.group,
                    color: Colors.white,
                    size: 8,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _getCategoryName(),
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                'Clustered Issue',
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
        // Reports count badge
        _buildReportsCountBadge(),
      ],
    );
  }

  Widget _buildReportsCountBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.people,
            color: Colors.white,
            size: 12,
          ),
          const SizedBox(width: 4),
          Text(
            '${cluster.reportCount}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTitle() {
    return Text(
      cluster.clusterTitle,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: Colors.black87,
      ),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _buildDescription() {
    return Text(
      cluster.clusterDescription,
      style: TextStyle(
        fontSize: 14,
        color: Colors.grey[700],
        height: 1.3,
      ),
      maxLines: showFullDetails ? null : 3,
      overflow: showFullDetails ? null : TextOverflow.ellipsis,
    );
  }

  Widget _buildMetrics() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildMetric('Reports', cluster.reportCount.toString(), Icons.description),
              _buildMetric('Similarity', '${(cluster.similarityScore * 100).toInt()}%', Icons.analytics),
              _buildMetric('Radius', '${cluster.radiusKm.toStringAsFixed(1)}km', Icons.location_on),
            ],
          ),
          if (cluster.keywords?.isNotEmpty == true) ...[
            const SizedBox(height: 8),
            _buildKeywords(),
          ],
        ],
      ),
    );
  }

  Widget _buildMetric(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(
          icon,
          size: 16,
          color: Colors.grey[600],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget _buildKeywords() {
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: cluster.keywords!.take(5).map((keyword) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            keyword,
            style: TextStyle(
              fontSize: 10,
              color: AppTheme.primaryColor,
              fontWeight: FontWeight.w500,
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildFooter() {
    return Row(
      children: [
        // Priority indicator
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: _getPriorityColor().withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _getPriorityIcon(),
                size: 12,
                color: _getPriorityColor(),
              ),
              const SizedBox(width: 4),
              Text(
                cluster.priority.toUpperCase(),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: _getPriorityColor(),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        // Status indicator
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: _getStatusColor().withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            _getStatusText(),
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: _getStatusColor(),
            ),
          ),
        ),
        const Spacer(),
        // Time indicator
        Row(
          children: [
            Icon(
              Icons.access_time,
              size: 12,
              color: Colors.grey[600],
            ),
            const SizedBox(width: 4),
            Text(
              _getTimeAgo(),
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Color _getCategoryColor() {
    switch (cluster.category) {
      case 'ReportCategory.infrastructure':
        return Colors.orange;
      case 'ReportCategory.cleanliness':
        return Colors.green;
      case 'ReportCategory.safety':
        return Colors.red;
      case 'ReportCategory.utilities':
        return Colors.blue;
      case 'ReportCategory.environment':
        return Colors.teal;
      case 'ReportCategory.transportation':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  IconData _getCategoryIcon() {
    switch (cluster.category) {
      case 'ReportCategory.infrastructure':
        return Icons.construction;
      case 'ReportCategory.cleanliness':
        return Icons.cleaning_services;
      case 'ReportCategory.safety':
        return Icons.security;
      case 'ReportCategory.utilities':
        return Icons.electrical_services;
      case 'ReportCategory.environment':
        return Icons.eco;
      case 'ReportCategory.transportation':
        return Icons.directions_bus;
      default:
        return Icons.report_problem;
    }
  }

  String _getCategoryName() {
    switch (cluster.category) {
      case 'ReportCategory.infrastructure':
        return 'Infrastructure';
      case 'ReportCategory.cleanliness':
        return 'Cleanliness';
      case 'ReportCategory.safety':
        return 'Safety';
      case 'ReportCategory.utilities':
        return 'Utilities';
      case 'ReportCategory.environment':
        return 'Environment';
      case 'ReportCategory.transportation':
        return 'Transportation';
      default:
        return 'Other';
    }
  }

  Color _getPriorityColor() {
    switch (cluster.priority.toLowerCase()) {
      case 'priority.high':
      case 'high':
        return Colors.red;
      case 'priority.medium':
      case 'medium':
        return Colors.orange;
      case 'priority.low':
      case 'low':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  IconData _getPriorityIcon() {
    switch (cluster.priority.toLowerCase()) {
      case 'priority.high':
      case 'high':
        return Icons.keyboard_double_arrow_up;
      case 'priority.medium':
      case 'medium':
        return Icons.remove;
      case 'priority.low':
      case 'low':
        return Icons.keyboard_double_arrow_down;
      default:
        return Icons.help_outline;
    }
  }

  Color _getStatusColor() {
    switch (cluster.status.toLowerCase()) {
      case 'reportstatus.resolved':
      case 'resolved':
        return Colors.green;
      case 'reportstatus.inprogress':
      case 'inprogress':
      case 'in_progress':
        return Colors.blue;
      case 'reportstatus.underreview':
      case 'underreview':
      case 'under_review':
        return Colors.orange;
      case 'reportstatus.rejected':
      case 'rejected':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _getStatusText() {
    switch (cluster.status.toLowerCase()) {
      case 'reportstatus.resolved':
      case 'resolved':
        return 'RESOLVED';
      case 'reportstatus.inprogress':
      case 'inprogress':
      case 'in_progress':
        return 'IN PROGRESS';
      case 'reportstatus.underreview':
      case 'underreview':
      case 'under_review':
        return 'UNDER REVIEW';
      case 'reportstatus.rejected':
      case 'rejected':
        return 'REJECTED';
      default:
        return 'SUBMITTED';
    }
  }

  String _getTimeAgo() {
    final now = DateTime.now();
    final difference = now.difference(cluster.updatedAt);

    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }
}

// Cluster detail screen widget
class ClusterDetailScreen extends StatelessWidget {
  final ReportCluster cluster;

  const ClusterDetailScreen({
    Key? key,
    required this.cluster,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Clustered Reports'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Cluster overview
            ClusterCard(
              cluster: cluster,
              showFullDetails: true,
            ),
            const SizedBox(height: 16),
            
            // Individual reports section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Individual Reports (${cluster.reportCount})',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  // Show placeholder for individual reports
                  // In a real implementation, you'd fetch and display actual reports
                  ...cluster.reportIds.map((reportId) {
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: AppTheme.primaryColor,
                          child: Icon(Icons.description, color: Colors.white, size: 16),
                        ),
                        title: Text('Report ${reportId.substring(0, 8)}...'),
                        subtitle: const Text('Tap to view details'),
                        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                        onTap: () {
                          // Navigate to individual report detail
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Navigate to report $reportId'),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        },
                      ),
                    );
                  }).toList(),
                ],
              ),
            ),
            
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}