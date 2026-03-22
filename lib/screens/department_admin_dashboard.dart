import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/department_admin.dart';
import '../models/admin_request.dart';
import '../models/report.dart';
import '../widgets/glassmorphism_widgets.dart';
import '../utils/theme.dart';
import '../utils/responsive_layout.dart';
import '../utils/constants.dart';
import '../services/auth_service.dart';
import '../services/supabase_service.dart';
import 'admin_reports_screen.dart';
import 'admin_teams_screen.dart';
import 'admin_analytics_screen.dart';
import 'admin_settings_screen.dart';
import 'admin_report_detail_screen.dart';

class DepartmentAdminDashboard extends StatefulWidget {
  const DepartmentAdminDashboard({super.key});

  @override
  State<DepartmentAdminDashboard> createState() =>
      _DepartmentAdminDashboardState();
}

class _DepartmentAdminDashboardState extends State<DepartmentAdminDashboard>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  DepartmentAdmin? _currentAdmin;
  String _selectedReportFilter = 'all';
  bool _isLoading = true;
  List<Report> _reports = [];

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _loadDepartmentAdminData();
  }

  void _setupAnimations() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: Curves.easeOutCubic,
          ),
        );

    _animationController.forward();
  }

  Future<void> _loadDepartmentAdminData() async {
    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final user = authService.currentUser;
      if (user == null) return;

      // Try to fetch department admin data from database
      try {
        final response = await Supabase.instance.client
            .from('department_admins')
            .select()
            .eq('user_id', user.id)
            .eq('status', 'active')
            .maybeSingle();

        if (response != null) {
          // Load from database
          setState(() {
            _currentAdmin = DepartmentAdmin(
              id: response['id'] ?? 'admin_001',
              userId: user.id,
              email: response['email'] ?? user.email ?? '',
              fullName:
                  response['full_name'] ??
                  user.userMetadata?['full_name'] ??
                  'Admin User',
              department: response['department'] ?? 'General',
              role: 'Department Admin',
              permissions: [
                'view_reports',
                'update_reports',
                'manage_department',
              ],
              status: response['status'] ?? 'active',
              createdAt:
                  DateTime.tryParse(response['created_at'] ?? '') ??
                  DateTime.now(),
              createdBy: 'super_admin',
              phoneNumber: user.userMetadata?['phone'],
              employeeId: response['employee_id'] ?? 'EMP001',
            );
          });
          debugPrint(
            '✅ Loaded department admin from database: ${_currentAdmin!.department}',
          );
        } else {
          // No department admin record found - use fallback
          setState(() {
            _currentAdmin = DepartmentAdmin(
              id: 'admin_temp',
              userId: user.id,
              email: user.email ?? '',
              fullName: user.userMetadata?['full_name'] ?? 'Admin User',
              department: user.userMetadata?['department'] ?? 'General',
              role: 'Department Admin',
              permissions: [
                'view_reports',
                'update_reports',
                'manage_department',
              ],
              status: 'active',
              createdAt: DateTime.now(),
              createdBy: 'system',
              phoneNumber: user.userMetadata?['phone'],
              employeeId: 'TEMP001',
            );
          });
          debugPrint('⚠️ No department_admins record found, using fallback');
        }
      } catch (dbError) {
        // Database error (table might not exist) - use fallback
        debugPrint('⚠️ Database error loading admin: $dbError');
        setState(() {
          _currentAdmin = DepartmentAdmin(
            id: 'admin_fallback',
            userId: user.id,
            email: user.email ?? '',
            fullName: user.userMetadata?['full_name'] ?? 'Admin User',
            department: user.userMetadata?['department'] ?? 'General',
            role: 'Department Admin',
            permissions: [
              'view_reports',
              'update_reports',
              'manage_department',
            ],
            status: 'active',
            createdAt: DateTime.now(),
            createdBy: 'system',
            phoneNumber: user.userMetadata?['phone'],
            employeeId: 'TEMP001',
          );
        });
      }

      // Load department statistics
      await _loadDepartmentStats();
    } catch (e) {
      debugPrint('Error loading department admin data: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadDepartmentStats() async {
    if (_currentAdmin == null) return;

    try {
      // Get initial reports data - stats will be calculated in real-time by StreamBuilder
      final response = await Supabase.instance.client
          .from('reports')
          .select()
          .order('created_at', ascending: false);

      _reports = response.map<Report>((data) => Report.fromMap(data)).toList();

      print('✅ Initial reports loaded: ${_reports.length} reports');
    } catch (e) {
      debugPrint('Error loading initial reports: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _updateReportStatus(String reportId, String newStatus) async {
    try {
      // Convert string status to ReportStatus enum
      ReportStatus status;
      switch (newStatus) {
        case 'accept':
          status = ReportStatus.submitted;
          break;
        case 'initiated':
          status = ReportStatus.underReview;
          break;
        case 'processing':
          status = ReportStatus.inProgress;
          break;
        case 'finished':
          status = ReportStatus.resolved;
          break;
        case 'in_progress':
          status = ReportStatus.inProgress;
          break;
        case 'resolved':
          status = ReportStatus.resolved;
          break;
        case 'rejected':
          status = ReportStatus.rejected;
          break;
        default:
          status = ReportStatus.submitted;
      }

      // Fetch the current report data
      final currentReport = await SupabaseService.getReportById(reportId);
      if (currentReport == null) {
        throw Exception('Report not found');
      }

      // Create updated report with new status
      final updatedReport = Report(
        id: currentReport.id,
        userId: currentReport.userId,
        userName: currentReport.userName,
        userEmail: currentReport.userEmail,
        title: currentReport.title,
        description: currentReport.description,
        category: currentReport.category,
        priority: currentReport.priority,
        status: status, // Updated status
        imageUrls: currentReport.imageUrls,
        location: currentReport.location,
        address: currentReport.address,
        createdAt: currentReport.createdAt,
        updatedAt: DateTime.now(), // Updated timestamp
        votes: currentReport.votes,
        viewCount: currentReport.viewCount,
        comments: currentReport.comments,
        likedBy: currentReport.likedBy,
        commentsCount: currentReport.commentsCount,
        assignedTo: currentReport.assignedTo,
        updates: currentReport.updates,
        resolutionImageUrls: currentReport.resolutionImageUrls,
        isResolved: status == ReportStatus.resolved,
        rejectionReason: currentReport.rejectionReason,
      );

      // Use SupabaseService.updateReport for proper real-time broadcasting
      await SupabaseService.updateReport(updatedReport);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Report status updated to $newStatus'),
          backgroundColor: Colors.green,
        ),
      );

      // Reload stats to reflect changes
      await _loadDepartmentStats();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error updating report: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveLayout.isMobile(context);

    return Scaffold(
      body: GlassmorphismBackground(
        child: SafeArea(
          child: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(
                    color: AppTheme.accentPrimary,
                  ),
                )
              : _currentAdmin == null
              ? _buildUnauthorizedView()
              : FadeTransition(
                  opacity: _fadeAnimation,
                  child: SlideTransition(
                    position: _slideAnimation,
                    child: ResponsiveBuilder(
                      mobile: _buildMobileLayout(),
                      tablet: _buildTabletLayout(),
                      desktop: _buildDesktopLayout(),
                    ),
                  ),
                ),
        ),
      ),
      drawer: isMobile ? _buildDrawer() : null,
    );
  }

  Widget _buildMobileLayout() {
    return Column(
      children: [
        _buildResponsiveHeader(showDrawerButton: true),
        Expanded(
          child: SingleChildScrollView(
            child: Column(children: [_buildReportsSection()]),
          ),
        ),
      ],
    );
  }

  Widget _buildTabletLayout() {
    return Column(
      children: [
        _buildResponsiveHeader(showDrawerButton: false),
        Expanded(child: _buildReportsSection()),
      ],
    );
  }

  Widget _buildDesktopLayout() {
    return ResponsiveSidebarLayout(
      sidebarWidth: 280,
      sidebar: _buildSidebar(),
      body: Column(
        children: [
          _buildResponsiveHeader(showDrawerButton: false),
          Expanded(child: _buildReportsSection()),
        ],
      ),
    );
  }

  Widget _buildUnauthorizedView() {
    return Center(
      child: GlassmorphismContainer(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.warning, color: Colors.orange, size: 64),
            const SizedBox(height: 16),
            const Text(
              'Access Denied',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'You don\'t have department admin privileges.\nPlease contact the super admin for access.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 20),
            GlassmorphismButton(
              text: 'Go Back',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResponsiveHeader({bool showDrawerButton = false}) {
    final isMobile = ResponsiveLayout.isMobile(context);
    final deptColor = _getDepartmentColor();

    return ResponsiveContainer(
      padding: EdgeInsets.symmetric(
        horizontal: ResponsiveLayout.responsiveValue(
          context,
          mobile: 16.0,
          tablet: 24.0,
          desktop: 32.0,
        ),
        vertical: 16.0,
      ),
      child: Row(
        children: [
          if (showDrawerButton)
            IconButton(
              onPressed: () => Scaffold.of(context).openDrawer(),
              icon: Icon(Icons.menu, color: deptColor),
            ),
          if (!showDrawerButton)
            IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: Icon(Icons.arrow_back, color: deptColor),
            ),
          const SizedBox(width: 12),
          CircleAvatar(
            radius: ResponsiveLayout.responsiveValue(
              context,
              mobile: 20.0,
              tablet: 24.0,
              desktop: 28.0,
            ),
            backgroundColor: deptColor.withOpacity(0.3),
            child: ResponsiveText(
              _currentAdmin!.fullName.isNotEmpty
                  ? _currentAdmin!.fullName[0].toUpperCase()
                  : 'A',
              baseFontSize: 18,
              fontWeight: FontWeight.bold,
              color: deptColor,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ResponsiveText(
                  _currentAdmin!.fullName,
                  baseFontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
                ResponsiveText(
                  '${_currentAdmin!.department} Department',
                  baseFontSize: 14,
                  color: deptColor.withOpacity(0.8),
                  fontWeight: FontWeight.w600,
                ),
              ],
            ),
          ),
          if (!isMobile) _buildQuickActions(),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: deptColor.withOpacity(0.2),
              border: Border.all(color: deptColor),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_circle, color: deptColor, size: 16),
                const SizedBox(width: 4),
                Text(
                  'ACTIVE',
                  style: TextStyle(
                    color: deptColor,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      backgroundColor: const Color(0xFF1E1B4B).withOpacity(0.95),
      child: Column(children: [const SizedBox(height: 60), _buildSidebar()]),
    );
  }

  Widget _buildSidebar() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ResponsiveText(
            'Department Dashboard',
            baseFontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
          const SizedBox(height: 30),
          _buildSidebarItem(
            icon: Icons.dashboard,
            title: 'Overview',
            onTap: () {},
            isSelected: true,
          ),
          _buildSidebarItem(
            icon: Icons.report,
            title: 'Reports',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdminReportsScreen()),
            ),
          ),
          _buildSidebarItem(
            icon: Icons.people,
            title: 'Team',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdminTeamsScreen()),
            ),
          ),
          _buildSidebarItem(
            icon: Icons.analytics,
            title: 'Analytics',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdminAnalyticsScreen()),
            ),
          ),
          _buildSidebarItem(
            icon: Icons.settings,
            title: 'Settings',
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdminSettingsScreen()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebarItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    bool isSelected = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(
          icon,
          color: isSelected
              ? AppTheme.accentPrimary
              : Colors.white.withOpacity(0.7),
        ),
        title: Text(
          title,
          style: TextStyle(
            color: isSelected
                ? AppTheme.accentPrimary
                : Colors.white.withOpacity(0.7),
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        selected: isSelected,
        selectedTileColor: AppTheme.accentPrimary.withOpacity(0.1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        onTap: onTap,
      ),
    );
  }

  Widget _buildQuickActions() {
    final deptColor = _getDepartmentColor();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Department Notifications Badge
        Stack(
          children: [
            IconButton(
              onPressed: () {
                _showDepartmentNotifications();
              },
              icon: Icon(Icons.notifications, color: deptColor),
              tooltip: 'Notifications',
            ),
            Positioned(
              right: 8,
              top: 8,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: deptColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${_reports.length}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Show department-specific notifications
  void _showDepartmentNotifications() {
    final deptColor = _getDepartmentColor();

    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: const Color(0xFF1E1B4B),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: deptColor, width: 2),
        ),
        child: Container(
          width: 400,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(Icons.notifications, color: deptColor, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${_currentAdmin!.department} Notifications',
                      style: TextStyle(
                        color: deptColor,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.white70),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Expanded(
                child: _reports.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.inbox_outlined,
                              size: 48,
                              color: deptColor.withOpacity(0.5),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'No notifications',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.6),
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: _reports.length,
                        itemBuilder: (context, index) {
                          final report = _reports[index];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: deptColor.withOpacity(0.1),
                              border: Border.all(color: deptColor, width: 0.5),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        report.title,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: deptColor,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        report.status
                                            .toString()
                                            .split('.')
                                            .last
                                            .replaceAll(
                                              RegExp(r'([A-Z])'),
                                              ' \$1',
                                            )
                                            .trim()
                                            .toUpperCase(),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Reported by: ${report.userName}',
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.7),
                                    fontSize: 11,
                                  ),
                                ),
                                Text(
                                  _formatDateTime(report.createdAt),
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.5),
                                    fontSize: 10,
                                  ),
                                ),
                              ],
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

  Widget _buildReportsSection() {
    return ResponsiveContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ResponsiveText(
                'Department Reports',
                baseFontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
              const Spacer(),
              _buildReportFilterDropdown(),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(child: _buildReportsList()),
        ],
      ),
    );
  }

  Widget _buildReportFilterDropdown() {
    return GlassmorphismContainer(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedReportFilter,
          dropdownColor: const Color(0xFF1E1B4B),
          style: const TextStyle(color: Colors.white),
          onChanged: (value) {
            if (value != null) {
              setState(() => _selectedReportFilter = value);
            }
          },
          items: const [
            DropdownMenuItem(value: 'all', child: Text('All Reports')),
            DropdownMenuItem(value: 'accepted', child: Text('Accepted')),
            DropdownMenuItem(value: 'initiated', child: Text('Initiated')),
            DropdownMenuItem(value: 'processing', child: Text('Processing')),
            DropdownMenuItem(value: 'finished', child: Text('Work Finished')),
          ],
        ),
      ),
    );
  }

  Widget _buildReportsList() {
    if (_currentAdmin == null) return const SizedBox.shrink();

    return StreamBuilder<List<Report>>(
      stream: SupabaseService.getReports(
        limit: 1000,
      ), // Load all reports with high limit
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
                SizedBox(height: 16),
                Text(
                  'Loading reports...',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline,
                  size: 64,
                  color: Colors.red.withOpacity(0.7),
                ),
                const SizedBox(height: 16),
                Text(
                  'Error loading reports',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${snapshot.error}',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.5),
                    fontSize: 12,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () async {
                    print('🔧 Creating test reports...');
                    await SupabaseService.createTestReports();
                    print('✅ Test reports created');
                    if (mounted) setState(() {});
                  },
                  icon: const Icon(Icons.add_circle_outline),
                  label: const Text('Create Test Reports'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue.withOpacity(0.2),
                    foregroundColor: Colors.blue,
                    side: BorderSide(color: Colors.blue.withOpacity(0.5)),
                  ),
                ),
              ],
            ),
          );
        }

        final allReports = snapshot.data ?? [];

        // Debug information (only log once when data changes)
        if (_reports.length != allReports.length) {
          print(
            '📊 Dashboard received ${allReports.length} reports from Supabase',
          );
        }

        // Update the _reports array for statistics calculation
        _reports = allReports;

        // First scope reports to current admin department
        final departmentReports = allReports
            .where(
              (report) =>
                  _isReportForDepartment(report, _currentAdmin!.department),
            )
            .toList();

        // Filter scoped reports based on selected status filter
        final filteredReports = _selectedReportFilter == 'all'
            ? departmentReports
            : departmentReports.where((report) {
                switch (_selectedReportFilter) {
                  case 'accepted':
                    return report.status == ReportStatus.submitted;
                  case 'initiated':
                    return report.status == ReportStatus.underReview;
                  case 'processing':
                    return report.status == ReportStatus.inProgress;
                  case 'finished':
                    return report.status == ReportStatus.resolved;
                  default:
                    return true;
                }
              }).toList();

        if (filteredReports.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.inbox_outlined,
                  size: 64,
                  color: Colors.white.withOpacity(0.5),
                ),
                const SizedBox(height: 16),
                Text(
                  departmentReports.isEmpty
                      ? 'No reports assigned to your department'
                      : 'No reports match current filter',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Department reports: ${departmentReports.length} / Total: ${allReports.length}',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.5),
                    fontSize: 12,
                  ),
                ),
                if (departmentReports.isEmpty) ...[
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () async {
                      print('🔧 Creating test reports...');
                      await SupabaseService.createTestReports();
                      print('✅ Test reports created');
                      if (mounted) setState(() {});
                    },
                    icon: const Icon(Icons.add_circle_outline),
                    label: const Text('Create Test Reports'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.withOpacity(0.2),
                      foregroundColor: Colors.blue,
                      side: BorderSide(color: Colors.blue.withOpacity(0.5)),
                    ),
                  ),
                ],
              ],
            ),
          );
        }

        return Column(
          children: [
            // Live data indicator
            Container(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  Icon(
                    Icons.cloud_sync,
                    color: Colors.green.withOpacity(0.7),
                    size: 16,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Live data (${departmentReports.length} department, ${filteredReports.length} filtered)',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.6),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: filteredReports.length,
                itemBuilder: (context, index) {
                  final report = filteredReports[index];
                  return _buildReportCard(report);
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildReportCard(Report report) {
    final deptColor = _getDepartmentColor();

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: deptColor.withOpacity(0.3), width: 1),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AdminReportDetailScreen(report: report),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Row - Title and Priority
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        report.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildPriorityBadge(
                      report.priority.toString().split('.').last,
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                // Category Badge with Department Color
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: deptColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: deptColor.withOpacity(0.5),
                      width: 0.5,
                    ),
                  ),
                  child: Text(
                    report.category.toString().split('.').last.toUpperCase(),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: deptColor,
                    ),
                  ),
                ),

                const SizedBox(height: 8),

                // Location Row
                Row(
                  children: [
                    Icon(
                      Icons.location_on,
                      color: Colors.white.withOpacity(0.6),
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        report.address.isEmpty
                            ? 'Location not available'
                            : report.address,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withOpacity(0.6),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                // Reporter Info - Name, Email, Points
                FutureBuilder<int>(
                  future: _getUserPoints(report.userId),
                  builder: (context, snapshot) {
                    final points = snapshot.data ?? 0;
                    return Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.1),
                        ),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: deptColor.withOpacity(0.3),
                            child: Text(
                              report.userName.isNotEmpty
                                  ? report.userName[0].toUpperCase()
                                  : 'U',
                              style: TextStyle(
                                color: deptColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  report.userName.isNotEmpty
                                      ? report.userName
                                      : 'Unknown User',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                                Text(
                                  report.userEmail.isNotEmpty
                                      ? report.userEmail
                                      : 'No email',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.white.withOpacity(0.6),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.amber.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.amber.withOpacity(0.5),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.star,
                                  color: Colors.amber,
                                  size: 14,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '$points',
                                  style: const TextStyle(
                                    color: Colors.amber,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),

                const SizedBox(height: 12),

                // Description
                Text(
                  report.description,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withOpacity(0.8),
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),

                if (report.imageUrls.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      height: 120,
                      width: double.infinity,
                      child: CachedNetworkImage(
                        imageUrl: report.imageUrls.first,
                        fit: BoxFit.cover,
                        errorWidget: (context, url, error) => Container(
                          color: Colors.white.withOpacity(0.08),
                          child: Icon(
                            Icons.broken_image,
                            color: Colors.white.withOpacity(0.6),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 12),

                // Status and Actions Row
                Row(
                  children: [
                    _buildStatusBadge(report.status.toString().split('.').last),
                    const Spacer(),
                    Text(
                      _formatDateTime(report.createdAt),
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withOpacity(0.5),
                      ),
                    ),
                    const SizedBox(width: 8),
                    PopupMenuButton<String>(
                      icon: Icon(
                        Icons.more_vert,
                        color: Colors.white.withOpacity(0.7),
                        size: 20,
                      ),
                      color: const Color(0xFF1E1B4B),
                      onSelected: (action) =>
                          _handleReportAction(report.id, action),
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'view',
                          child: Row(
                            children: [
                              Icon(
                                Icons.visibility,
                                color: Colors.white,
                                size: 16,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'View Details',
                                style: TextStyle(color: Colors.white),
                              ),
                            ],
                          ),
                        ),
                        if (report.status != ReportStatus.resolved) ...[
                          const PopupMenuItem(
                            value: 'accept',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.check_circle,
                                  color: Colors.pink,
                                  size: 16,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Accept',
                                  style: TextStyle(color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'initiated',
                            child: Row(
                              children: [
                                Icon(Icons.flag, color: Colors.green, size: 16),
                                SizedBox(width: 8),
                                Text(
                                  'Initiated',
                                  style: TextStyle(color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'processing',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.play_arrow,
                                  color: Colors.orange,
                                  size: 16,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Processing',
                                  style: TextStyle(color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'finished',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.check_circle,
                                  color: Colors.green,
                                  size: 16,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Work Finished',
                                  style: TextStyle(color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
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

  void _handleReportAction(String reportId, String action) async {
    switch (action) {
      case 'view':
        // TODO: Navigate to report details
        break;
      case 'accept':
        await _updateReportStatus(reportId, 'accept');
        break;
      case 'initiated':
        await _updateReportStatus(reportId, 'initiated');
        break;
      case 'processing':
        await _updateReportStatus(reportId, 'processing');
        break;
      case 'finished':
        await _updateReportStatus(reportId, 'finished');
        break;
    }
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return '${difference.inDays}d ago';
    }
  }

  Widget _buildStatusBadge(String status) {
    Color color;
    String label;

    switch (status) {
      case 'submitted':
      case 'pending':
        color = const Color(0xFFEF4E96);
        label = 'ACCEPTED';
        break;
      case 'underReview':
      case 'under_review':
        color = const Color(0xFF3EA55F);
        label = 'INITIATED';
        break;
      case 'inProgress':
      case 'inprogress':
      case 'processing':
        color = const Color(0xFFE0AE17);
        label = 'PROCESSING';
        break;
      case 'in_progress':
        color = const Color(0xFFE0AE17);
        label = 'PROCESSING';
        break;
      case 'resolved':
        color = const Color(0xFF4A6CF0);
        label = 'WORK FINISHED';
        break;
      case 'rejected':
        color = Colors.red;
        label = 'REJECTED';
        break;
      default:
        color = Colors.grey;
        label = status.toUpperCase();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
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
        color: color.withValues(alpha: 0.2),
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

  bool _isReportForDepartment(Report report, String adminDepartment) {
    final dep = adminDepartment.toLowerCase();

    // Category-based routing with enhanced matching
    switch (report.category) {
      case ReportCategory.water:
        return dep.contains('water');

      case ReportCategory.utilities:
        return dep.contains('electric') ||
            dep.contains('utility') ||
            dep.contains('power') ||
            dep.contains('energy');

      case ReportCategory.sanitation:
        return dep.contains('sanitation') ||
            dep.contains('waste') ||
            dep.contains('health');

      case ReportCategory.traffic:
        return dep.contains('traffic') ||
            dep.contains('road') ||
            dep.contains('transport');

      case ReportCategory.environment:
        return dep.contains('environment');

      case ReportCategory.security:
        return dep.contains('security') ||
            dep.contains('safety') ||
            dep.contains('law') ||
            dep.contains('order');

      case ReportCategory.publicSpaces:
        return dep.contains('park') ||
            dep.contains('public') ||
            dep.contains('urban') ||
            dep.contains('development');

      case ReportCategory.transport:
        return dep.contains('transport') || dep.contains('traffic');

      case ReportCategory.infrastructure:
        return dep.contains('public works') ||
            dep.contains('infrastructure') ||
            dep.contains('rural') ||
            dep.contains('urban') ||
            dep.contains('development');

      case ReportCategory.other:
        // General department gets 'other' category reports
        return dep.contains('general') || dep.contains('public works');

      default:
        return false;
    }
  }

  // Helper method to fetch user points from profiles table
  Future<int> _getUserPoints(String userId) async {
    try {
      final response = await Supabase.instance.client
          .from('profiles')
          .select('reward_points')
          .eq('id', userId)
          .maybeSingle();

      if (response != null) {
        return response['reward_points'] as int? ?? 0;
      }
      return 0;
    } catch (e) {
      debugPrint('Error fetching user points: $e');
      return 0;
    }
  }

  // Get department color based on department name
  Color _getDepartmentColor() {
    if (_currentAdmin == null) return AppTheme.accentPrimary;

    final dept = _currentAdmin!.department.toLowerCase();

    if (dept.contains('water')) return const Color(0xFF0284C7); // Blue
    if (dept.contains('power') ||
        dept.contains('energy') ||
        dept.contains('electric'))
      return const Color(0xFFF59E0B); // Amber
    if (dept.contains('health') || dept.contains('sanitation'))
      return const Color(0xFF10B981); // Green
    if (dept.contains('transport') || dept.contains('traffic'))
      return const Color(0xFFEF4444); // Red
    if (dept.contains('law') ||
        dept.contains('order') ||
        dept.contains('security'))
      return const Color(0xFF7C3AED); // Purple
    if (dept.contains('environment')) return const Color(0xFF059669); // Emerald
    if (dept.contains('public works') || dept.contains('infrastructure'))
      return const Color(0xFF6366F1); // Indigo
    if (dept.contains('rural') ||
        dept.contains('urban') ||
        dept.contains('development'))
      return const Color(0xFFD97706); // Orange

    return AppTheme.accentPrimary; // Default
  }

  // Get department emoji icon
  String _getDepartmentEmoji() {
    if (_currentAdmin == null) return '📋';

    final dept = _currentAdmin!.department.toLowerCase();

    if (dept.contains('water')) return '💧';
    if (dept.contains('power') || dept.contains('energy')) return '⚡';
    if (dept.contains('health')) return '🏥';
    if (dept.contains('transport') || dept.contains('traffic')) return '🚗';
    if (dept.contains('law') || dept.contains('order')) return '👮';
    if (dept.contains('environment')) return '🌿';
    if (dept.contains('public works')) return '🏗️';
    if (dept.contains('rural') || dept.contains('urban')) return '🏘️';

    return '📋'; // Default
  }
}
