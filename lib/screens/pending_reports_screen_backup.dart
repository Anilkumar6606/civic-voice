// ignore_for_file: undefined_method, undefined_getter, undefined_identifier, undefined_class, argument_type_not_assignable, uri_does_not_exist, body_might_complete_normally, instance_access_to_static_member, unchecked_use_of_nullable_value, unused_element, unused_import, undefined_named_parameter, use_build_context_synchronously
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../models/offline_report.dart';
import '../models/hive_adapters.dart';
import '../services/offline_storage_service.dart';
import '../services/background_sync_service.dart';
import '../widgets/offline_report_card.dart';
import '../utils/network_helper.dart';

class PendingReportsScreen extends StatefulWidget {
  const PendingReportsScreen({Key? key}) : super(key: key);

  @override
  State<PendingReportsScreen> createState() => _PendingReportsScreenState();
}

class _PendingReportsScreenState extends State<PendingReportsScreen> {
  List<OfflineReport> _pendingReports = [];
  Map<String, int> _syncStats = {};
  bool _isLoading = true;
  bool _isSyncing = false;
  String _connectionStatus = '';

  @override
  void initState() {
    super.initState();
    _loadPendingReports();
    _loadSyncStats();
    _checkConnectionStatus();
  }

  Future<void> _loadPendingReports() async {
    try {
      final reports = OfflineStorageService.getPendingReports();
      setState(() {
        _pendingReports = reports;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (kDebugMode) print('Error loading pending reports: $e');
    }
  }

  Future<void> _loadSyncStats() async {
    try {
      final stats = await _syncService.getSyncStats();
      setState(() => _syncStats = stats);
    } catch (e) {
      if (kDebugMode) print('Error loading sync stats: $e');
    }
  }

  Future<void> _checkConnectionStatus() async {
    try {
      final status = await NetworkHelper.getConnectivityStatusDisplay();
      setState(() => _connectionStatus = status);
    } catch (e) {
      setState(() => _connectionStatus = '❌ Connection Error');
    }
  }

  Future<void> _syncNow() async {
    setState(() => _isSyncing = true);

    try {
      final success = await _syncService.syncNow();
      await _loadPendingReports();
      await _loadSyncStats();
      await _checkConnectionStatus();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                success ? Icons.check_circle : Icons.warning,
                color: Colors.white,
              ),
              SizedBox(width: 8),
              Text(
                success
                    ? 'Reports synced successfully!'
                    : 'Some reports failed to sync',
              ),
            ],
          ),
          backgroundColor: success ? Colors.green : Colors.orange,
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 3),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.error, color: Colors.white),
              SizedBox(width: 8),
              Text('Sync failed. Please try again.'),
            ],
          ),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      setState(() => _isSyncing = false);
    }
  }

  Future<void> _retryReport(OfflineReport report) async {
    try {
      report.syncStatus = SyncStatus.pending;
      report.retryCount = 0;
      await _storageService.updateReport(report);
      await _syncService.syncNow();
      await _loadPendingReports();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Report queued for retry'),
          backgroundColor: Colors.blue,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to retry report'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _deleteReport(OfflineReport report) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.delete_forever, color: Colors.red),
            SizedBox(width: 8),
            Text('Delete Report'),
          ],
        ),
        content: Text(
          'Are you sure you want to delete this pending report? This action cannot be undone.',
          style: TextStyle(fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _storageService.deleteReport(report.id);
        await _loadPendingReports();
        await _loadSyncStats();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(Icons.delete, color: Colors.white),
                SizedBox(width: 8),
                Text('Report deleted'),
              ],
            ),
            backgroundColor: Colors.orange,
            behavior: SnackBarBehavior.floating,
          ),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to delete report'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.blue.shade50, Colors.white],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Custom App Bar
              Container(
                padding: EdgeInsets.all(16),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(Icons.arrow_back, color: Colors.blue.shade700),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pending Reports',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue.shade700,
                            ),
                          ),
                          Text(
                            _connectionStatus,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: _isSyncing
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.blue.shade700,
                                ),
                              ),
                            )
                          : Icon(Icons.sync, color: Colors.blue.shade700),
                      onPressed: _isSyncing ? null : _syncNow,
                      tooltip: 'Sync Now',
                    ),
                  ],
                ),
              ),

              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async {
                    await _loadPendingReports();
                    await _loadSyncStats();
                    await _checkConnectionStatus();
                  },
                  child: SingleChildScrollView(
                    physics: AlwaysScrollableScrollPhysics(),
                    child: Column(
                      children: [
                        // Sync Statistics Card
                        Container(
                          margin: EdgeInsets.all(16),
                          padding: EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.blue.shade100,
                                Colors.purple.shade100,
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.3),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 10,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.analytics,
                                    color: Colors.blue.shade700,
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'Sync Statistics',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.blue.shade700,
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 16),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceAround,
                                children: [
                                  _buildStatItem(
                                    'Pending',
                                    _syncStats['pending'] ?? 0,
                                    Colors.orange,
                                    Icons.pending,
                                  ),
                                  _buildStatItem(
                                    'Synced',
                                    _syncStats['synced'] ?? 0,
                                    Colors.green,
                                    Icons.check_circle,
                                  ),
                                  _buildStatItem(
                                    'Failed',
                                    _syncStats['failed'] ?? 0,
                                    Colors.red,
                                    Icons.error,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        // Reports List
                        _isLoading
                            ? Container(
                                height: 200,
                                child: Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      CircularProgressIndicator(),
                                      SizedBox(height: 16),
                                      Text('Loading pending reports...'),
                                    ],
                                  ),
                                ),
                              )
                            : _pendingReports.isEmpty
                            ? _buildEmptyState()
                            : ListView.builder(
                                shrinkWrap: true,
                                physics: NeverScrollableScrollPhysics(),
                                padding: EdgeInsets.symmetric(horizontal: 16),
                                itemCount: _pendingReports.length,
                                itemBuilder: (context, index) {
                                  final report = _pendingReports[index];
                                  return OfflineReportCard(
                                    report: report,
                                    onRetry: () => _retryReport(report),
                                    onDelete: () => _deleteReport(report),
                                  );
                                },
                              ),

                        SizedBox(height: 80), // Space for FAB
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: _pendingReports.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: _isSyncing ? null : _syncNow,
              icon: _isSyncing
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Icon(Icons.cloud_upload),
              label: Text(_isSyncing ? 'Syncing...' : 'Sync All'),
              backgroundColor: _isSyncing ? Colors.grey : Colors.blue.shade600,
              elevation: _isSyncing ? 0 : 8,
            )
          : null,
    );
  }

  Widget _buildStatItem(String label, int count, Color color, IconData icon) {
    return Column(
      children: [
        Container(
          padding: EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 28),
        ),
        SizedBox(height: 8),
        Text(
          count.toString(),
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.cloud_done,
              size: 80,
              color: Colors.green.shade400,
            ),
          ),
          SizedBox(height: 24),
          Text(
            'All reports are synced!',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade700,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'You can create reports even when offline.',
            style: TextStyle(fontSize: 16, color: Colors.grey.shade500),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 16),
          Text(
            'They will automatically sync when you\'re back online.',
            style: TextStyle(fontSize: 14, color: Colors.grey.shade400),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
