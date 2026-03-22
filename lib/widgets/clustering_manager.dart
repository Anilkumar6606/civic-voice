import 'package:flutter/material.dart';
import '../models/report.dart';
import '../models/report_cluster.dart';
import '../services/clustering_service.dart';
import '../widgets/cluster_card.dart';
import '../widgets/report_card.dart';

class ClusteringManager extends StatefulWidget {
  final List<Report> reports;
  final Function(ReportCluster)? onClusterTap;
  final Function(Report)? onReportTap;
  final bool showClustersOnly;

  const ClusteringManager({
    Key? key,
    required this.reports,
    this.onClusterTap,
    this.onReportTap,
    this.showClustersOnly = false,
  }) : super(key: key);

  @override
  State<ClusteringManager> createState() => _ClusteringManagerState();
}

class _ClusteringManagerState extends State<ClusteringManager> {
  final ClusteringService _clusteringService = ClusteringService.instance;
  List<ReportCluster> _clusters = [];
  List<Report> _unclusteredReports = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initializeClustering();
  }

  @override
  void didUpdateWidget(ClusteringManager oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reports != oldWidget.reports) {
      _initializeClustering();
    }
  }

  Future<void> _initializeClustering() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Initialize clustering service
      await _clusteringService.initialize();

      // Process reports for clustering
      await _processReportsForClustering();

      // Load existing clusters
      await _loadClusters();

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to initialize clustering: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _processReportsForClustering() async {
    for (final report in widget.reports) {
      try {
        await _clusteringService.processNewReport(report);
      } catch (e) {
        debugPrint('Error processing report ${report.id} for clustering: $e');
      }
    }
  }

  Future<void> _loadClusters() async {
    try {
      final allClusters = await _clusteringService.getAllClusters();
      final clusteredReportIds = <String>{};

      // Collect all report IDs that are in clusters
      for (final cluster in allClusters) {
        clusteredReportIds.addAll(cluster.reportIds);
      }

      // Find reports that are not in any cluster
      final unclusteredReports = widget.reports
          .where((report) => !clusteredReportIds.contains(report.id))
          .toList();

      setState(() {
        _clusters = allClusters;
        _unclusteredReports = unclusteredReports;
      });
    } catch (e) {
      debugPrint('Error loading clusters: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Processing reports for clustering...'),
          ],
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 48,
              color: Colors.red[300],
            ),
            const SizedBox(height: 16),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.red[600]),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _initializeClustering,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    return _buildClusteredView();
  }

  Widget _buildClusteredView() {
    if (_clusters.isEmpty && _unclusteredReports.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.inbox,
              size: 48,
              color: Colors.grey,
            ),
            SizedBox(height: 16),
            Text(
              'No reports available',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        // Clustering statistics
        if (_clusters.isNotEmpty) _buildClusteringStats(),
        
        // Clustered reports section
        if (_clusters.isNotEmpty) ...[
          _buildSectionHeader('Clustered Issues', _clusters.length),
          ..._clusters.map((cluster) => ClusterCard(
                cluster: cluster,
                onTap: () => _handleClusterTap(cluster),
              )),
        ],

        // Individual reports section (if not showing clusters only)
        if (!widget.showClustersOnly && _unclusteredReports.isNotEmpty) ...[
          _buildSectionHeader('Individual Reports', _unclusteredReports.length),
          ..._unclusteredReports.map((report) => ReportCard(
                report: report,
                onTap: () => _handleReportTap(report),
                currentUserId: 'current_user_id', // This should come from auth service
              )),
        ],
      ],
    );
  }

  Widget _buildClusteringStats() {
    final stats = _clusteringService.getClusteringStats();
    final totalReports = stats['total_reports'] ?? 0;
    final totalClusters = stats['total_clusters'] ?? 0;
    final efficiency = totalClusters > 0 ? (totalReports / totalClusters).toStringAsFixed(1) : '0';

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue[50]!, Colors.blue[100]!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue[200]!),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                Icons.analytics,
                color: Colors.blue[700],
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Smart Clustering Statistics',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue[700],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem('Reports', totalReports.toString(), Icons.description),
              _buildStatItem('Clusters', totalClusters.toString(), Icons.group_work),
              _buildStatItem('Efficiency', '${efficiency}:1', Icons.trending_up),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(
          icon,
          color: Colors.blue[600],
          size: 20,
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.blue[800],
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.blue[600],
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title, int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              count.toString(),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const Spacer(),
          if (title.contains('Clustered')) ...[
            IconButton(
              icon: const Icon(Icons.info_outline),
              onPressed: () => _showClusteringInfo(context),
              tooltip: 'How clustering works',
            ),
          ],
        ],
      ),
    );
  }

  void _handleClusterTap(ReportCluster cluster) {
    if (widget.onClusterTap != null) {
      widget.onClusterTap!(cluster);
    } else {
      // Default behavior - show cluster details
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ClusterDetailScreen(cluster: cluster),
        ),
      );
    }
  }

  void _handleReportTap(Report report) {
    if (widget.onReportTap != null) {
      widget.onReportTap!(report);
    } else {
      // Default behavior - show report details
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Navigate to report: ${report.title}'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _showClusteringInfo(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.smart_toy, color: Colors.blue),
            SizedBox(width: 8),
            Text('AI Smart Clustering'),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Our AI automatically groups similar reports to help administrators work more efficiently.',
              style: TextStyle(fontSize: 14),
            ),
            SizedBox(height: 12),
            Text(
              'Clustering considers:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text('• Geographic proximity (within 500m)'),
            Text('• Issue category matching'),
            Text('• Description similarity'),
            Text('• Priority and timing'),
            SizedBox(height: 12),
            Text(
              'This reduces duplicate work and ensures faster resolution of community issues.',
              style: TextStyle(
                fontSize: 12,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }
}

// Filter widget for clustering view
class ClusteringFilterWidget extends StatelessWidget {
  final String? selectedCategory;
  final String? selectedPriority;
  final Function(String?) onCategoryChanged;
  final Function(String?) onPriorityChanged;
  final VoidCallback onClearFilters;

  const ClusteringFilterWidget({
    Key? key,
    this.selectedCategory,
    this.selectedPriority,
    required this.onCategoryChanged,
    required this.onPriorityChanged,
    required this.onClearFilters,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Filter Clusters',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          
          // Category filter
          DropdownButtonFormField<String>(
            value: selectedCategory,
            decoration: const InputDecoration(
              labelText: 'Category',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: null, child: Text('All Categories')),
              DropdownMenuItem(value: 'infrastructure', child: Text('Infrastructure')),
              DropdownMenuItem(value: 'cleanliness', child: Text('Cleanliness')),
              DropdownMenuItem(value: 'safety', child: Text('Safety')),
              DropdownMenuItem(value: 'utilities', child: Text('Utilities')),
              DropdownMenuItem(value: 'environment', child: Text('Environment')),
              DropdownMenuItem(value: 'transportation', child: Text('Transportation')),
            ],
            onChanged: onCategoryChanged,
          ),
          
          const SizedBox(height: 12),
          
          // Priority filter
          DropdownButtonFormField<String>(
            value: selectedPriority,
            decoration: const InputDecoration(
              labelText: 'Priority',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: null, child: Text('All Priorities')),
              DropdownMenuItem(value: 'high', child: Text('High Priority')),
              DropdownMenuItem(value: 'medium', child: Text('Medium Priority')),
              DropdownMenuItem(value: 'low', child: Text('Low Priority')),
            ],
            onChanged: onPriorityChanged,
          ),
          
          const SizedBox(height: 16),
          
          // Clear filters button
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: onClearFilters,
              child: const Text('Clear Filters'),
            ),
          ),
        ],
      ),
    );
  }
}