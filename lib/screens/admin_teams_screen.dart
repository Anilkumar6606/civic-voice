import 'package:flutter/material.dart';
import '../utils/theme.dart';

class AdminTeamsScreen extends StatefulWidget {
  const AdminTeamsScreen({super.key});

  @override
  State<AdminTeamsScreen> createState() => _AdminTeamsScreenState();
}

class _AdminTeamsScreenState extends State<AdminTeamsScreen>
    with TickerProviderStateMixin {
  
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  
  String _selectedRole = 'all';
  String _selectedDepartment = 'all';
  String _selectedStatus = 'all';
  bool _showFilters = false;

  final List<Map<String, dynamic>> _teamMembers = [
    {
      'id': 'USR-001',
      'name': 'John Smith',
      'email': 'john.smith@cityworks.gov',
      'role': 'Department Head',
      'department': 'Public Works',
      'status': 'active',
      'joinDate': '2023-01-15',
      'lastLogin': '2024-01-16 09:30',
      'reportsAssigned': 15,
      'reportsCompleted': 12,
      'avatar': null,
      'permissions': ['manage_reports', 'assign_tasks', 'view_analytics'],
    },
    {
      'id': 'USR-002',
      'name': 'Sarah Johnson',
      'email': 'sarah.johnson@cityworks.gov',
      'role': 'Field Officer',
      'department': 'Public Works',
      'status': 'active',
      'joinDate': '2023-03-20',
      'lastLogin': '2024-01-16 08:45',
      'reportsAssigned': 8,
      'reportsCompleted': 7,
      'avatar': null,
      'permissions': ['manage_reports', 'update_status'],
    },
    {
      'id': 'USR-003',
      'name': 'Michael Brown',
      'email': 'michael.brown@cityworks.gov',
      'role': 'Administrator',
      'department': 'IT Department',
      'status': 'active',
      'joinDate': '2022-11-10',
      'lastLogin': '2024-01-16 10:15',
      'reportsAssigned': 0,
      'reportsCompleted': 0,
      'avatar': null,
      'permissions': ['full_access', 'manage_users', 'system_settings'],
    },
    {
      'id': 'USR-004',
      'name': 'Emily Davis',
      'email': 'emily.davis@cityworks.gov',
      'role': 'Field Officer',
      'department': 'Water Department',
      'status': 'inactive',
      'joinDate': '2023-06-05',
      'lastLogin': '2024-01-10 16:20',
      'reportsAssigned': 5,
      'reportsCompleted': 3,
      'avatar': null,
      'permissions': ['manage_reports', 'update_status'],
    },
    {
      'id': 'USR-005',
      'name': 'Robert Wilson',
      'email': 'robert.wilson@cityworks.gov',
      'role': 'Supervisor',
      'department': 'Traffic Department',
      'status': 'active',
      'joinDate': '2023-02-28',
      'lastLogin': '2024-01-16 07:30',
      'reportsAssigned': 12,
      'reportsCompleted': 10,
      'avatar': null,
      'permissions': ['manage_reports', 'assign_tasks', 'approve_resolutions'],
    },
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Team Management'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: 'Team Members'),
            Tab(text: 'Roles & Permissions'),
            Tab(text: 'Performance'),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () {
              setState(() => _showFilters = !_showFilters);
            },
            icon: const Icon(Icons.filter_list),
          ),
          IconButton(
            onPressed: _refreshTeam,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppTheme.primaryColor.withOpacity(0.1),
              Colors.white,
            ],
          ),
        ),
        child: Column(
          children: [
            if (_showFilters) _buildFilters(),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildTeamMembersTab(),
                  _buildRolesTab(),
                  _buildPerformanceTab(),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addTeamMember,
        backgroundColor: AppTheme.primaryColor,
        child: const Icon(Icons.person_add, color: Colors.white),
      ),
    );
  }

  Widget _buildFilters() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      decoration: const InputDecoration(
                        labelText: 'Search Team Members',
                        prefixIcon: Icon(Icons.search),
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (value) => _filterMembers(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: _clearFilters,
                    child: const Text('Clear'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final crossAxisCount = constraints.maxWidth > 768 ? 3 : 1;
                  return GridView.count(
                    crossAxisCount: crossAxisCount,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 3,
                    children: [
                      _buildFilterDropdown('Role', _selectedRole, [
                        'all', 'Administrator', 'Department Head', 'Supervisor', 'Field Officer'
                      ], (value) => setState(() => _selectedRole = value ?? 'all')),
                      _buildFilterDropdown('Department', _selectedDepartment, [
                        'all', 'Public Works', 'Water Department', 'Traffic Department', 'IT Department'
                      ], (value) => setState(() => _selectedDepartment = value ?? 'all')),
                      _buildFilterDropdown('Status', _selectedStatus, [
                        'all', 'active', 'inactive', 'pending'
                      ], (value) => setState(() => _selectedStatus = value ?? 'all')),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterDropdown(String label, String value, List<String> items, Function(String?) onChanged) {
    return DropdownButtonFormField<String>(
      value: value,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      items: items.map((item) => DropdownMenuItem(
        value: item,
        child: Text(item.toUpperCase()),
      )).toList(),
      onChanged: onChanged,
    );
  }

  Widget _buildTeamMembersTab() {
    return Column(
      children: [
        _buildTeamStats(),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth > 768) {
                return _buildMembersGrid();
              } else {
                return _buildMembersList();
              }
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTeamStats() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final crossAxisCount = constraints.maxWidth > 768 ? 4 : 2;
          return GridView.count(
            crossAxisCount: crossAxisCount,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.5,
            children: [
              _buildStatCard('Total Members', '${_teamMembers.length}', '+2', Colors.blue, Icons.people),
              _buildStatCard('Active', '${_teamMembers.where((m) => m['status'] == 'active').length}', '+1', Colors.green, Icons.check_circle),
              _buildStatCard('Departments', '4', '0', Colors.orange, Icons.business),
              _buildStatCard('Avg Performance', '87%', '+5%', Colors.purple, Icons.trending_up),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatCard(String title, String value, String change, Color color, IconData icon) {
    final isPositive = change.startsWith('+');
    final changeColor = isPositive ? Colors.green : Colors.red;
    
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 24),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: changeColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    change,
                    style: TextStyle(
                      color: changeColor,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMembersList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _teamMembers.length,
      itemBuilder: (context, index) => _buildMemberCard(_teamMembers[index]),
    );
  }

  Widget _buildMembersGrid() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: GridView.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 1.1,
        ),
        itemCount: _teamMembers.length,
        itemBuilder: (context, index) => _buildMemberCard(_teamMembers[index]),
      ),
    );
  }

  Widget _buildMemberCard(Map<String, dynamic> member) {
    Color statusColor = member['status'] == 'active' ? Colors.green : Colors.red;

    return Card(
      elevation: 4,
      child: InkWell(
        onTap: () => _showMemberDetails(member),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: AppTheme.primaryColor,
                    child: Text(
                      member['name'].split(' ').map((n) => n[0]).join(''),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          member['name'],
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          member['role'],
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      member['status'].toUpperCase(),
                      style: TextStyle(
                        fontSize: 10,
                        color: statusColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                member['department'],
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.email, size: 16, color: Colors.grey.shade600),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      member['email'],
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.assignment, size: 16, color: Colors.grey.shade600),
                  const SizedBox(width: 4),
                  Text(
                    'Assigned: ${member['reportsAssigned']}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'Completed: ${member['reportsCompleted']}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: member['reportsAssigned'] > 0 
                    ? member['reportsCompleted'] / member['reportsAssigned']
                    : 0,
                backgroundColor: Colors.grey.shade300,
                valueColor: AlwaysStoppedAnimation<Color>(
                  member['reportsCompleted'] / (member['reportsAssigned'] > 0 ? member['reportsAssigned'] : 1) > 0.8
                      ? Colors.green
                      : Colors.orange,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRolesTab() {
    final roles = [
      {
        'name': 'Administrator',
        'description': 'Full system access and user management',
        'permissions': ['full_access', 'manage_users', 'system_settings', 'view_analytics'],
        'count': 1,
        'color': Colors.red,
      },
      {
        'name': 'Department Head',
        'description': 'Manage department operations and staff',
        'permissions': ['manage_reports', 'assign_tasks', 'view_analytics', 'approve_resolutions'],
        'count': 1,
        'color': Colors.blue,
      },
      {
        'name': 'Supervisor',
        'description': 'Supervise field operations and approve work',
        'permissions': ['manage_reports', 'assign_tasks', 'approve_resolutions'],
        'count': 1,
        'color': Colors.orange,
      },
      {
        'name': 'Field Officer',
        'description': 'Handle field work and update report status',
        'permissions': ['manage_reports', 'update_status'],
        'count': 2,
        'color': Colors.green,
      },
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          const Text(
            'ROLES & PERMISSIONS',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          ...roles.map((role) => Card(
            elevation: 4,
            margin: const EdgeInsets.only(bottom: 16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: role['color'] as Color,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          role['name'] as String,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: (role['color'] as Color).withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${role['count']} member${role['count'] == 1 ? '' : 's'}',
                          style: TextStyle(
                            fontSize: 12,
                            color: role['color'] as Color,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    role['description'] as String,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Permissions:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: (role['permissions'] as List<String>).map((permission) =>
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          permission.replaceAll('_', ' ').toUpperCase(),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ).toList(),
                  ),
                ],
              ),
            ),
          )),
        ],
      ),
    );
  }

  Widget _buildPerformanceTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          const Text(
            'TEAM PERFORMANCE',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          ..._teamMembers.map((member) => Card(
            elevation: 4,
            margin: const EdgeInsets.only(bottom: 16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: AppTheme.primaryColor,
                        child: Text(
                          member['name'].split(' ').map((n) => n[0]).join(''),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              member['name'],
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '${member['role']} - ${member['department']}',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${member['reportsAssigned'] > 0 ? ((member['reportsCompleted'] / member['reportsAssigned']) * 100).toInt() : 0}%',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: (member['reportsCompleted'] / (member['reportsAssigned'] > 0 ? member['reportsAssigned'] : 1)) > 0.8
                              ? Colors.green
                              : Colors.orange,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Assigned',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            Text(
                              '${member['reportsAssigned']}',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Completed',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            Text(
                              '${member['reportsCompleted']}',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pending',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            Text(
                              '${member['reportsAssigned'] - member['reportsCompleted']}',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.orange,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Last Active',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            Text(
                              member['lastLogin'].split(' ')[0],
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: member['reportsAssigned'] > 0 
                        ? member['reportsCompleted'] / member['reportsAssigned']
                        : 0,
                    backgroundColor: Colors.grey.shade300,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      (member['reportsCompleted'] / (member['reportsAssigned'] > 0 ? member['reportsAssigned'] : 1)) > 0.8
                          ? Colors.green
                          : Colors.orange,
                    ),
                  ),
                ],
              ),
            ),
          )),
        ],
      ),
    );
  }

  void _filterMembers() {
    setState(() {});
  }

  void _clearFilters() {
    setState(() {
      _selectedRole = 'all';
      _selectedDepartment = 'all';
      _selectedStatus = 'all';
      _searchController.clear();
    });
  }

  void _refreshTeam() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Team data refreshed'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _addTeamMember() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Add Team Member feature coming soon'),
        backgroundColor: Colors.blue,
      ),
    );
  }

  void _showMemberDetails(Map<String, dynamic> member) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(member['name']),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('ID: ${member['id']}'),
              const SizedBox(height: 8),
              Text('Email: ${member['email']}'),
              const SizedBox(height: 8),
              Text('Role: ${member['role']}'),
              const SizedBox(height: 8),
              Text('Department: ${member['department']}'),
              const SizedBox(height: 8),
              Text('Status: ${member['status']}'),
              const SizedBox(height: 8),
              Text('Join Date: ${member['joinDate']}'),
              const SizedBox(height: 8),
              Text('Last Login: ${member['lastLogin']}'),
              const SizedBox(height: 12),
              const Text('Permissions:', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              ...member['permissions'].map<Widget>((permission) => 
                Text('• ${permission.replaceAll('_', ' ')}')),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _editMember(member);
            },
            child: const Text('Edit'),
          ),
        ],
      ),
    );
  }

  void _editMember(Map<String, dynamic> member) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Edit ${member['name']} feature coming soon'),
        backgroundColor: Colors.blue,
      ),
    );
  }
}