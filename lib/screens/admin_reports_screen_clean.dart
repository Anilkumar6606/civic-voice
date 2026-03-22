import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../utils/theme.dart';
import '../widgets/glassmorphism_background.dart';
import '../widgets/glassmorphism_container.dart';
import '../widgets/adaptive_card.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/responsive_container.dart';
import '../widgets/responsive_grid.dart';
import '../widgets/responsive_builder.dart';

class AdminReportsScreen extends StatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen>
    with TickerProviderStateMixin {
  
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  
  String _selectedFilter = 'all';
  String _selectedPriority = 'all';
  String _selectedDepartment = 'all';
  String _searchQuery = '';
  bool _isGridView = false;
  Set<String> _selectedReports = {};

  final List<Map<String, dynamic>> _allReports = [
    {
      'id': 'RPT-001',
      'title': 'Broken Street Light',
      'description': 'Street light on Main Street is not working properly, creating safety concerns for pedestrians.',
      'status': 'pending',
      'priority': 'high',
      'department': 'Public Works',
      'location': 'Main Street, Block A',
      'submittedBy': 'John Doe',
      'assignedTo': null,
      'createdAt': DateTime.now().subtract(const Duration(days: 2)),
      'updatedAt': null,
    },
    {
      'id': 'RPT-002',
      'title': 'Water Leakage',
      'description': 'Major water leakage near the community center causing flooding in the area.',
      'status': 'in_progress',
      'priority': 'urgent',
      'department': 'Water Department',
      'location': 'Community Center Area',
      'submittedBy': 'Jane Smith',
      'assignedTo': 'Water Dept Team',
      'createdAt': DateTime.now().subtract(const Duration(days: 1)),
      'updatedAt': DateTime.now().subtract(const Duration(hours: 6)),
    },
    {
      'id': 'RPT-003',
      'title': 'Garbage Collection Missed',
      'description': 'Garbage has not been collected for the past week in our neighborhood.',
      'status': 'resolved',
      'priority': 'medium',
      'department': 'Sanitation',
      'location': 'Pine Avenue',
      'submittedBy': 'Bob Johnson',
      'assignedTo': 'Sanitation Team',
      'createdAt': DateTime.now().subtract(const Duration(days: 5)),
      'updatedAt': DateTime.now().subtract(const Duration(days: 1)),
    },
    {
      'id': 'RPT-004',
      'title': 'Traffic Signal Malfunction',
      'description': 'Traffic signal at intersection is stuck on red, causing traffic jams.',
      'status': 'pending',
      'priority': 'urgent',
      'department': 'Traffic Department',
      'location': 'Oak & Elm Intersection',
      'submittedBy': 'Alice Brown',
      'assignedTo': null,
      'createdAt': DateTime.now().subtract(const Duration(hours: 8)),
      'updatedAt': null,
    },
    {
      'id': 'RPT-005',
      'title': 'Park Vandalism',
      'description': 'Playground equipment damaged by vandals, needs immediate attention.',
      'status': 'in_progress',
      'priority': 'medium',
      'department': 'Parks Department',
      'location': 'Central Park',
      'submittedBy': 'Mike Wilson',
      'assignedTo': 'Parks Maintenance',
      'createdAt': DateTime.now().subtract(const Duration(days: 3)),
      'updatedAt': DateTime.now().subtract(const Duration(hours: 12)),
    },
  ];

  @override
  void initState() {
    super.initState();
    _setupAnimations();
  }

  void _setupAnimations() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
    
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get _filteredReports {
    return _allReports.where((report) {
      bool matchesFilter = _selectedFilter == 'all' || report['status'] == _selectedFilter;
      bool matchesPriority = _selectedPriority == 'all' || report['priority'] == _selectedPriority;
      bool matchesDepartment = _selectedDepartment == 'all' || report['department'] == _selectedDepartment;
      bool matchesSearch = _searchQuery.isEmpty || 
          report['title'].toString().toLowerCase().contains(_searchQuery.toLowerCase()) ||
          report['description'].toString().toLowerCase().contains(_searchQuery.toLowerCase()) ||
          report['location'].toString().toLowerCase().contains(_searchQuery.toLowerCase());
      
      return matchesFilter && matchesPriority && matchesDepartment && matchesSearch;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GlassmorphismBackground(
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: ResponsiveBuilder(
              mobile: _buildMobileLayout(),
              tablet: _buildTabletLayout(),
              desktop: _buildDesktopLayout(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMobileLayout() {
    return Column(
      children: [
        _buildHeader(),
        _buildQuickStats(),
        _buildFilters(),
        Expanded(child: _buildReportsList()),
      ],
    );
  }

  Widget _buildTabletLayout() {
    return Column(
      children: [
        _buildHeader(),
        _buildQuickStats(),
        _buildFilters(),
        Expanded(child: _buildReportsList()),
      ],
    );
  }

  Widget _buildDesktopLayout() {
    return Column(
      children: [
        _buildHeader(),
        _buildQuickStats(),
        _buildFilters(),
        Expanded(
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: _buildReportsList(),
              ),
              const SizedBox(width: 20),
              Expanded(
                flex: 1,
                child: _buildSidePanel(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return ResponsiveContainer(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back, color: Colors.white),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Reports Management',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          IconButton(
            onPressed: () {
              setState(() => _isGridView = !_isGridView);
            },
            icon: Icon(
              _isGridView ? Icons.list : Icons.grid_view,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 8),
          if (_selectedReports.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.accentPrimary.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.accentPrimary),
              ),
              child: Text(
                '${_selectedReports.length} selected',
                style: const TextStyle(
                  color: AppTheme.accentPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildQuickStats() {
    final totalReports = _allReports.length;
    final pendingReports = _allReports.where((r) => r['status'] == 'pending').length;
    final inProgressReports = _allReports.where((r) => r['status'] == 'in_progress').length;
    final resolvedReports = _allReports.where((r) => r['status'] == 'resolved').length;

    return ResponsiveContainer(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ResponsiveGrid(
        mobileColumns: 2,
        tabletColumns: 4,
        desktopColumns: 4,
        children: [
          _buildStatCard('Total', totalReports.toString(), Colors.blue),
          _buildStatCard('Pending', pendingReports.toString(), Colors.orange),
          _buildStatCard('In Progress', inProgressReports.toString(), Colors.purple),
          _buildStatCard('Resolved', resolvedReports.toString(), Colors.green),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, Color color) {
    return AdaptiveCard(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              color: Colors.white.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return ResponsiveContainer(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Search Bar
          TextField(
            onChanged: (value) => setState(() => _searchQuery = value),
            decoration: InputDecoration(
              hintText: 'Search reports...',
              hintStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
              prefixIcon: Icon(Icons.search, color: Colors.white.withOpacity(0.7)),
              filled: true,
              fillColor: Colors.white.withOpacity(0.1),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.white.withOpacity(0.2)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.white.withOpacity(0.2)),
              ),
            ),
            style: const TextStyle(color: Colors.white),
          ),
          
          const SizedBox(height: 16),
          
          // Filter Row
          ResponsiveLayout.isMobile(context)
              ? Column(
                  children: [
                    _buildFilterDropdown('Status', _selectedFilter, ['all', 'pending', 'in_progress', 'resolved'], (value) {
                      setState(() => _selectedFilter = value ?? 'all');
                    }),
                    const SizedBox(height: 8),
                    _buildFilterDropdown('Priority', _selectedPriority, ['all', 'urgent', 'high', 'medium', 'low'], (value) {
                      setState(() => _selectedPriority = value ?? 'all');
                    }),
                    const SizedBox(height: 8),
                    _buildFilterDropdown('Department', _selectedDepartment, [
                      'all', 'Public Works', 'Water Department', 'Traffic Department', 
                      'Parks Department', 'Code Enforcement', 'Sanitation'
                    ], (value) {
                      setState(() => _selectedDepartment = value ?? 'all');
                    }),
                  ],
                )
              : Row(
                  children: [
                    Expanded(
                      child: _buildFilterDropdown('Status', _selectedFilter, ['all', 'pending', 'in_progress', 'resolved'], (value) {
                        setState(() => _selectedFilter = value ?? 'all');
                      }),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildFilterDropdown('Priority', _selectedPriority, ['all', 'urgent', 'high', 'medium', 'low'], (value) {
                        setState(() => _selectedPriority = value ?? 'all');
                      }),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildFilterDropdown('Department', _selectedDepartment, [
                        'all', 'Public Works', 'Water Department', 'Traffic Department', 
                        'Parks Department', 'Code Enforcement', 'Sanitation'
                      ], (value) {
                        setState(() => _selectedDepartment = value ?? 'all');
                      }),
                    ),
                    const SizedBox(width: 12),
                    if (_selectedReports.isNotEmpty) _buildBulkActions(),
                  ],
                ),
        ],
      ),
    );
  }

  Widget _buildFilterDropdown(String label, String value, List<String> items, Function(String?) onChanged) {
    return GlassmorphismContainer(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          hint: Text(label, style: const TextStyle(color: Colors.white)),
          dropdownColor: const Color(0xFF1E1B4B),
          style: const TextStyle(color: Colors.white),
          onChanged: onChanged,
          items: items.map((item) => DropdownMenuItem(
            value: item,
            child: Text(item == 'all' ? 'All ${label}s' : item.toUpperCase()),
          )).toList(),
        ),
      ),
    );
  }

  Widget _buildBulkActions() {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert, color: Colors.white),
      color: const Color(0xFF1E1B4B),
      onSelected: (value) {
        switch (value) {
          case 'assign':
            _showBulkAssignDialog();
            break;
          case 'status':
            _showBulkStatusDialog();
            break;
          case 'delete':
            _showBulkDeleteDialog();
            break;
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'assign',
          child: Row(
            children: [
              Icon(Icons.person_add, color: Colors.white),
              SizedBox(width: 8),
              Text('Bulk Assign', style: TextStyle(color: Colors.white)),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'status',
          child: Row(
            children: [
              Icon(Icons.update, color: Colors.white),
              SizedBox(width: 8),
              Text('Update Status', style: TextStyle(color: Colors.white)),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'delete',
          child: Row(
            children: [
              Icon(Icons.delete, color: Colors.red),
              SizedBox(width: 8),
              Text('Delete Reports', style: TextStyle(color: Colors.red)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildReportsList() {
    final filteredReports = _filteredReports;
    
    if (filteredReports.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off,
              size: 64,
              color: Colors.white.withOpacity(0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'No reports found',
              style: TextStyle(
                fontSize: 18,
                color: Colors.white.withOpacity(0.7),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Try adjusting your search or filters',
              style: TextStyle(
                fontSize: 14,
                color: Colors.white.withOpacity(0.5),
              ),
            ),
          ],
        ),
      );
    }

    return ResponsiveContainer(
      child: _isGridView ? _buildGridView(filteredReports) : _buildListView(filteredReports),
    );
  }

  Widget _buildListView(List<Map<String, dynamic>> reports) {
    return ListView.separated(
      itemCount: reports.length,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final report = reports[index];
        return _buildReportListItem(report);
      },
    );
  }

  Widget _buildGridView(List<Map<String, dynamic>> reports) {
    return GridView.builder(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: ResponsiveLayout.isMobile(context) ? 1 : ResponsiveLayout.isTablet(context) ? 2 : 3,
        childAspectRatio: 1.2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: reports.length,
      itemBuilder: (context, index) {
        final report = reports[index];
        return _buildReportGridItem(report);
      },
    );
  }

  Widget _buildReportListItem(Map<String, dynamic> report) {
    final isSelected = _selectedReports.contains(report['id']);
    
    return Container(
      decoration: BoxDecoration(
        color: isSelected 
            ? AppTheme.accentPrimary.withOpacity(0.1)
            : Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected 
              ? AppTheme.accentPrimary
              : Colors.white.withOpacity(0.1),
          width: isSelected ? 2 : 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _showReportDetails(report),
          onLongPress: () => _toggleReportSelection(report['id']),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (_selectedReports.isNotEmpty)
                      Checkbox(
                        value: isSelected,
                        onChanged: (value) => _toggleReportSelection(report['id']),
                        activeColor: AppTheme.accentPrimary,
                      ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                report['id'],
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.accentPrimary,
                                ),
                              ),
                              const Spacer(),
                              _buildPriorityBadge(report['priority']),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            report['title'],
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 12),
                
                Text(
                  report['description'],
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withOpacity(0.8),
                    height: 1.4,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                
                const SizedBox(height: 12),
                
                Row(
                  children: [
                    Icon(Icons.location_on, size: 14, color: Colors.white.withOpacity(0.6)),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        report['location'],
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withOpacity(0.6),
                        ),
                      ),
                    ),
                    Icon(Icons.business, size: 14, color: Colors.white.withOpacity(0.6)),
                    const SizedBox(width: 4),
                    Text(
                      report['department'],
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 16),
                
                Row(
                  children: [
                    _buildStatusBadge(report['status']),
                    const Spacer(),
                    Text(
                      _formatDate(report['createdAt']),
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withOpacity(0.5),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReportGridItem(Map<String, dynamic> report) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _showReportDetails(report),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      report['id'],
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.accentPrimary,
                      ),
                    ),
                    const Spacer(),
                    _buildPriorityBadge(report['priority']),
                  ],
                ),
                
                const SizedBox(height: 8),
                
                Text(
                  report['title'],
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                
                const SizedBox(height: 8),
                
                Text(
                  report['description'],
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withOpacity(0.7),
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                
                const Spacer(),
                
                Row(
                  children: [
                    _buildStatusBadge(report['status']),
                    const Spacer(),
                  ],
                ),
                
                const SizedBox(height: 8),
                
                Text(
                  _formatDate(report['createdAt']),
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.white.withOpacity(0.5),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSidePanel() {
    return Column(
      children: [
        _buildReportsByStatus(),
        const SizedBox(height: 20),
        _buildReportsByPriority(),
        const SizedBox(height: 20),
        _buildRecentActivity(),
      ],
    );
  }

  Widget _buildReportsByStatus() {
    final statusData = {
      'Pending': _allReports.where((r) => r['status'] == 'pending').length,
      'In Progress': _allReports.where((r) => r['status'] == 'in_progress').length,
      'Resolved': _allReports.where((r) => r['status'] == 'resolved').length,
    };

    return AdaptiveCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Reports by Status',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 200,
            child: PieChart(
              PieChartData(
                sections: statusData.entries.map((entry) {
                  Color color;
                  switch (entry.key) {
                    case 'Pending':
                      color = Colors.orange;
                      break;
                    case 'In Progress':
                      color = Colors.blue;
                      break;
                    case 'Resolved':
                      color = Colors.green;
                      break;
                    default:
                      color = Colors.grey;
                  }
                  return PieChartSectionData(
                    value: entry.value.toDouble(),
                    title: '${entry.value}',
                    color: color,
                    radius: 60,
                    titleStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  );
                }).toList(),
                sectionsSpace: 2,
                centerSpaceRadius: 40,
              ),
            ),
          ),
          const SizedBox(height: 16),
          ...statusData.entries.map((entry) {
            Color color;
            switch (entry.key) {
              case 'Pending':
                color = Colors.orange;
                break;
              case 'In Progress':
                color = Colors.blue;
                break;
              case 'Resolved':
                color = Colors.green;
                break;
              default:
                color = Colors.grey;
            }
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    entry.key,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 12,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${entry.value}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildReportsByPriority() {
    final priorityData = {
      'Urgent': _allReports.where((r) => r['priority'] == 'urgent').length,
      'High': _allReports.where((r) => r['priority'] == 'high').length,
      'Medium': _allReports.where((r) => r['priority'] == 'medium').length,
      'Low': _allReports.where((r) => r['priority'] == 'low').length,
    };

    return AdaptiveCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Reports by Priority',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          ...priorityData.entries.map((entry) {
            Color color;
            switch (entry.key) {
              case 'Urgent':
                color = Colors.red;
                break;
              case 'High':
                color = Colors.orange;
                break;
              case 'Medium':
                color = Colors.yellow;
                break;
              case 'Low':
                color = Colors.green;
                break;
              default:
                color = Colors.grey;
            }
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      entry.key,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: 14,
                      ),
                    ),
                  ),
                  Container(
                    width: 100,
                    height: 20,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: entry.value / _allReports.length,
                      child: Container(
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${entry.value}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildRecentActivity() {
    final recentReports = _allReports
        .where((r) => r['updatedAt'] != null)
        .toList()
      ..sort((a, b) => (b['updatedAt'] as DateTime).compareTo(a['updatedAt'] as DateTime));

    return AdaptiveCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Recent Activity',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          ...recentReports.take(5).map((report) {
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _getStatusColor(report['status']),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          report['title'],
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          _formatDate(report['updatedAt']),
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.5),
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color = _getStatusColor(status);
    String label = status.toUpperCase().replaceAll('_', ' ');
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildPriorityBadge(String priority) {
    Color color;
    switch (priority) {
      case 'urgent':
        color = Colors.red;
        break;
      case 'high':
        color = Colors.orange;
        break;
      case 'medium':
        color = Colors.yellow;
        break;
      case 'low':
        color = Colors.green;
        break;
      default:
        color = Colors.grey;
    }
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        priority.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending':
        return Colors.orange;
      case 'in_progress':
        return Colors.blue;
      case 'resolved':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);
    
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

  void _toggleReportSelection(String reportId) {
    setState(() {
      if (_selectedReports.contains(reportId)) {
        _selectedReports.remove(reportId);
      } else {
        _selectedReports.add(reportId);
      }
    });
  }

  void _showReportDetails(Map<String, dynamic> report) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1B4B),
        title: Text(
          report['title'],
          style: const TextStyle(color: Colors.white),
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetailRow('Report ID', report['id']),
              _buildDetailRow('Status', report['status']),
              _buildDetailRow('Priority', report['priority']),
              _buildDetailRow('Department', report['department']),
              _buildDetailRow('Location', report['location']),
              _buildDetailRow('Description', report['description']),
              _buildDetailRow('Submitted By', report['submittedBy']),
              _buildDetailRow('Created', _formatDate(report['createdAt'])),
              if (report['assignedTo'] != null)
                _buildDetailRow('Assigned To', report['assignedTo']),
              if (report['updatedAt'] != null)
                _buildDetailRow('Last Updated', _formatDate(report['updatedAt'])),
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
              _showUpdateStatusDialog(report);
            },
            child: const Text('Update Status'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  void _showBulkAssignDialog() {
    String? selectedDepartment;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1B4B),
        title: const Text(
          'Bulk Assign Reports',
          style: TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Assign ${_selectedReports.length} selected reports to:',
              style: TextStyle(color: Colors.white.withOpacity(0.8)),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: selectedDepartment,
              dropdownColor: const Color(0xFF1E1B4B),
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Department',
                labelStyle: TextStyle(color: Colors.white),
                border: OutlineInputBorder(),
              ),
              items: [
                'Public Works',
                'Water Department',
                'Traffic Department',
                'Parks Department',
                'Code Enforcement',
                'Sanitation'
              ].map((dept) => DropdownMenuItem(
                value: dept,
                child: Text(dept),
              )).toList(),
              onChanged: (value) {
                selectedDepartment = value;
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (selectedDepartment != null) {
                _bulkAssignReports(selectedDepartment!);
                Navigator.of(context).pop();
              }
            },
            child: const Text('Assign'),
          ),
        ],
      ),
    );
  }

  void _showBulkStatusDialog() {
    String? selectedStatus;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1B4B),
        title: const Text(
          'Bulk Update Status',
          style: TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Update ${_selectedReports.length} selected reports to:',
              style: TextStyle(color: Colors.white.withOpacity(0.8)),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: selectedStatus,
              dropdownColor: const Color(0xFF1E1B4B),
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Status',
                labelStyle: TextStyle(color: Colors.white),
                border: OutlineInputBorder(),
              ),
              items: ['pending', 'in_progress', 'resolved', 'rejected']
                  .map((status) => DropdownMenuItem(
                value: status,
                child: Text(status.toUpperCase().replaceAll('_', ' ')),
              )).toList(),
              onChanged: (value) {
                selectedStatus = value;
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (selectedStatus != null) {
                _bulkUpdateStatus(selectedStatus!);
                Navigator.of(context).pop();
              }
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  void _showBulkDeleteDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1B4B),
        title: const Text(
          'Delete Reports',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Are you sure you want to delete ${_selectedReports.length} selected reports? This action cannot be undone.',
          style: TextStyle(color: Colors.white.withOpacity(0.8)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              _bulkDeleteReports();
              Navigator.of(context).pop();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showUpdateStatusDialog(Map<String, dynamic> report) {
    String? selectedStatus = report['status'];
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1B4B),
        title: const Text(
          'Update Status',
          style: TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Update status for: ${report['title']}',
              style: TextStyle(color: Colors.white.withOpacity(0.8)),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: selectedStatus,
              dropdownColor: const Color(0xFF1E1B4B),
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Status',
                labelStyle: TextStyle(color: Colors.white),
                border: OutlineInputBorder(),
              ),
              items: ['pending', 'in_progress', 'resolved', 'rejected']
                  .map((status) => DropdownMenuItem(
                value: status,
                child: Text(status.toUpperCase().replaceAll('_', ' ')),
              )).toList(),
              onChanged: (value) {
                selectedStatus = value;
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (selectedStatus != null) {
                _updateReportStatus(report, selectedStatus!);
                Navigator.of(context).pop();
              }
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }

  void _bulkAssignReports(String department) {
    setState(() {
      for (String reportId in _selectedReports) {
        final reportIndex = _allReports.indexWhere((r) => r['id'] == reportId);
        if (reportIndex != -1) {
          _allReports[reportIndex]['assignedTo'] = department;
          _allReports[reportIndex]['updatedAt'] = DateTime.now();
        }
      }
      _selectedReports.clear();
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Reports assigned to $department'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _bulkUpdateStatus(String status) {
    setState(() {
      for (String reportId in _selectedReports) {
        final reportIndex = _allReports.indexWhere((r) => r['id'] == reportId);
        if (reportIndex != -1) {
          _allReports[reportIndex]['status'] = status;
          _allReports[reportIndex]['updatedAt'] = DateTime.now();
        }
      }
      _selectedReports.clear();
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Reports updated to ${status.toUpperCase().replaceAll('_', ' ')}'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _bulkDeleteReports() {
    setState(() {
      _allReports.removeWhere((report) => _selectedReports.contains(report['id']));
      _selectedReports.clear();
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Selected reports deleted'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _updateReportStatus(Map<String, dynamic> report, String newStatus) {
    setState(() {
      final reportIndex = _allReports.indexWhere((r) => r['id'] == report['id']);
      if (reportIndex != -1) {
        _allReports[reportIndex]['status'] = newStatus;
        _allReports[reportIndex]['updatedAt'] = DateTime.now();
      }
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Report status updated to ${newStatus.toUpperCase().replaceAll('_', ' ')}'),
        backgroundColor: Colors.green,
      ),
    );
  }
}