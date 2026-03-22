import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../services/emergency_alert_service.dart';
import '../utils/constants.dart';
import '../widgets/report_card.dart';

class EmergencyDashboardScreen extends StatefulWidget {
  const EmergencyDashboardScreen({Key? key}) : super(key: key);

  @override
  State<EmergencyDashboardScreen> createState() => _EmergencyDashboardScreenState();
}

class _EmergencyDashboardScreenState extends State<EmergencyDashboardScreen>
    with SingleTickerProviderStateMixin {
  
  late TabController _tabController;
  List<EmergencyDashboardItem> _emergencyReports = [];
  List<EmergencyContact> _emergencyContacts = [];
  bool _isLoading = true;
  String _selectedFilter = 'all';
  
  // Animation controllers
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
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
      begin: const Offset(0.0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    ));
    
    _loadEmergencyData();
    _animationController.forward();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadEmergencyData() async {
    setState(() => _isLoading = true);
    
    try {
      final reports = await EmergencyAlertService.getEmergencyDashboard();
      final contacts = await EmergencyAlertService.getEmergencyContacts();
      
      setState(() {
        _emergencyReports = reports;
        _emergencyContacts = contacts;
        _isLoading = false;
      });
    } catch (e) {
      if (kDebugMode) {
        print('Error loading emergency data: $e');
      }
      setState(() => _isLoading = false);
    }
  }

  List<EmergencyDashboardItem> get _filteredReports {
    switch (_selectedFilter) {
      case 'pending':
        return _emergencyReports.where((r) => !r.isAcknowledged).toList();
      case 'acknowledged':
        return _emergencyReports.where((r) => r.isAcknowledged && !r.isResolved).toList();
      case 'resolved':
        return _emergencyReports.where((r) => r.isResolved).toList();
      default:
        return _emergencyReports;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1a1a2e),
      appBar: AppBar(
        title: const Text(
          '🚨 Emergency Dashboard',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.red[800],
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _loadEmergencyData,
          ),
          IconButton(
            icon: const Icon(Icons.settings, color: Colors.white),
            onPressed: () {
              // Navigate to emergency settings
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'Active Emergencies'),
            Tab(text: 'Response Times'),
            Tab(text: 'Contacts'),
          ],
        ),
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: SlideTransition(
          position: _slideAnimation,
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildActiveEmergenciesTab(),
              _buildResponseTimesTab(),
              _buildContactsTab(),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          // Manual emergency alert
          _showManualAlertDialog();
        },
        backgroundColor: Colors.red,
        icon: const Icon(Icons.emergency, color: Colors.white),
        label: const Text(
          'Manual Alert',
          style: TextStyle(color: Colors.white),
        ),
      ),
    );
  }

  Widget _buildActiveEmergenciesTab() {
    return Column(
      children: [
        // Filter bar
        Container(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Text(
                'Filter:',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFilterChip('all', 'All', Icons.list),
                      _buildFilterChip('pending', 'Pending', Icons.warning),
                      _buildFilterChip('acknowledged', 'Acknowledged', Icons.check_circle),
                      _buildFilterChip('resolved', 'Resolved', Icons.task_alt),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        
        // Emergency stats
        _buildEmergencyStats(),
        
        // Emergency reports list
        Expanded(
          child: _isLoading
              ? const Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.red),
                  ),
                )
              : _filteredReports.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _filteredReports.length,
                      itemBuilder: (context, index) {
                        final report = _filteredReports[index];
                        return _buildEmergencyReportCard(report);
                      },
                    ),
        ),
      ],
    );
  }

  Widget _buildFilterChip(String value, String label, IconData icon) {
    final isSelected = _selectedFilter == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        selected: isSelected,
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? Colors.white : Colors.red,
            ),
            const SizedBox(width: 4),
            Text(label),
          ],
        ),
        onSelected: (selected) {
          setState(() {
            _selectedFilter = value;
          });
        },
        selectedColor: Colors.red,
        backgroundColor: Colors.white.withOpacity(0.1),
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : Colors.white70,
        ),
      ),
    );
  }

  Widget _buildEmergencyStats() {
    final pending = _emergencyReports.where((r) => !r.isAcknowledged).length;
    final acknowledged = _emergencyReports.where((r) => r.isAcknowledged && !r.isResolved).length;
    final resolved = _emergencyReports.where((r) => r.isResolved).length;
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildStatItem('Pending', pending, Colors.red),
          ),
          Expanded(
            child: _buildStatItem('Active', acknowledged, Colors.orange),
          ),
          Expanded(
            child: _buildStatItem('Resolved', resolved, Colors.green),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, int count, Color color) {
    return Column(
      children: [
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
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildEmergencyReportCard(EmergencyDashboardItem report) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: report.isResolved 
              ? Colors.green 
              : report.isAcknowledged 
                  ? Colors.orange 
                  : Colors.red,
          width: 2,
        ),
      ),
      child: Column(
        children: [
          // Header with priority and status
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: (report.isResolved 
                  ? Colors.green 
                  : report.isAcknowledged 
                      ? Colors.orange 
                      : Colors.red).withOpacity(0.2),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(10),
                topRight: Radius.circular(10),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.emergency,
                  color: Colors.red,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        report.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Priority: ${report.priority}',
                        style: TextStyle(
                          color: Colors.red[300],
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: report.isResolved 
                        ? Colors.green 
                        : report.isAcknowledged 
                            ? Colors.orange 
                            : Colors.red,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    report.statusDisplay,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // Content
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  report.description,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 12),
                
                Row(
                  children: [
                    Icon(Icons.location_on, size: 16, color: Colors.white60),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        report.address,
                        style: const TextStyle(
                          color: Colors.white60,
                          fontSize: 12,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 8),
                
                Row(
                  children: [
                    Icon(Icons.access_time, size: 16, color: Colors.white60),
                    const SizedBox(width: 4),
                    Text(
                      'Reported: ${_formatDateTime(report.reportedAt)}',
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                
                if (report.emergencyKeywords.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 4,
                    children: report.emergencyKeywords.map((keyword) => 
                      Chip(
                        label: Text(
                          keyword,
                          style: const TextStyle(fontSize: 10),
                        ),
                        backgroundColor: Colors.red.withOpacity(0.2),
                        labelStyle: const TextStyle(color: Colors.white),
                      ),
                    ).toList(),
                  ),
                ],
                
                const SizedBox(height: 12),
                
                // Action buttons
                Row(
                  children: [
                    if (!report.isAcknowledged)
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _acknowledgeEmergency(report),
                          icon: const Icon(Icons.check, size: 16),
                          label: const Text('Acknowledge'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orange,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    
                    if (report.isAcknowledged && !report.isResolved) ...[
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _resolveEmergency(report),
                          icon: const Icon(Icons.task_alt, size: 16),
                          label: const Text('Resolve'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ],
                    
                    const SizedBox(width: 8),
                    
                    ElevatedButton.icon(
                      onPressed: () => _viewReportDetails(report),
                      icon: const Icon(Icons.visibility, size: 16),
                      label: const Text('View'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResponseTimesTab() {
    final averageResponseTime = _calculateAverageResponseTime();
    final averageResolutionTime = _calculateAverageResolutionTime();
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildMetricCard(
            'Average Response Time',
            averageResponseTime,
            Icons.timer,
            Colors.orange,
          ),
          
          const SizedBox(height: 16),
          
          _buildMetricCard(
            'Average Resolution Time',
            averageResolutionTime,
            Icons.schedule,
            Colors.green,
          ),
          
          const SizedBox(height: 24),
          
          const Text(
            'Recent Emergency Response Times',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          
          const SizedBox(height: 16),
          
          ..._emergencyReports
              .where((r) => r.responseTime != null)
              .take(10)
              .map((report) => _buildResponseTimeItem(report)),
        ],
      ),
    );
  }

  Widget _buildContactsTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _emergencyContacts.length,
      itemBuilder: (context, index) {
        final contact = _emergencyContacts[index];
        return _buildContactCard(contact);
      },
    );
  }

  Widget _buildMetricCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    color: color,
                    fontSize: 20,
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

  Widget _buildResponseTimeItem(EmergencyDashboardItem report) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  report.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  _formatDateTime(report.reportedAt),
                  style: const TextStyle(
                    color: Colors.white60,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Text(
            _formatDuration(report.responseTime!),
            style: TextStyle(
              color: _getResponseTimeColor(report.responseTime!),
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactCard(EmergencyContact contact) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: _getRoleColor(contact.role),
                child: Icon(
                  _getRoleIcon(contact.role),
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      contact.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      contact.role.replaceAll('_', ' ').toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: contact.active ? Colors.green : Colors.red,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  contact.active ? 'Active' : 'Inactive',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          
          if (contact.jurisdiction != null) ...[
            const SizedBox(height: 8),
            Text(
              'Jurisdiction: ${contact.jurisdiction}',
              style: const TextStyle(
                color: Colors.white60,
                fontSize: 12,
              ),
            ),
          ],
          
          const SizedBox(height: 12),
          
          Row(
            children: [
              if (contact.phoneNumber != null)
                Expanded(
                  child: _buildContactButton(
                    Icons.phone,
                    'Call',
                    () => _callContact(contact.phoneNumber!),
                  ),
                ),
              
              if (contact.whatsAppNumber != null) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: _buildContactButton(
                    Icons.message,
                    'WhatsApp',
                    () => _messageContact(contact.whatsAppNumber!),
                  ),
                ),
              ],
              
              if (contact.email != null) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: _buildContactButton(
                    Icons.email,
                    'Email',
                    () => _emailContact(contact.email!),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildContactButton(IconData icon, String label, VoidCallback onPressed) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 8),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.emergency_outlined,
            size: 64,
            color: Colors.white.withOpacity(0.3),
          ),
          const SizedBox(height: 16),
          Text(
            'No emergency reports found',
            style: TextStyle(
              color: Colors.white.withOpacity(0.7),
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Emergency reports will appear here when detected',
            style: TextStyle(
              color: Colors.white.withOpacity(0.5),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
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

  String _formatDuration(Duration duration) {
    if (duration.inHours > 0) {
      return '${duration.inHours}h ${duration.inMinutes % 60}m';
    } else {
      return '${duration.inMinutes}m';
    }
  }

  Color _getResponseTimeColor(Duration duration) {
    if (duration.inMinutes <= 5) return Colors.green;
    if (duration.inMinutes <= 15) return Colors.orange;
    return Colors.red;
  }

  Color _getRoleColor(String role) {
    switch (role) {
      case 'fire_department':
        return Colors.red;
      case 'police':
        return Colors.blue;
      case 'medical':
        return Colors.green;
      case 'municipal':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  IconData _getRoleIcon(String role) {
    switch (role) {
      case 'fire_department':
        return Icons.local_fire_department;
      case 'police':
        return Icons.local_police;
      case 'medical':
        return Icons.medical_services;
      case 'municipal':
        return Icons.account_balance;
      default:
        return Icons.person;
    }
  }

  String _calculateAverageResponseTime() {
    final responseTimes = _emergencyReports
        .where((r) => r.responseTime != null)
        .map((r) => r.responseTime!.inMinutes)
        .toList();
    
    if (responseTimes.isEmpty) return 'N/A';
    
    final average = responseTimes.reduce((a, b) => a + b) / responseTimes.length;
    return '${average.toInt()} min';
  }

  String _calculateAverageResolutionTime() {
    final resolutionTimes = _emergencyReports
        .where((r) => r.resolutionTime != null)
        .map((r) => r.resolutionTime!.inHours)
        .toList();
    
    if (resolutionTimes.isEmpty) return 'N/A';
    
    final average = resolutionTimes.reduce((a, b) => a + b) / resolutionTimes.length;
    return '${average.toStringAsFixed(1)} hrs';
  }

  void _acknowledgeEmergency(EmergencyDashboardItem report) async {
    if (report.emergencyLogId == null) return;
    
    final success = await EmergencyAlertService.logEmergencyResponse(
      emergencyLogId: report.emergencyLogId!,
      responderName: 'Current User', // Replace with actual user name
      responderRole: 'admin',
      responseType: 'acknowledged',
      responseMessage: 'Emergency acknowledged and being processed',
    );
    
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Emergency acknowledged successfully'),
          backgroundColor: Colors.green,
        ),
      );
      _loadEmergencyData(); // Refresh data
    }
  }

  void _resolveEmergency(EmergencyDashboardItem report) async {
    if (report.emergencyLogId == null) return;
    
    final success = await EmergencyAlertService.logEmergencyResponse(
      emergencyLogId: report.emergencyLogId!,
      responderName: 'Current User', // Replace with actual user name
      responderRole: 'admin',
      responseType: 'resolved',
      responseMessage: 'Emergency has been resolved',
    );
    
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Emergency marked as resolved'),
          backgroundColor: Colors.green,
        ),
      );
      _loadEmergencyData(); // Refresh data
    }
  }

  void _viewReportDetails(EmergencyDashboardItem report) {
    // Navigate to report details screen
    // This would be implemented based on your existing navigation
  }

  void _showManualAlertDialog() {
    // Show dialog for manual emergency alert
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Send Manual Emergency Alert'),
        content: const Text('This will send an emergency alert to all contacts. Continue?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // Implement manual alert logic
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Send Alert'),
          ),
        ],
      ),
    );
  }

  void _callContact(String phoneNumber) {
    // Implement phone call functionality
  }

  void _messageContact(String whatsAppNumber) {
    // Implement WhatsApp messaging functionality
  }

  void _emailContact(String email) {
    // Implement email functionality
  }
}