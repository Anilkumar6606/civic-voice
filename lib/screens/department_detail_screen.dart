import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../utils/constants.dart';

/// Detailed view of a specific department
/// Shows department info, reports, and admin contacts
class DepartmentDetailScreen extends StatefulWidget {
  final Department department;

  const DepartmentDetailScreen({
    required this.department,
    Key? key,
  }) : super(key: key);

  @override
  State<DepartmentDetailScreen> createState() => _DepartmentDetailScreenState();
}

class _DepartmentDetailScreenState extends State<DepartmentDetailScreen> {
  late final Supabase _supabase;
  List<Map<String, dynamic>> _reports = [];
  List<Map<String, dynamic>> _admins = [];
  bool _isLoading = true;
  String _selectedTab = 'reports'; // 'reports' or 'admins'

  @override
  void initState() {
    super.initState();
    _supabase = Supabase.instance;
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      setState(() => _isLoading = true);

      // Load reports for this department
      final reportsData = await _supabase.client
          .from('reports')
          .select()
          .eq('category', widget.department.displayName)
          .order('created_at', ascending: false)
          .limit(50);

      // Load admins for this department
      final adminsData = await _supabase.client
          .from('department_admins')
          .select()
          .eq('department', widget.department.displayName);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Header
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            backgroundColor: widget.department.primaryColor,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                widget.department.displayName,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      widget.department.primaryColor,
                      widget.department.primaryColor.withOpacity(0.7),
                    ],
                  ),
                ),
                child: Center(
                  child: Text(
                    widget.department.icon,
                    style: const TextStyle(fontSize: 64),
                  ),
                ),
              ),
            ),
          ),

          // Tabs
          SliverToBoxAdapter(
            child: Container(
              color: Colors.white,
              child: Row(
                children: [
                  Expanded(
                    child: _buildTabButton(
                      'Reports',
                      'reports',
                      _reports.length,
                    ),
                  ),
                  Expanded(
                    child: _buildTabButton(
                      'Admins',
                      'admins',
                      _admins.length,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Content
          if (_isLoading)
            SliverFillRemaining(
              child: Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(
                    widget.department.primaryColor,
                  ),
                ),
              ),
            )
          else if (_selectedTab == 'reports')
            _buildReportsSection()
          else
            _buildAdminsSection(),
        ],
      ),
    );
  }

  Widget _buildTabButton(
    String label,
    String tabId,
    int count,
  ) {
    final isSelected = _selectedTab == tabId;
    return GestureDetector(
      onTap: () => setState(() => _selectedTab = tabId),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isSelected
                  ? widget.department.primaryColor
                  : Colors.transparent,
              width: 3,
            ),
          ),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected
                    ? widget.department.primaryColor
                    : Colors.grey[600],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              count.toString(),
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[500],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportsSection() {
    if (_reports.isEmpty) {
      return SliverFillRemaining(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.inbox_outlined,
                size: 48,
                color: Colors.grey[400],
              ),
              const SizedBox(height: 12),
              Text(
                'No reports yet',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final report = _reports[index];
          return _ReportCard(
            report: report,
            departmentColor: widget.department.primaryColor,
          );
        },
        childCount: _reports.length,
      ),
    );
  }

  Widget _buildAdminsSection() {
    if (_admins.isEmpty) {
      return SliverFillRemaining(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.people_outline,
                size: 48,
                color: Colors.grey[400],
              ),
              const SizedBox(height: 12),
              Text(
                'No admins assigned',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final admin = _admins[index];
          return _AdminCard(
            admin: admin,
            departmentColor: widget.department.primaryColor,
          );
        },
        childCount: _admins.length,
      ),
    );
  }
}

// Report Card Widget
class _ReportCard extends StatelessWidget {
  final Map<String, dynamic> report;
  final Color departmentColor;

  const _ReportCard({
    required this.report,
    required this.departmentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Card(
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title
              Text(
                report['title'] ?? 'No Title',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),

              const SizedBox(height: 8),

              // Description
              Text(
                report['description'] ?? 'No description',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[700],
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),

              const SizedBox(height: 8),

              // Footer Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Status
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: departmentColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      (report['status'] ?? 'submitted').toString(),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: departmentColor,
                      ),
                    ),
                  ),

                  // Reported By
                  Text(
                    'By: ${report['user_name'] ?? 'Unknown'}',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Admin Card Widget
class _AdminCard extends StatelessWidget {
  final Map<String, dynamic> admin;
  final Color departmentColor;

  const _AdminCard({
    required this.admin,
    required this.departmentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Card(
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Avatar
              CircleAvatar(
                backgroundColor: departmentColor,
                child: Text(
                  (admin['full_name'] ?? 'A')[0].toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              const SizedBox(width: 12),

              // Admin Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      admin['full_name'] ?? 'No Name',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      admin['email'] ?? 'No Email',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),

              // Status
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: (admin['status'] ?? '') == 'active'
                      ? Colors.green.withOpacity(0.1)
                      : Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  admin['status'] ?? 'inactive',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: (admin['status'] ?? '') == 'active'
                        ? Colors.green
                        : Colors.red,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
