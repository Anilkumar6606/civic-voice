import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/admin_request.dart';
import '../widgets/glassmorphism_widgets.dart';
import '../utils/theme.dart';
import '../utils/responsive_layout.dart';
import '../services/auth_service.dart';

class SuperAdminApprovalDashboard extends StatefulWidget {
  const SuperAdminApprovalDashboard({super.key});

  @override
  State<SuperAdminApprovalDashboard> createState() => _SuperAdminApprovalDashboardState();
}

class _SuperAdminApprovalDashboardState extends State<SuperAdminApprovalDashboard>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  
  String _selectedFilter = 'pending';
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
    
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    ));
    
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<List<AdminRequest>> _loadPendingRequests() async {
    try {
      final supabase = Supabase.instance.client;
      final result = await supabase
          .from('admin_requests')
          .select()
          .eq('status', _selectedFilter)
          .order('created_at', ascending: false);
      
      return result.map<AdminRequest>((data) => AdminRequest.fromMap(data)).toList();
    } catch (e) {
      print('Error loading admin requests: $e');
      return [];
    }
  }

  Future<void> _approveRequest(AdminRequest request) async {
    setState(() => _isProcessing = true);
    
    try {
      final authService = AuthService();
      await authService.approveAdminRequest(request.id, request.userId, request.toMap());
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${request.fullName} has been approved as ${request.department} admin'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error approving request: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _rejectRequest(AdminRequest request, String reason) async {
    setState(() => _isProcessing = true);
    
    try {
      final authService = AuthService();
      await authService.rejectAdminRequest(request.id, reason);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${request.fullName}\'s request has been rejected'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error rejecting request: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  void _showRejectDialog(AdminRequest request) {
    final reasonController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: GlassmorphismContainer(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Reject Registration',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 20),
              GlassmorphismInput(
                controller: reasonController,
                placeholder: 'Reason for rejection',
                icon: Icons.comment,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: GlassmorphismButton(
                      text: 'Cancel',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GlassmorphismButton(
                      text: 'Reject',
                      onPressed: () {
                        if (reasonController.text.trim().isNotEmpty) {
                          Navigator.of(context).pop();
                          _rejectRequest(request, reasonController.text.trim());
                        }
                      },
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

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveLayout.isMobile(context);
    
    return Scaffold(
      body: GlassmorphismBackground(
        child: SafeArea(
          child: FadeTransition(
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
        _buildResponsiveHeader(showBackButton: true),
        _buildFilterTabs(),
        Expanded(child: _buildRequestsList()),
      ],
    );
  }

  Widget _buildTabletLayout() {
    return Column(
      children: [
        _buildResponsiveHeader(showBackButton: false),
        _buildFilterTabs(),
        Expanded(
          child: ResponsiveContainer(
            maxWidth: 800,
            child: _buildRequestsList(),
          ),
        ),
      ],
    );
  }

  Widget _buildDesktopLayout() {
    return ResponsiveSidebarLayout(
      sidebarWidth: 300,
      sidebar: _buildSidebar(),
      body: Column(
        children: [
          _buildResponsiveHeader(showBackButton: false),
          _buildStatsOverview(),
          _buildFilterTabs(),
          Expanded(
            child: ResponsiveContainer(
              maxWidth: 1200,
              child: _buildRequestsList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResponsiveHeader({bool showBackButton = true}) {
    final isMobile = ResponsiveLayout.isMobile(context);
    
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
          if (showBackButton)
            IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.arrow_back, color: Colors.white),
            ),
          if (isMobile && !showBackButton)
            IconButton(
              onPressed: () => Scaffold.of(context).openDrawer(),
              icon: const Icon(Icons.menu, color: Colors.white),
            ),
          if (showBackButton || (isMobile && !showBackButton))
            const SizedBox(width: 12),
          const Icon(
            Icons.admin_panel_settings,
            size: 32,
            color: AppTheme.accentPrimary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ResponsiveText(
              'Admin Registration Requests',
              baseFontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          if (!isMobile) ...[
            const SizedBox(width: 16),
            _buildQuickActions(),
          ],
        ],
      ),
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      backgroundColor: const Color(0xFF1E1B4B).withOpacity(0.95),
      child: Column(
        children: [
          const SizedBox(height: 60),
          _buildSidebar(),
        ],
      ),
    );
  }

  Widget _buildSidebar() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Admin Dashboard',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 30),
          _buildSidebarItem(
            icon: Icons.dashboard,
            title: 'Overview',
            onTap: () {},
          ),
          _buildSidebarItem(
            icon: Icons.people,
            title: 'Admin Requests',
            onTap: () {},
            isSelected: true,
          ),
          _buildSidebarItem(
            icon: Icons.report,
            title: 'Reports',
            onTap: () {
              Navigator.pushNamed(context, '/admin_reports');
            },
          ),
          _buildSidebarItem(
            icon: Icons.analytics,
            title: 'Analytics',
            onTap: () {
              Navigator.pushNamed(context, '/admin_analytics');
            },
          ),
          _buildSidebarItem(
            icon: Icons.settings,
            title: 'Settings',
            onTap: () {
              Navigator.pushNamed(context, '/admin_settings');
            },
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
          color: isSelected ? AppTheme.accentPrimary : Colors.white.withOpacity(0.7),
        ),
        title: Text(
          title,
          style: TextStyle(
            color: isSelected ? AppTheme.accentPrimary : Colors.white.withOpacity(0.7),
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        selected: isSelected,
        selectedTileColor: AppTheme.accentPrimary.withOpacity(0.1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        onTap: onTap,
      ),
    );
  }

  Widget _buildQuickActions() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          onPressed: () {},
          icon: const Icon(Icons.refresh, color: Colors.white),
          tooltip: 'Refresh',
        ),
        IconButton(
          onPressed: () {},
          icon: const Icon(Icons.notifications, color: Colors.white),
          tooltip: 'Notifications',
        ),
        IconButton(
          onPressed: () {},
          icon: const Icon(Icons.download, color: Colors.white),
          tooltip: 'Export',
        ),
      ],
    );
  }

  Widget _buildStatsOverview() {
    return FutureBuilder<List<AdminRequest>>(
      future: _loadAllRequests(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox.shrink();
        }

        final requests = snapshot.data!;
        final pendingCount = requests.where((r) => r.status == 'pending').length;
        final approvedCount = requests.where((r) => r.status == 'approved').length;
        final rejectedCount = requests.where((r) => r.status == 'rejected').length;

        return ResponsiveContainer(
          child: ResponsiveGrid(
            mobileColumns: 2,
            tabletColumns: 3,
            desktopColumns: 4,
            children: [
              _buildStatCard(
                'Total Requests',
                requests.length.toString(),
                Icons.assignment,
                Colors.blue,
              ),
              _buildStatCard(
                'Pending',
                pendingCount.toString(),
                Icons.schedule,
                Colors.orange,
              ),
              _buildStatCard(
                'Approved',
                approvedCount.toString(),
                Icons.check_circle,
                Colors.green,
              ),
              _buildStatCard(
                'Rejected',
                rejectedCount.toString(),
                Icons.cancel,
                Colors.red,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return AdaptiveCard(
      mobileHeight: 120,
      tabletHeight: 140,
      desktopHeight: 160,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(height: 8),
          ResponsiveText(
            value,
            baseFontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
          const SizedBox(height: 4),
          ResponsiveText(
            title,
            baseFontSize: 12,
            color: Colors.white.withOpacity(0.7),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Future<List<AdminRequest>> _loadAllRequests() async {
    try {
      final supabase = Supabase.instance.client;
      final result = await supabase
          .from('admin_requests')
          .select()
          .order('created_at', ascending: false);
      
      return result.map<AdminRequest>((data) => AdminRequest.fromMap(data)).toList();
    } catch (e) {
      print('Error loading all admin requests: $e');
      return [];
    }
  }

  Widget _buildFilterTabs() {
    return ResponsiveContainer(
      padding: EdgeInsets.symmetric(
        horizontal: ResponsiveLayout.responsiveValue(
          context,
          mobile: 16.0,
          tablet: 24.0,
          desktop: 32.0,
        ),
        vertical: 8.0,
      ),
      child: GlassmorphismContainer(
        padding: const EdgeInsets.all(8),
        child: ResponsiveLayout.isMobile(context) 
            ? _buildMobileFilterTabs()
            : _buildDesktopFilterTabs(),
      ),
    );
  }

  Widget _buildMobileFilterTabs() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: _buildFilterTab('pending', 'Pending')),
            const SizedBox(width: 8),
            Expanded(child: _buildFilterTab('approved', 'Approved')),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: _buildFilterTab('rejected', 'Rejected')),
            const SizedBox(width: 8),
            Expanded(child: Container()), // Empty space for alignment
          ],
        ),
      ],
    );
  }

  Widget _buildDesktopFilterTabs() {
    return Row(
      children: [
        Expanded(child: _buildFilterTab('pending', 'Pending')),
        const SizedBox(width: 8),
        Expanded(child: _buildFilterTab('approved', 'Approved')),
        const SizedBox(width: 8),
        Expanded(child: _buildFilterTab('rejected', 'Rejected')),
      ],
    );
  }

  Widget _buildFilterTab(String value, String label) {
    final isSelected = _selectedFilter == value;
    return GestureDetector(
      onTap: () => setState(() => _selectedFilter = value),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected 
              ? AppTheme.accentPrimary.withValues(alpha: 0.3)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: isSelected 
              ? Border.all(color: AppTheme.accentPrimary, width: 2)
              : null,
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.white.withValues(alpha: 0.7),
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildRequestsList() {
    return FutureBuilder<List<AdminRequest>>(
      future: _loadPendingRequests(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: ResponsiveContainer(
              child: GlassmorphismContainer(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error, color: Colors.red, size: 48),
                    const SizedBox(height: 16),
                    ResponsiveText(
                      'Error loading requests: ${snapshot.error}',
                      baseFontSize: 16,
                      color: Colors.white,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: AppTheme.accentPrimary),
          );
        }

        final requests = snapshot.data ?? [];

        if (requests.isEmpty) {
          return Center(
            child: ResponsiveContainer(
              child: GlassmorphismContainer(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _selectedFilter == 'pending' 
                          ? Icons.inbox 
                          : _selectedFilter == 'approved'
                              ? Icons.check_circle
                              : Icons.cancel,
                      color: Colors.white.withOpacity(0.5),
                      size: 48,
                    ),
                    const SizedBox(height: 16),
                    ResponsiveText(
                      'No ${_selectedFilter} requests found',
                      baseFontSize: 16,
                      color: Colors.white.withOpacity(0.7),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final isDesktop = ResponsiveLayout.isDesktop(context);
        
        if (isDesktop && requests.length > 1) {
          return _buildDesktopGrid(requests);
        } else {
          return _buildMobileList(requests);
        }
      },
    );
  }

  Widget _buildDesktopGrid(List<AdminRequest> requests) {
    return ResponsiveContainer(
      child: ResponsiveGrid(
        mobileColumns: 1,
        tabletColumns: 1,
        desktopColumns: 2,
        largeDesktopColumns: 3,
        children: requests.map((request) => _buildRequestCard(request)).toList(),
      ),
    );
  }

  Widget _buildMobileList(List<AdminRequest> requests) {
    return ListView.builder(
      padding: ResponsiveLayout.responsivePadding(context),
      itemCount: requests.length,
      itemBuilder: (context, index) {
        final request = requests[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: _buildRequestCard(request),
        );
      },
    );
  }

  Widget _buildRequestCard(AdminRequest request) {
    final department = Department.fromString(request.department);
    final role = AdminRole.fromString(request.requestedRole);
    final isMobile = ResponsiveLayout.isMobile(context);
    
    return AdaptiveCard(
      mobileHeight: null, // Let content determine height on mobile
      padding: EdgeInsets.all(
        ResponsiveLayout.responsiveValue(
          context,
          mobile: 16.0,
          tablet: 20.0,
          desktop: 24.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with avatar and status
          Row(
            children: [
              CircleAvatar(
                radius: ResponsiveLayout.responsiveValue(
                  context,
                  mobile: 20.0,
                  tablet: 24.0,
                  desktop: 28.0,
                ),
                backgroundColor: AppTheme.accentPrimary.withOpacity(0.3),
                child: ResponsiveText(
                  request.fullName.isNotEmpty 
                      ? request.fullName[0].toUpperCase() 
                      : '?',
                  baseFontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ResponsiveText(
                      request.fullName,
                      baseFontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    const SizedBox(height: 4),
                    ResponsiveText(
                      request.email,
                      baseFontSize: 14,
                      color: Colors.white.withOpacity(0.7),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _buildStatusBadge(request.status),
            ],
          ),
          
          const SizedBox(height: 16),
          
          // Department and Role Info
          if (isMobile) ...[
            _buildMobileInfoSection(department, role, request),
          ] else ...[
            _buildDesktopInfoSection(department, role, request),
          ],
          
          // Additional details
          if (request.qualification != null || request.experience != null) ...[
            const SizedBox(height: 12),
            if (request.qualification != null)
              _buildInfoSection('Qualification', request.qualification!),
            if (request.experience != null) ...[
              const SizedBox(height: 8),
              _buildInfoSection('Experience', request.experience!),
            ],
          ],
          
          const SizedBox(height: 16),
          
          // Timestamps
          _buildTimestamps(request),
          
          // Review notes
          if (request.reviewNotes != null) ...[
            const SizedBox(height: 12),
            _buildReviewNotes(request),
          ],
          
          // Action buttons
          if (request.status == 'pending') ...[
            const SizedBox(height: 20),
            _buildActionButtons(request, isMobile),
          ],
        ],
      ),
    );
  }

  Widget _buildMobileInfoSection(Department? department, AdminRole? role, AdminRequest request) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildInfoChip(
                icon: Icons.apartment,
                label: 'Department',
                value: department?.displayName ?? request.department,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildInfoChip(
                icon: Icons.assignment_ind,
                label: 'Role',
                value: role?.displayName ?? request.requestedRole,
              ),
            ),
          ],
        ),
        if (request.phoneNumber != null || request.employeeId != null) ...[
          const SizedBox(height: 12),
          if (request.phoneNumber != null)
            Row(
              children: [
                Expanded(
                  child: _buildInfoChip(
                    icon: Icons.phone,
                    label: 'Phone',
                    value: request.phoneNumber!,
                  ),
                ),
              ],
            ),
          if (request.employeeId != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildInfoChip(
                    icon: Icons.badge,
                    label: 'Employee ID',
                    value: request.employeeId!,
                  ),
                ),
              ],
            ),
          ],
        ],
      ],
    );
  }

  Widget _buildDesktopInfoSection(Department? department, AdminRole? role, AdminRequest request) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildInfoChip(
                icon: Icons.apartment,
                label: 'Department',
                value: department?.displayName ?? request.department,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildInfoChip(
                icon: Icons.assignment_ind,
                label: 'Role',
                value: role?.displayName ?? request.requestedRole,
              ),
            ),
          ],
        ),
        if (request.phoneNumber != null || request.employeeId != null) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              if (request.phoneNumber != null)
                Expanded(
                  child: _buildInfoChip(
                    icon: Icons.phone,
                    label: 'Phone',
                    value: request.phoneNumber!,
                  ),
                ),
              if (request.phoneNumber != null && request.employeeId != null)
                const SizedBox(width: 12),
              if (request.employeeId != null)
                Expanded(
                  child: _buildInfoChip(
                    icon: Icons.badge,
                    label: 'Employee ID',
                    value: request.employeeId!,
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildTimestamps(AdminRequest request) {
    return Wrap(
      spacing: 16,
      runSpacing: 8,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.schedule,
              color: Colors.white.withOpacity(0.5),
              size: 16,
            ),
            const SizedBox(width: 8),
            ResponsiveText(
              'Requested ${_formatDate(request.createdAt)}',
              baseFontSize: 12,
              color: Colors.white.withOpacity(0.5),
            ),
          ],
        ),
        if (request.reviewedAt != null)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.person,
                color: Colors.white.withOpacity(0.5),
                size: 16,
              ),
              const SizedBox(width: 4),
              ResponsiveText(
                'Reviewed ${_formatDate(request.reviewedAt!)}',
                baseFontSize: 12,
                color: Colors.white.withOpacity(0.5),
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildReviewNotes(AdminRequest request) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(
            request.status == 'approved' 
                ? Icons.check_circle 
                : Icons.cancel,
            color: request.status == 'approved' 
                ? Colors.green 
                : Colors.red,
            size: 16,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ResponsiveText(
              request.reviewNotes!,
              baseFontSize: 14,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(AdminRequest request, bool isMobile) {
    if (isMobile) {
      return Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: GlassmorphismButton(
              text: 'Reject',
              onPressed: _isProcessing 
                  ? null 
                  : () => _showRejectDialog(request),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: GlassmorphismButton(
              text: 'Approve',
              onPressed: _isProcessing 
                  ? null 
                  : () => _approveRequest(request),
            ),
          ),
        ],
      );
    } else {
      return Row(
        children: [
          Expanded(
            child: GlassmorphismButton(
              text: 'Reject',
              onPressed: _isProcessing 
                  ? null 
                  : () => _showRejectDialog(request),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: GlassmorphismButton(
              text: 'Approve',
              onPressed: _isProcessing 
                  ? null 
                  : () => _approveRequest(request),
            ),
          ),
        ],
      );
    }
  }

  Widget _buildStatusBadge(String status) {
    Color color;
    IconData icon;
    
    switch (status) {
      case 'approved':
        color = Colors.green;
        icon = Icons.check_circle;
        break;
      case 'rejected':
        color = Colors.red;
        icon = Icons.cancel;
        break;
      default:
        color = Colors.orange;
        icon = Icons.schedule;
    }
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        border: Border.all(color: color, width: 1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 4),
          Text(
            status.toUpperCase(),
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoChip({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppTheme.accentPrimary, size: 16),
              const SizedBox(width: 4),
              ResponsiveText(
                label,
                baseFontSize: 12,
                fontWeight: FontWeight.w500,
                color: Colors.white.withOpacity(0.7),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ResponsiveText(
            value,
            baseFontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoSection(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ResponsiveText(
          label,
          baseFontSize: 12,
          fontWeight: FontWeight.w500,
          color: Colors.white.withOpacity(0.7),
        ),
        const SizedBox(height: 4),
        ResponsiveText(
          value,
          baseFontSize: 14,
          color: Colors.white,
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);
    
    if (difference.inDays > 0) {
      return '${difference.inDays} days ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hours ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minutes ago';
    } else {
      return 'Just now';
    }
  }
}
