import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/supabase_service.dart';
import '../utils/constants.dart';

class DepartmentDashboardScreen extends StatefulWidget {
  final String department;

  const DepartmentDashboardScreen({super.key, required this.department});

  @override
  State<DepartmentDashboardScreen> createState() =>
      _DepartmentDashboardScreenState();
}

class _DepartmentDashboardScreenState extends State<DepartmentDashboardScreen> {
  final AuthService _authService = AuthService();
  List<Map<String, dynamic>> _departmentReports = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDepartmentReports();
  }

  Future<void> _loadDepartmentReports() async {
    try {
      final reports = await _authService.getDepartmentReports(
        widget.department,
      );
      setState(() {
        _departmentReports = reports;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error loading reports: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text('${widget.department} Dashboard'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              try {
                await _authService.signOut();
                if (context.mounted) {
                  // Wait for auth state to update
                  await Future.delayed(const Duration(milliseconds: 500));
                  // Pop back - AuthWrapper will show login
                  if (context.mounted) {
                    Navigator.of(context).pop();
                  }
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text('Logout failed: $e')));
                }
              }
            },
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF667eea), Color(0xFF764ba2)],
          ),
        ),
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: Colors.white),
              )
            : Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Department Header
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _getDepartmentIcon(widget.department),
                            size: 40,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.department,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  '${_departmentReports.length} Reports',
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Reports List
                    const Text(
                      'Department Reports',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),

                    Expanded(
                      child: _departmentReports.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.inbox_outlined,
                                    size: 64,
                                    color: Colors.white.withValues(alpha: 0.5),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'No reports for ${widget.department}',
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.7,
                                      ),
                                      fontSize: 18,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : ListView.builder(
                              itemCount: _departmentReports.length,
                              itemBuilder: (context, index) {
                                final report = _departmentReports[index];
                                return GestureDetector(
                                  onTap: () => _showStatusUpdateDialog(report),
                                  child: Container(
                                    margin: const EdgeInsets.only(bottom: 12),
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: 0.1,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.2,
                                        ),
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                report['title'] ?? 'No Title',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 12,
                                                    vertical: 6,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: _getStatusColor(
                                                  report['status'],
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              ),
                                              child: Text(
                                                _getStatusLabel(
                                                  report['status'],
                                                ),
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          report['description'] ??
                                              'No Description',
                                          style: TextStyle(
                                            color: Colors.white.withValues(
                                              alpha: 0.8,
                                            ),
                                            fontSize: 14,
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Location: ${report['location_name'] ?? report['address'] ?? 'Not specified'}',
                                          style: TextStyle(
                                            color: Colors.white.withValues(
                                              alpha: 0.6,
                                            ),
                                            fontSize: 12,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        Row(
                                          children: [
                                            const Icon(
                                              Icons.touch_app,
                                              size: 16,
                                              color: Colors.white70,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Tap to update status',
                                              style: TextStyle(
                                                color: Colors.white.withValues(
                                                  alpha: 0.7,
                                                ),
                                                fontSize: 12,
                                                fontStyle: FontStyle.italic,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  IconData _getDepartmentIcon(String department) {
    switch (department) {
      case 'Law & Order':
        return Icons.gavel;
      case 'Transport':
        return Icons.directions_bus;
      case 'Health':
        return Icons.local_hospital;
      case 'Education':
        return Icons.school;
      case 'Agriculture':
        return Icons.agriculture;
      case 'Water Resources':
        return Icons.water_drop;
      case 'Power & Energy':
        return Icons.electrical_services;
      case 'Environment':
        return Icons.eco;
      case 'Finance':
        return Icons.account_balance;
      case 'Rural & Urban Development':
        return Icons.location_city;
      default:
        return Icons.business;
    }
  }

  Color _getStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'pending':
      case 'submitted':
        return Colors.orange;
      case 'in_progress':
      case 'underreview':
        return Colors.blue;
      case 'resolved':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _getStatusLabel(String? status) {
    final normalized = status?.toLowerCase().replaceAll('reportstatus.', '');
    switch (normalized) {
      case 'submitted':
        return 'WAITING';
      case 'underreview':
        return 'INITIATED';
      case 'inprogress':
        return 'PROCESSING';
      case 'resolved':
        return 'FINISHED';
      case 'rejected':
        return 'REJECTED';
      default:
        return status?.toUpperCase() ?? 'UNKNOWN';
    }
  }

  ReportStatus _parseReportStatus(String? status) {
    final normalized = status?.toLowerCase().replaceAll('reportstatus.', '');
    switch (normalized) {
      case 'submitted':
        return ReportStatus.submitted;
      case 'underreview':
        return ReportStatus.underReview;
      case 'inprogress':
        return ReportStatus.inProgress;
      case 'resolved':
        return ReportStatus.resolved;
      case 'rejected':
        return ReportStatus.rejected;
      default:
        return ReportStatus.submitted;
    }
  }

  Future<void> _showStatusUpdateDialog(Map<String, dynamic> report) async {
    final currentStatus = _parseReportStatus(report['status']);
    ReportStatus? selectedStatus = currentStatus;
    final messageController = TextEditingController();
    final pointsController = TextEditingController(text: '250');

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text('Update Report Status'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  report['title'] ?? 'No Title',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 16),
                const Text('Select new status:'),
                const SizedBox(height: 8),
                DropdownButtonFormField<ReportStatus>(
                  value: selectedStatus,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: ReportStatus.submitted,
                      child: Row(
                        children: [
                          Icon(Icons.schedule, size: 20, color: Colors.orange),
                          SizedBox(width: 8),
                          Text('Waiting for Acceptance'),
                        ],
                      ),
                    ),
                    DropdownMenuItem(
                      value: ReportStatus.underReview,
                      child: Row(
                        children: [
                          Icon(
                            Icons.check_circle,
                            size: 20,
                            color: Colors.green,
                          ),
                          SizedBox(width: 8),
                          Text('Accept & Initiate'),
                        ],
                      ),
                    ),
                    DropdownMenuItem(
                      value: ReportStatus.inProgress,
                      child: Row(
                        children: [
                          Icon(
                            Icons.construction,
                            size: 20,
                            color: Colors.blue,
                          ),
                          SizedBox(width: 8),
                          Text('In Progress / Processing'),
                        ],
                      ),
                    ),
                    DropdownMenuItem(
                      value: ReportStatus.resolved,
                      child: Row(
                        children: [
                          Icon(Icons.done_all, size: 20, color: Colors.teal),
                          SizedBox(width: 8),
                          Text('Work Finished / Resolved'),
                        ],
                      ),
                    ),
                    DropdownMenuItem(
                      value: ReportStatus.rejected,
                      child: Row(
                        children: [
                          Icon(Icons.cancel, size: 20, color: Colors.red),
                          SizedBox(width: 8),
                          Text('Reject'),
                        ],
                      ),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      selectedStatus = value;
                    });
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: messageController,
                  decoration: const InputDecoration(
                    labelText: 'Update message (optional)',
                    border: OutlineInputBorder(),
                    hintText: 'Add a note about this status change',
                  ),
                  maxLines: 3,
                ),
                // Show points field only when status is resolved
                if (selectedStatus == ReportStatus.resolved) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.amber.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.amber, width: 2),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: const [
                            Icon(
                              Icons.emoji_events,
                              color: Colors.amber,
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Reward Points',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: pointsController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Points to award',
                            border: OutlineInputBorder(),
                            hintText: '250',
                            prefixIcon: Icon(Icons.star, color: Colors.amber),
                            filled: true,
                            fillColor: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Award points based on problem severity (e.g., 250, 300)',
                          style: TextStyle(fontSize: 11, color: Colors.black54),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (selectedStatus != null && selectedStatus != currentStatus) {
                  Navigator.pop(context);

                  int? points;
                  if (selectedStatus == ReportStatus.resolved) {
                    points = int.tryParse(pointsController.text.trim()) ?? 250;
                  }

                  await _updateReportStatus(
                    report['id'],
                    report['user_id'],
                    selectedStatus!,
                    messageController.text.trim(),
                    points,
                  );
                } else {
                  Navigator.pop(context);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                foregroundColor: Colors.white,
              ),
              child: const Text('Update Status'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _updateReportStatus(
    String reportId,
    String userId,
    ReportStatus newStatus,
    String message,
    int? rewardPoints,
  ) async {
    // Show loading indicator
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) =>
          const Center(child: CircularProgressIndicator(color: Colors.white)),
    );

    try {
      final success = await SupabaseService.updateReportStatus(
        reportId: reportId,
        userId: userId,
        newStatus: newStatus,
        updateMessage: message.isEmpty ? null : message,
        rewardPoints: rewardPoints,
      );

      if (mounted) {
        Navigator.pop(context); // Close loading dialog

        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white),
                  const SizedBox(width: 8),
                  Text(
                    rewardPoints != null
                        ? 'Status updated! User awarded $rewardPoints points'
                        : 'Report status updated successfully',
                  ),
                ],
              ),
              backgroundColor: Colors.green,
            ),
          );

          // Reload reports
          await _loadDepartmentReports();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to update report status'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }
}
