import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';
import '../utils/theme.dart';
import '../services/auth_service.dart';
import 'admin_reports_screen.dart';
import 'admin_users_screen.dart';
import 'super_admin_approval_dashboard.dart';

/// Main SuperAdmin Dashboard Screen
class SuperAdminDashboardScreen extends StatefulWidget {
  const SuperAdminDashboardScreen({super.key});

  @override
  State<SuperAdminDashboardScreen> createState() =>
      _SuperAdminDashboardScreenState();
}

class _SuperAdminDashboardScreenState extends State<SuperAdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _supabase = Supabase.instance.client;
  final _authService = AuthService();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _logout() async {
    await _authService.signOut();
    if (mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: AppTheme.authBackgroundGradient,
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Row(
            children: [
              Icon(Icons.admin_panel_settings, color: Colors.white),
              SizedBox(width: 8),
              Text(
                'Super Admin Dashboard',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          backgroundColor: Colors.black38,
          foregroundColor: Colors.white,
          automaticallyImplyLeading: false,
          actions: [
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: 'Logout',
              onPressed: _logout,
            ),
          ],
          bottom: TabBar(
            controller: _tabController,
            indicatorColor: Colors.pinkAccent,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white54,
            isScrollable: true,
            tabs: const [
              Tab(icon: Icon(Icons.dashboard), text: 'Overview'),
              Tab(icon: Icon(Icons.people), text: 'All Users'),
              Tab(icon: Icon(Icons.report), text: 'All Reports'),
              Tab(icon: Icon(Icons.business), text: 'Departments'),
              Tab(icon: Icon(Icons.sos), text: 'SOS Ops'),
              Tab(icon: Icon(Icons.approval), text: 'Admin Requests'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _OverviewTab(supabase: _supabase),
            const AdminUsersScreen(),
            const AdminReportsScreen(),
            _DepartmentsTab(supabase: _supabase, authService: _authService),
            _SosOperationsTab(supabase: _supabase),
            const SuperAdminApprovalDashboard(),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// OVERVIEW TAB
// ─────────────────────────────────────────────────────────────
class _OverviewTab extends StatefulWidget {
  final SupabaseClient supabase;
  const _OverviewTab({required this.supabase});

  @override
  State<_OverviewTab> createState() => _OverviewTabState();
}

class _OverviewTabState extends State<_OverviewTab> {
  bool _isLoading = true;
  bool _sessionError = false;
  String _errorMessage = '';
  Map<String, int> _stats = {};
  List<Map<String, dynamic>> _recentReports = [];
  List<Map<String, dynamic>> _recentUsers = [];
  List<Map<String, dynamic>> _departmentPerformance = [];
  List<Map<String, dynamic>> _topUserWorkload = [];

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    setState(() {
      _isLoading = true;
      _sessionError = false;
      _errorMessage = '';
    });

    try {
      final results = await Future.wait([
        widget.supabase
            .from('reports')
            .select('id, status, priority, created_at')
            .order('created_at', ascending: false),
        widget.supabase
            .from('users')
            .select('id, role, created_at')
            .order('created_at', ascending: false),
        widget.supabase
            .from('department_admins')
            .select('id, status')
            .eq('status', 'active'),
        widget.supabase
            .from('admin_requests')
            .select('id, status')
            .eq('status', 'pending'),
        widget.supabase
            .from('emergency_notifications')
            .select('id')
            .eq('is_resolved', false),
      ]);

      final reports = results[0] as List;
      final users = results[1] as List;
      final deptAdmins = results[2] as List;
      final pendingRequests = results[3] as List;
      final activeEmergencies = results[4] as List;

      final departmentPerf = _buildDepartmentPerformance(reports);
      final topUsers = _buildTopUserWorkload(reports, users);

      setState(() {
        _stats = {
          'total_reports': reports.length,
          'pending_reports': reports
              .where((r) => r['status'] == 'pending')
              .length,
          'in_progress_reports': reports
              .where((r) => r['status'] == 'in_progress')
              .length,
          'resolved_reports': reports
              .where((r) => r['status'] == 'resolved')
              .length,
          'rejected_reports': reports
              .where((r) => r['status'] == 'rejected')
              .length,
          'critical_reports': reports
              .where(
                (r) =>
                    r['priority'] == 'critical' || r['priority'] == 'emergency',
              )
              .length,
          'total_users': users.length,
          'normal_users': users
              .where((u) => u['role'] == 'user' || u['role'] == null)
              .length,
          'dept_admins': deptAdmins.length,
          'pending_requests': pendingRequests.length,
          'active_emergencies': activeEmergencies.length,
        };
        _recentReports = List<Map<String, dynamic>>.from(reports.take(5));
        _recentUsers = List<Map<String, dynamic>>.from(users.take(5));
        _departmentPerformance = departmentPerf;
        _topUserWorkload = topUsers;
        _isLoading = false;
      });
    } catch (e) {
      if (kDebugMode) print('Error loading dashboard: $e');
      setState(() {
        _isLoading = false;
        _sessionError = true;
        _errorMessage = 'Failed to load data: ${e.toString()}';
      });
    }
  }

  String _canonicalReportStatus(dynamic rawStatus) {
    final status = (rawStatus ?? '').toString().toLowerCase().trim();
    if (status.contains('resolved')) return 'resolved';
    if (status.contains('in_progress') || status.contains('inprogress')) {
      return 'in_progress';
    }
    if (status.contains('reject')) return 'rejected';
    if (status.contains('pending') || status.contains('submitted')) {
      return 'pending';
    }
    return 'pending';
  }

  String _departmentFromCategory(dynamic rawCategory) {
    final category = (rawCategory ?? '').toString().toLowerCase().trim();
    if (category.contains('water')) return 'Water Supply & Sewerage Department';
    if (category.contains('utilit') ||
        category.contains('electric') ||
        category.contains('power')) {
      return 'Electricity Department';
    }
    if (category.contains('sanitation') ||
        category.contains('waste') ||
        category.contains('garbage')) {
      return 'Sanitation & Waste Management Department';
    }
    if (category.contains('traffic') || category.contains('transport')) {
      return 'Traffic Department';
    }
    if (category.contains('environment') || category.contains('park')) {
      return 'Environment & Parks Department';
    }
    if (category.contains('security') ||
        category.contains('safety') ||
        category.contains('law')) {
      return 'Law & Order (Police) Department';
    }
    if (category.contains('publicspace') ||
        category.contains('infrastructure') ||
        category.contains('road')) {
      return 'Public Works Department (PWD)';
    }
    if (category.contains('health')) return 'Public Health Department';
    return 'Public Health Department';
  }

  List<Map<String, dynamic>> _buildDepartmentPerformance(List reportsRaw) {
    final summary = <String, Map<String, dynamic>>{};

    for (final item in reportsRaw) {
      if (item is! Map) continue;
      final report = Map<String, dynamic>.from(item as Map);
      final department = _departmentFromCategory(report['category']);
      final status = _canonicalReportStatus(report['status']);

      summary.putIfAbsent(department, () {
        return {
          'department': department,
          'total': 0,
          'pending': 0,
          'in_progress': 0,
          'resolved': 0,
          'rejected': 0,
        };
      });

      final row = summary[department]!;
      row['total'] = (row['total'] as int) + 1;
      row[status] = (row[status] as int) + 1;
    }

    final rows = summary.values.toList();
    rows.sort((a, b) => ((b['total'] as int)).compareTo(a['total'] as int));
    return rows;
  }

  List<Map<String, dynamic>> _buildTopUserWorkload(
    List reportsRaw,
    List usersRaw,
  ) {
    final userNameById = <String, String>{};
    for (final item in usersRaw) {
      if (item is! Map) continue;
      final row = Map<String, dynamic>.from(item as Map);
      final id = (row['id'] ?? '').toString();
      if (id.isEmpty) continue;
      final displayName = (row['display_name'] ?? row['email'] ?? id)
          .toString();
      userNameById[id] = displayName;
    }

    final workload = <String, Map<String, dynamic>>{};
    for (final item in reportsRaw) {
      if (item is! Map) continue;
      final row = Map<String, dynamic>.from(item as Map);
      final userId = (row['user_id'] ?? '').toString();
      if (userId.isEmpty) continue;

      workload.putIfAbsent(userId, () {
        return {
          'user_id': userId,
          'name': userNameById[userId] ?? userId,
          'total': 0,
          'resolved': 0,
        };
      });

      final entry = workload[userId]!;
      entry['total'] = (entry['total'] as int) + 1;
      final status = _canonicalReportStatus(row['status']);
      if (status == 'resolved') {
        entry['resolved'] = (entry['resolved'] as int) + 1;
      }
    }

    final rows = workload.values.toList();
    rows.sort((a, b) => ((b['total'] as int)).compareTo(a['total'] as int));
    return rows.take(8).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_sessionError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.link_off, size: 64, color: Colors.red.shade300),
              const SizedBox(height: 16),
              const Text(
                'Not Connected',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _errorMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white10,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'To fix: Create a Supabase Auth user with email admin@gmail.com and set role = super_admin in the users table.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white60, fontSize: 11),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _loadDashboardData,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.pinkAccent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadDashboardData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1a1a2e), Color(0xFF16213e)],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Welcome, Super Admin',
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'System Overview',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    DateFormat('EEEE, d MMMM yyyy').format(DateTime.now()),
                    style: const TextStyle(color: Colors.white60, fontSize: 13),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),
            const Text(
              'Reports Summary',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            // Report Stats Grid
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.5,
              children: [
                _StatCard(
                  'Total Reports',
                  _stats['total_reports'] ?? 0,
                  Icons.report_outlined,
                  Colors.blue,
                ),
                _StatCard(
                  'Pending',
                  _stats['pending_reports'] ?? 0,
                  Icons.hourglass_empty,
                  Colors.orange,
                ),
                _StatCard(
                  'In Progress',
                  _stats['in_progress_reports'] ?? 0,
                  Icons.engineering,
                  Colors.purple,
                ),
                _StatCard(
                  'Resolved',
                  _stats['resolved_reports'] ?? 0,
                  Icons.check_circle_outline,
                  Colors.green,
                ),
                _StatCard(
                  'Rejected',
                  _stats['rejected_reports'] ?? 0,
                  Icons.cancel_outlined,
                  Colors.red,
                ),
                _StatCard(
                  'Critical',
                  _stats['critical_reports'] ?? 0,
                  Icons.warning_amber,
                  const Color(0xFFFF6B35),
                ),
              ],
            ),

            const SizedBox(height: 20),
            const Text(
              'Users & System',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.5,
              children: [
                _StatCard(
                  'Total Users',
                  _stats['total_users'] ?? 0,
                  Icons.people,
                  Colors.teal,
                ),
                _StatCard(
                  'Normal Users',
                  _stats['normal_users'] ?? 0,
                  Icons.person_outline,
                  Colors.cyan,
                ),
                _StatCard(
                  'Dept. Admins',
                  _stats['dept_admins'] ?? 0,
                  Icons.business,
                  Colors.indigo,
                ),
                _StatCard(
                  'Pending Requests',
                  _stats['pending_requests'] ?? 0,
                  Icons.pending_actions,
                  Colors.amber,
                ),
                _StatCard(
                  'Active SOS',
                  _stats['active_emergencies'] ?? 0,
                  Icons.emergency,
                  Colors.red,
                ),
              ],
            ),

            const SizedBox(height: 20),

            const Text(
              'Department Performance',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),

            if (_departmentPerformance.isEmpty)
              const Center(
                child: Text(
                  'No department analytics available',
                  style: TextStyle(color: Colors.grey),
                ),
              )
            else
              ..._departmentPerformance
                  .take(8)
                  .map((d) => _DepartmentPerformanceTile(data: d)),

            const SizedBox(height: 20),

            const Text(
              'Top User Workload',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),

            if (_topUserWorkload.isEmpty)
              const Center(
                child: Text(
                  'No user workload data',
                  style: TextStyle(color: Colors.grey),
                ),
              )
            else
              ..._topUserWorkload.map((u) => _UserWorkloadTile(data: u)),

            const SizedBox(height: 20),

            // Report Resolution Progress
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Resolution Rate',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  _buildProgressBar(
                    'Resolved',
                    _stats['resolved_reports'] ?? 0,
                    _stats['total_reports'] ?? 1,
                    Colors.green,
                  ),
                  const SizedBox(height: 8),
                  _buildProgressBar(
                    'In Progress',
                    _stats['in_progress_reports'] ?? 0,
                    _stats['total_reports'] ?? 1,
                    Colors.purple,
                  ),
                  const SizedBox(height: 8),
                  _buildProgressBar(
                    'Pending',
                    _stats['pending_reports'] ?? 0,
                    _stats['total_reports'] ?? 1,
                    Colors.orange,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),
            const Text(
              'Recent Reports',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),

            if (_recentReports.isEmpty)
              const Center(
                child: Text(
                  'No reports yet',
                  style: TextStyle(color: Colors.grey),
                ),
              )
            else
              ..._recentReports.map((r) => _RecentReportTile(report: r)),

            const SizedBox(height: 20),
            const Text(
              'Recent Users',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),

            if (_recentUsers.isEmpty)
              const Center(
                child: Text(
                  'No users yet',
                  style: TextStyle(color: Colors.grey),
                ),
              )
            else
              ..._recentUsers.map((u) => _RecentUserTile(user: u)),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressBar(String label, int value, int total, Color color) {
    final percent = total > 0 ? value / total : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 13)),
            Text(
              '$value / $total  (${(percent * 100).toStringAsFixed(1)}%)',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: percent,
            backgroundColor: Colors.grey[200],
            valueColor: AlwaysStoppedAnimation<Color>(color),
            minHeight: 8,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;
  final Color color;

  const _StatCard(this.label, this.value, this.icon, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 8),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 28),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$value',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              Text(
                label,
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RecentReportTile extends StatelessWidget {
  final Map<String, dynamic> report;
  const _RecentReportTile({required this.report});

  Color _statusColor(String? s) {
    switch (s) {
      case 'resolved':
        return Colors.green;
      case 'in_progress':
        return Colors.purple;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.orange;
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = report['status'] as String? ?? 'pending';
    final createdAt = report['created_at'] as String?;
    final date = createdAt != null
        ? DateFormat(
            'd MMM, hh:mm a',
          ).format(DateTime.parse(createdAt).toLocal())
        : '';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: _statusColor(status),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              report['id']?.toString().substring(0, 8) ?? 'Report',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: _statusColor(status).withOpacity(0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              status.toUpperCase(),
              style: TextStyle(
                fontSize: 10,
                color: _statusColor(status),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(date, style: TextStyle(fontSize: 11, color: Colors.grey[500])),
        ],
      ),
    );
  }
}

class _RecentUserTile extends StatelessWidget {
  final Map<String, dynamic> user;
  const _RecentUserTile({required this.user});

  @override
  Widget build(BuildContext context) {
    final role = user['role'] as String? ?? 'user';
    final createdAt = user['created_at'] as String?;
    final date = createdAt != null
        ? DateFormat('d MMM yyyy').format(DateTime.parse(createdAt).toLocal())
        : '';
    final isAdmin = role == 'super_admin' || role == 'department_admin';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: isAdmin ? Colors.indigo[100] : Colors.teal[100],
            child: Icon(
              isAdmin ? Icons.admin_panel_settings : Icons.person,
              size: 18,
              color: isAdmin ? Colors.indigo : Colors.teal,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              user['id']?.toString().substring(0, 8) ?? 'User',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: isAdmin
                  ? Colors.indigo.withOpacity(0.1)
                  : Colors.teal.withOpacity(0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              role.toUpperCase().replaceAll('_', ' '),
              style: TextStyle(
                fontSize: 10,
                color: isAdmin ? Colors.indigo : Colors.teal,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(date, style: TextStyle(fontSize: 11, color: Colors.grey[500])),
        ],
      ),
    );
  }
}

class _DepartmentPerformanceTile extends StatelessWidget {
  final Map<String, dynamic> data;
  const _DepartmentPerformanceTile({required this.data});

  @override
  Widget build(BuildContext context) {
    final total = (data['total'] as int?) ?? 0;
    final resolved = (data['resolved'] as int?) ?? 0;
    final pending = (data['pending'] as int?) ?? 0;
    final inProgress = (data['in_progress'] as int?) ?? 0;
    final rate = total > 0 ? (resolved * 100 / total) : 0.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            (data['department'] ?? 'Unknown Department').toString(),
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _metricChip('Total', total, Colors.indigo),
              _metricChip('Resolved', resolved, Colors.green),
              _metricChip('Pending', pending, Colors.orange),
              _metricChip('In Progress', inProgress, Colors.purple),
              _metricChip('Rate', '${rate.toStringAsFixed(1)}%', Colors.blue),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metricChip(String label, dynamic value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '$label: $value',
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _UserWorkloadTile extends StatelessWidget {
  final Map<String, dynamic> data;
  const _UserWorkloadTile({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: Colors.teal.withOpacity(0.15),
            child: const Icon(Icons.person, size: 18, color: Colors.teal),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              (data['name'] ?? 'Unknown').toString(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Text(
            'Reports: ${data['total'] ?? 0} | Resolved: ${data['resolved'] ?? 0}',
            style: TextStyle(fontSize: 12, color: Colors.grey[700]),
          ),
        ],
      ),
    );
  }
}

class _SosOperationsTab extends StatefulWidget {
  final SupabaseClient supabase;
  const _SosOperationsTab({required this.supabase});

  @override
  State<_SosOperationsTab> createState() => _SosOperationsTabState();
}

class _SosOperationsTabState extends State<_SosOperationsTab> {
  bool _isLoading = true;
  String _errorMessage = '';
  int _totalAlerts = 0;
  int _activeAlerts = 0;
  int _resolvedAlerts = 0;
  List<Map<String, dynamic>> _recentAlerts = [];

  @override
  void initState() {
    super.initState();
    _loadSosData();
  }

  Future<void> _loadSosData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final alerts = await widget.supabase
          .from('emergency_notifications')
          .select(
            'id, user_name, emergency_type, address, is_resolved, responses_count, created_at',
          )
          .order('created_at', ascending: false)
          .limit(200);

      final rows = List<Map<String, dynamic>>.from(alerts as List);
      setState(() {
        _totalAlerts = rows.length;
        _activeAlerts = rows.where((a) => a['is_resolved'] != true).length;
        _resolvedAlerts = rows.where((a) => a['is_resolved'] == true).length;
        _recentAlerts = rows.take(12).toList(growable: false);
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage =
            'SOS table not available or inaccessible. Run SOS schema setup in Supabase to enable full monitoring.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage.isNotEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.warning_amber, size: 52, color: Colors.orange),
              const SizedBox(height: 12),
              Text(
                _errorMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _loadSosData,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadSosData,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'SOS Operations Center',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  'Total Alerts',
                  _totalAlerts,
                  Icons.notification_important,
                  Colors.blue,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatCard(
                  'Active Alerts',
                  _activeAlerts,
                  Icons.sos,
                  Colors.red,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatCard(
                  'Resolved Alerts',
                  _resolvedAlerts,
                  Icons.check_circle,
                  Colors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            'Recent SOS Alerts',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          if (_recentAlerts.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('No SOS alerts found'),
              ),
            )
          else
            ..._recentAlerts.map((a) {
              final isResolved = a['is_resolved'] == true;
              final createdAt = (a['created_at'] ?? '').toString();
              final displayTime = createdAt.isEmpty
                  ? ''
                  : DateFormat(
                      'd MMM, hh:mm a',
                    ).format(DateTime.parse(createdAt).toLocal());

              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  children: [
                    Icon(
                      isResolved ? Icons.verified : Icons.sos,
                      color: isResolved ? Colors.green : Colors.red,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${(a['emergency_type'] ?? 'Emergency').toString().toUpperCase()} - ${(a['user_name'] ?? 'Unknown User').toString()}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            (a['address'] ?? 'No address').toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.grey[700],
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          isResolved ? 'RESOLVED' : 'ACTIVE',
                          style: TextStyle(
                            color: isResolved ? Colors.green : Colors.red,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                        Text(
                          displayTime,
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// DEPARTMENTS TAB
// ─────────────────────────────────────────────────────────────
class _DepartmentsTab extends StatefulWidget {
  final SupabaseClient supabase;
  final AuthService authService;
  const _DepartmentsTab({required this.supabase, required this.authService});

  @override
  State<_DepartmentsTab> createState() => _DepartmentsTabState();
}

class _DepartmentsTabState extends State<_DepartmentsTab> {
  bool _isLoading = true;
  bool _sessionError = false;
  String _errorMessage = '';
  List<Map<String, dynamic>> _deptAdmins = [];
  Map<String, Map<String, int>> _deptReportStats = {};
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadDepartmentAdmins();
  }

  Future<void> _loadDepartmentAdmins() async {
    setState(() {
      _isLoading = true;
      _sessionError = false;
      _errorMessage = '';
    });

    try {
      final results = await Future.wait([
        widget.supabase
            .from('department_admins')
            .select()
            .order('created_at', ascending: false),
        widget.supabase.from('reports').select('category, status'),
      ]);

      final result = results[0] as List;
      final reports = results[1] as List;

      final reportStats = <String, Map<String, int>>{};
      for (final item in reports) {
        if (item is! Map) continue;
        final row = Map<String, dynamic>.from(item as Map);
        final dept = _departmentFromCategory(row['category']);
        final status = _canonicalReportStatus(row['status']);

        reportStats.putIfAbsent(dept, () {
          return {
            'total': 0,
            'pending': 0,
            'in_progress': 0,
            'resolved': 0,
            'rejected': 0,
          };
        });

        reportStats[dept]!['total'] = (reportStats[dept]!['total'] ?? 0) + 1;
        reportStats[dept]![status] = (reportStats[dept]![status] ?? 0) + 1;
      }

      setState(() {
        _deptAdmins = List<Map<String, dynamic>>.from(result);
        _deptReportStats = reportStats;
        _isLoading = false;
      });
    } catch (e) {
      if (kDebugMode) print('Error loading dept admins: $e');
      setState(() {
        _isLoading = false;
        _sessionError = true;
        _errorMessage = 'Failed to load departments: ${e.toString()}';
      });
    }
  }

  String _canonicalReportStatus(dynamic rawStatus) {
    final status = (rawStatus ?? '').toString().toLowerCase().trim();
    if (status.contains('resolved')) return 'resolved';
    if (status.contains('in_progress') || status.contains('inprogress')) {
      return 'in_progress';
    }
    if (status.contains('reject')) return 'rejected';
    if (status.contains('pending') || status.contains('submitted')) {
      return 'pending';
    }
    return 'pending';
  }

  String _departmentFromCategory(dynamic rawCategory) {
    final category = (rawCategory ?? '').toString().toLowerCase().trim();
    if (category.contains('water')) return 'Water Supply & Sewerage Department';
    if (category.contains('utilit') ||
        category.contains('electric') ||
        category.contains('power')) {
      return 'Electricity Department';
    }
    if (category.contains('sanitation') ||
        category.contains('waste') ||
        category.contains('garbage')) {
      return 'Sanitation & Waste Management Department';
    }
    if (category.contains('traffic') || category.contains('transport')) {
      return 'Traffic Department';
    }
    if (category.contains('environment') || category.contains('park')) {
      return 'Environment & Parks Department';
    }
    if (category.contains('security') ||
        category.contains('safety') ||
        category.contains('law')) {
      return 'Law & Order (Police) Department';
    }
    if (category.contains('publicspace') ||
        category.contains('infrastructure') ||
        category.contains('road')) {
      return 'Public Works Department (PWD)';
    }
    if (category.contains('health')) return 'Public Health Department';
    return 'Public Health Department';
  }

  Future<void> _toggleStatus(Map<String, dynamic> admin) async {
    final currentStatus = admin['status'] as String? ?? 'inactive';
    final newStatus = currentStatus == 'active' ? 'suspended' : 'active';
    try {
      await widget.supabase
          .from('department_admins')
          .update({'status': newStatus})
          .eq('id', admin['id']);
      _loadDepartmentAdmins();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${admin['full_name']} status updated to $newStatus'),
            backgroundColor: newStatus == 'active'
                ? Colors.green
                : Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _removeAdmin(Map<String, dynamic> admin) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Department Admin'),
        content: Text(
          'Remove ${admin['full_name']} as ${admin['department']} admin?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Remove', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await widget.supabase
          .from('department_admins')
          .delete()
          .eq('id', admin['id']);
      // Also reset the user's role back to 'user'
      if (admin['user_id'] != null) {
        await widget.supabase
            .from('users')
            .update({'role': 'user'})
            .eq('id', admin['user_id']);
      }
      _loadDepartmentAdmins();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Department admin removed'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Color _deptColor(String? dept) {
    switch (dept?.toLowerCase()) {
      case 'water resources':
        return Colors.blue;
      case 'power & energy':
        return Colors.amber;
      case 'health & sanitation':
        return Colors.green;
      case 'transport & traffic':
        return Colors.red;
      case 'law & order':
        return Colors.purple;
      case 'environment':
        return Colors.teal;
      case 'public works':
        return Colors.indigo;
      case 'rural & urban development':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_sessionError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.link_off, size: 64, color: Colors.red.shade300),
              const SizedBox(height: 16),
              const Text(
                'Not Connected',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                _errorMessage,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey[600], fontSize: 13),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _loadDepartmentAdmins,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.pinkAccent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final filtered = _deptAdmins.where((a) {
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return (a['full_name'] as String? ?? '').toLowerCase().contains(q) ||
          (a['email'] as String? ?? '').toLowerCase().contains(q) ||
          (a['department'] as String? ?? '').toLowerCase().contains(q);
    }).toList();

    return Column(
      children: [
        // Summary bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          color: Colors.grey[100],
          child: Row(
            children: [
              _DeptSummaryChip('Total', _deptAdmins.length, Colors.indigo),
              const SizedBox(width: 8),
              _DeptSummaryChip(
                'Active',
                _deptAdmins.where((a) => a['status'] == 'active').length,
                Colors.green,
              ),
              const SizedBox(width: 8),
              _DeptSummaryChip(
                'Suspended',
                _deptAdmins.where((a) => a['status'] == 'suspended').length,
                Colors.orange,
              ),
            ],
          ),
        ),

        // Search
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Search department admins...',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.grey[100],
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            onChanged: (v) => setState(() => _searchQuery = v),
          ),
        ),

        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadDepartmentAdmins,
            child: filtered.isEmpty
                ? const Center(child: Text('No department admins found'))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: filtered.length,
                    itemBuilder: (ctx, i) {
                      final admin = filtered[i];
                      final status = admin['status'] as String? ?? 'inactive';
                      final dept = admin['department'] as String?;
                      final isActive = status == 'active';
                      final stats =
                          _deptReportStats[dept ?? ''] ??
                          const {
                            'total': 0,
                            'pending': 0,
                            'in_progress': 0,
                            'resolved': 0,
                            'rejected': 0,
                          };
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: _deptColor(
                                      dept,
                                    ).withOpacity(0.15),
                                    child: Icon(
                                      Icons.business,
                                      color: _deptColor(dept),
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          admin['full_name'] ?? 'Unknown',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                          ),
                                        ),
                                        Text(
                                          admin['email'] ?? '',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey[600],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isActive
                                          ? Colors.green.withOpacity(0.1)
                                          : Colors.orange.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      status.toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: isActive
                                            ? Colors.green
                                            : Colors.orange,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: _deptColor(dept).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.business_center,
                                      size: 14,
                                      color: _deptColor(dept),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      dept ?? 'Unknown Department',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: _deptColor(dept),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Divider(height: 18),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  _deptMetricChip(
                                    'Total',
                                    stats['total'] ?? 0,
                                    Colors.indigo,
                                  ),
                                  _deptMetricChip(
                                    'Pending',
                                    stats['pending'] ?? 0,
                                    Colors.orange,
                                  ),
                                  _deptMetricChip(
                                    'In Progress',
                                    stats['in_progress'] ?? 0,
                                    Colors.purple,
                                  ),
                                  _deptMetricChip(
                                    'Resolved',
                                    stats['resolved'] ?? 0,
                                    Colors.green,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  OutlinedButton.icon(
                                    onPressed: () => _toggleStatus(admin),
                                    icon: Icon(
                                      isActive ? Icons.pause : Icons.play_arrow,
                                      size: 16,
                                    ),
                                    label: Text(
                                      isActive ? 'Suspend' : 'Activate',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: isActive
                                          ? Colors.orange
                                          : Colors.green,
                                      side: BorderSide(
                                        color: isActive
                                            ? Colors.orange
                                            : Colors.green,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  OutlinedButton.icon(
                                    onPressed: () => _removeAdmin(admin),
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 16,
                                    ),
                                    label: const Text(
                                      'Remove',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.red,
                                      side: const BorderSide(color: Colors.red),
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
        ),
      ],
    );
  }

  Widget _deptMetricChip(String label, int value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '$label: $value',
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _DeptSummaryChip extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  const _DeptSummaryChip(this.label, this.count, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$label: ', style: TextStyle(fontSize: 12, color: color)),
          Text(
            '$count',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
