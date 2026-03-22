import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../utils/constants.dart';
import '../widgets/glassmorphism_widgets.dart';

class AdminCompleteDashboard extends StatefulWidget {
  const AdminCompleteDashboard({super.key});

  @override
  State<AdminCompleteDashboard> createState() => _AdminCompleteDashboardState();
}

class _AdminCompleteDashboardState extends State<AdminCompleteDashboard>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final supabase = Supabase.instance.client;

  List<Map<String, dynamic>> _allUsers = [];
  List<Map<String, dynamic>> _allReports = [];
  List<Map<String, dynamic>> _departmentAdmins = [];
  bool _isLoading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadAllData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAllData() async {
    setState(() => _isLoading = true);
    try {
      // Load all users from profiles
      final usersData = await supabase
          .from('profiles')
          .select()
          .order('created_at', ascending: false);
      print('✅ Loaded ${usersData.length} users');

      // Load all reports
      final reportsData = await supabase
          .from('reports')
          .select()
          .order('created_at', ascending: false);
      print('✅ Loaded ${reportsData.length} reports');

      // Load department admins
      final adminsData = await supabase
          .from('department_admins')
          .select()
          .order('created_at', ascending: false);
      print('✅ Loaded ${adminsData.length} department admins');

      setState(() {
        _allUsers = List<Map<String, dynamic>>.from(usersData);
        _allReports = List<Map<String, dynamic>>.from(reportsData);
        _departmentAdmins = List<Map<String, dynamic>>.from(adminsData);
        _isLoading = false;
      });
    } catch (e) {
      print('❌ Error loading data: $e');
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error loading data: $e')));
      }
    }
  }

  List<Map<String, dynamic>> _getFilteredUsers() {
    if (_searchQuery.isEmpty) return _allUsers;
    return _allUsers
        .where(
          (user) =>
              (user['email']?.toString().toLowerCase().contains(_searchQuery) ??
                  false) ||
              (user['full_name']?.toString().toLowerCase().contains(
                    _searchQuery,
                  ) ??
                  false) ||
              (user['id']?.toString().toLowerCase().contains(_searchQuery) ??
                  false),
        )
        .toList();
  }

  List<Map<String, dynamic>> _getFilteredReports() {
    if (_searchQuery.isEmpty) return _allReports;
    return _allReports
        .where(
          (report) =>
              (report['title']?.toString().toLowerCase().contains(
                    _searchQuery,
                  ) ??
                  false) ||
              (report['category']?.toString().toLowerCase().contains(
                    _searchQuery,
                  ) ??
                  false) ||
              (report['user_name']?.toString().toLowerCase().contains(
                    _searchQuery,
                  ) ??
                  false),
        )
        .toList();
  }

  List<Map<String, dynamic>> _getFilteredAdmins() {
    if (_searchQuery.isEmpty) return _departmentAdmins;
    return _departmentAdmins
        .where(
          (admin) =>
              (admin['email']?.toString().toLowerCase().contains(
                    _searchQuery,
                  ) ??
                  false) ||
              (admin['department']?.toString().toLowerCase().contains(
                    _searchQuery,
                  ) ??
                  false) ||
              (admin['full_name']?.toString().toLowerCase().contains(
                    _searchQuery,
                  ) ??
                  false),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard - Complete User Data'),
        elevation: 0,
        backgroundColor: const Color(0xFF667eea),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadAllData,
            tooltip: 'Refresh Data',
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Container(
            padding: const EdgeInsets.all(16),
            color: const Color(0xFF667eea),
            child: TextField(
              onChanged: (value) =>
                  setState(() => _searchQuery = value.toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Search across all data...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.all(16),
              ),
            ),
          ),

          // Tab Bar
          Container(
            color: const Color(0xFF667eea),
            child: TabBar(
              controller: _tabController,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              indicatorColor: Colors.white,
              tabs: [
                Tab(
                  text: 'Users (${_allUsers.length})',
                  icon: const Icon(Icons.people),
                ),
                Tab(
                  text: 'Reports (${_allReports.length})',
                  icon: const Icon(Icons.assignment),
                ),
                Tab(
                  text: 'Dept Admins (${_departmentAdmins.length})',
                  icon: const Icon(Icons.admin_panel_settings),
                ),
                Tab(text: 'Summary', icon: const Icon(Icons.analytics)),
              ],
            ),
          ),

          // Tab Content
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : TabBarView(
                    controller: _tabController,
                    children: [
                      _buildUsersTab(),
                      _buildReportsTab(),
                      _buildAdminsTab(),
                      _buildSummaryTab(),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildUsersTab() {
    final users = _getFilteredUsers();
    return users.isEmpty
        ? const Center(child: Text('No users found'))
        : SingleChildScrollView(
            scrollDirection: Axis.vertical,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('Email')),
                  DataColumn(label: Text('Name')),
                  DataColumn(label: Text('ID')),
                  DataColumn(label: Text('Designation')),
                  DataColumn(label: Text('Created At')),
                  DataColumn(label: Text('Reward Points')),
                  DataColumn(label: Text('Status')),
                ],
                rows: users.map((user) {
                  final createdAt = user['created_at'] != null
                      ? DateTime.parse(
                          user['created_at'] as String,
                        ).toString().split('.')[0]
                      : 'N/A';
                  return DataRow(
                    cells: [
                      DataCell(
                        Text(
                          user['email'] ?? 'N/A',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      DataCell(
                        Text(
                          user['full_name'] ?? 'N/A',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      DataCell(
                        Text(
                          (user['id'] as String?)?.substring(0, 8) ?? 'N/A',
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                      DataCell(
                        Text(
                          user['designation'] ?? 'User',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      DataCell(
                        Text(createdAt, style: const TextStyle(fontSize: 11)),
                      ),
                      DataCell(
                        Text(
                          '${user['reward_points'] ?? 0}',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: (user['is_banned'] ?? false)
                                ? Colors.red
                                : Colors.green,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            (user['is_banned'] ?? false) ? 'Banned' : 'Active',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          );
  }

  Widget _buildReportsTab() {
    final reports = _getFilteredReports();
    return reports.isEmpty
        ? const Center(child: Text('No reports found'))
        : SingleChildScrollView(
            scrollDirection: Axis.vertical,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('Title')),
                  DataColumn(label: Text('Category')),
                  DataColumn(label: Text('Reported By')),
                  DataColumn(label: Text('Status')),
                  DataColumn(label: Text('Priority')),
                  DataColumn(label: Text('Created At')),
                  DataColumn(label: Text('Address')),
                ],
                rows: reports.map((report) {
                  final createdAt = report['created_at'] != null
                      ? DateTime.parse(
                          report['created_at'] as String,
                        ).toString().split('.')[0]
                      : 'N/A';
                  return DataRow(
                    cells: [
                      DataCell(
                        Text(
                          report['title'] ?? 'N/A',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      DataCell(
                        Text(
                          report['category'] ?? 'N/A',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      DataCell(
                        Text(
                          report['user_name'] ?? 'N/A',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _getStatusColor(report['status']),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            report['status'] ?? 'N/A',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ),
                      DataCell(
                        Text(
                          report['priority'] ?? 'N/A',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      DataCell(
                        Text(createdAt, style: const TextStyle(fontSize: 11)),
                      ),
                      DataCell(
                        Text(
                          report['address'] ?? 'N/A',
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          );
  }

  Widget _buildAdminsTab() {
    final admins = _getFilteredAdmins();
    return admins.isEmpty
        ? const Center(child: Text('No department admins found'))
        : SingleChildScrollView(
            scrollDirection: Axis.vertical,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('Email')),
                  DataColumn(label: Text('Name')),
                  DataColumn(label: Text('Department')),
                  DataColumn(label: Text('Status')),
                  DataColumn(label: Text('Created At')),
                  DataColumn(label: Text('User ID')),
                ],
                rows: admins.map((admin) {
                  final createdAt = admin['created_at'] != null
                      ? DateTime.parse(
                          admin['created_at'] as String,
                        ).toString().split('.')[0]
                      : 'N/A';
                  return DataRow(
                    cells: [
                      DataCell(
                        Text(
                          admin['email'] ?? 'N/A',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      DataCell(
                        Text(
                          admin['full_name'] ?? 'N/A',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      DataCell(
                        Text(
                          admin['department'] ?? 'N/A',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: admin['status'] == 'active'
                                ? Colors.green
                                : Colors.orange,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            admin['status'] ?? 'N/A',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ),
                      DataCell(
                        Text(createdAt, style: const TextStyle(fontSize: 11)),
                      ),
                      DataCell(
                        Text(
                          (admin['user_id'] as String?)?.substring(0, 8) ??
                              'N/A',
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          );
  }

  Widget _buildSummaryTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Statistics Cards
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          children: [
            _buildStatCard(
              'Total Users',
              _allUsers.length.toString(),
              Icons.people,
              Colors.blue,
            ),
            _buildStatCard(
              'Total Reports',
              _allReports.length.toString(),
              Icons.assignment,
              Colors.green,
            ),
            _buildStatCard(
              'Department Admins',
              _departmentAdmins.length.toString(),
              Icons.admin_panel_settings,
              Colors.purple,
            ),
            _buildStatCard(
              'Active Departments',
              _departmentAdmins
                  .map((a) => a['department'])
                  .toSet()
                  .length
                  .toString(),
              Icons.domain,
              Colors.orange,
            ),
          ],
        ),

        const SizedBox(height: 24),

        // Reports by Status
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Reports by Status',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ..._buildReportStatusBreakdown(),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // Reports by Department
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Reports by Department',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ..._buildReportDepartmentBreakdown(),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // User Statistics
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'User Statistics',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Text(
                '👥 Total Users: ${_allUsers.length}',
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 8),
              Text(
                '🔴 Banned Users: ${_allUsers.where((u) => u['is_banned'] ?? false).length}',
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 8),
              Text(
                '⭐ Total Reward Points: ${_allUsers.fold<int>(0, (sum, u) => sum + (u['reward_points'] ?? 0))}',
                style: const TextStyle(fontSize: 14),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 48, color: color),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(fontSize: 12, color: Colors.grey),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  List<Widget> _buildReportStatusBreakdown() {
    final statusMap = <String, int>{};
    for (var report in _allReports) {
      final status = report['status'] ?? 'unknown';
      statusMap[status] = (statusMap[status] ?? 0) + 1;
    }

    return statusMap.entries
        .map(
          (entry) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(entry.key, style: const TextStyle(fontSize: 14)),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _getStatusColor(entry.key),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '${entry.value}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        )
        .toList();
  }

  List<Widget> _buildReportDepartmentBreakdown() {
    final deptMap = <String, int>{};
    for (var report in _allReports) {
      final dept = report['category'] ?? 'unknown';
      deptMap[dept] = (deptMap[dept] ?? 0) + 1;
    }

    return deptMap.entries
        .map(
          (entry) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(entry.key, style: const TextStyle(fontSize: 14)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.blue,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '${entry.value}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        )
        .toList();
  }

  Color _getStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'submitted':
        return Colors.orange;
      case 'in_progress':
      case 'inprogress':
        return Colors.blue;
      case 'resolved':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}
