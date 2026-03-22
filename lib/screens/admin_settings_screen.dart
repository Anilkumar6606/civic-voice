import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../utils/theme.dart';

class AdminSettingsScreen extends StatefulWidget {
  const AdminSettingsScreen({super.key});

  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen>
    with TickerProviderStateMixin {
  
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  
  int _selectedCategoryIndex = 0;
  bool _isLoading = false;

  // Settings categories
  final List<Map<String, dynamic>> _settingsCategories = [
    {
      'title': 'General',
      'icon': Icons.settings,
      'description': 'Basic app configuration',
    },
    {
      'title': 'Notifications',
      'icon': Icons.notifications,
      'description': 'Alert and notification settings',
    },
    {
      'title': 'Security',
      'icon': Icons.security,
      'description': 'User management and permissions',
    },
    {
      'title': 'System',
      'icon': Icons.computer,
      'description': 'System configuration and maintenance',
    },
    {
      'title': 'Reports',
      'icon': Icons.report,
      'description': 'Report handling configuration',
    },
    {
      'title': 'Integrations',
      'icon': Icons.extension,
      'description': 'Third-party integrations',
    },
  ];

  // General Settings
  bool _enableAutoAssignment = true;
  bool _enablePublicReporting = true;
  bool _enableAnonymousReporting = false;
  String _defaultPriority = 'medium';
  double _maxReportFileSize = 10.0;
  int _reportRetentionDays = 365;

  // Notification Settings
  bool _enableEmailNotifications = true;
  bool _enablePushNotifications = true;
  bool _enableSMSNotifications = false;
  bool _notifyOnNewReport = true;
  bool _notifyOnReportUpdate = true;
  bool _notifyOnHighPriority = true;
  String _notificationFrequency = 'immediate';

  // Security Settings
  bool _requireTwoFactor = false;
  bool _enablePasswordPolicy = true;
  int _passwordMinLength = 8;
  int _sessionTimeoutMinutes = 60;
  bool _enableLoginLogging = true;
  String _defaultUserRole = 'citizen';

  // System Settings
  bool _enableMaintenanceMode = false;
  bool _enableDebugMode = false;
  String _logLevel = 'info';
  int _databaseBackupInterval = 24;
  bool _enableAutoUpdates = false;
  double _cacheSize = 256.0;

  // Report Settings
  bool _requireReportApproval = false;
  bool _enableReportCategories = true;
  bool _allowReportEditing = true;
  int _maxPhotosPerReport = 5;
  bool _enableGeoTagging = true;
  String _reportStatusFlow = 'standard';

  // Integration Settings
  bool _enableGoogleMapsAPI = true;
  bool _enableSupabaseIntegration = true;
  bool _enableAnalyticsTracking = true;
  String _mapProvider = 'google';
  bool _enableThirdPartyAuth = false;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
  }

  void _setupAnimations() {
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
    
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Settings'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _exportSettings,
            icon: const Icon(Icons.download),
            tooltip: 'Export Settings',
          ),
          IconButton(
            onPressed: _importSettings,
            icon: const Icon(Icons.upload),
            tooltip: 'Import Settings',
          ),
          PopupMenuButton<String>(
            onSelected: _handleMenuAction,
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'reset',
                child: Row(
                  children: [
                    Icon(Icons.refresh, size: 20),
                    SizedBox(width: 8),
                    Text('Reset to Defaults'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'backup',
                child: Row(
                  children: [
                    Icon(Icons.backup, size: 20),
                    SizedBox(width: 8),
                    Text('Backup Settings'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'help',
                child: Row(
                  children: [
                    Icon(Icons.help, size: 20),
                    SizedBox(width: 8),
                    Text('Help'),
                  ],
                ),
              ),
            ],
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
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth > 1000) {
                      return _buildDesktopLayout();
                    } else if (constraints.maxWidth > 600) {
                      return _buildTabletLayout();
                    } else {
                      return _buildMobileLayout();
                    }
                  },
                ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _saveAllSettings,
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.save),
        label: const Text('Save Changes'),
      ),
    );
  }

  Widget _buildMobileLayout() {
    return Column(
      children: [
        _buildCategoryTabs(),
        Expanded(child: _buildSelectedCategory()),
      ],
    );
  }

  Widget _buildTabletLayout() {
    return Column(
      children: [
        _buildCategoryTabs(),
        Expanded(child: _buildSelectedCategory()),
      ],
    );
  }

  Widget _buildDesktopLayout() {
    return Row(
      children: [
        SizedBox(
          width: 300,
          child: _buildCategorySidebar(),
        ),
        const VerticalDivider(width: 1),
        Expanded(child: _buildSelectedCategory()),
      ],
    );
  }

  Widget _buildCategoryTabs() {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _settingsCategories.length,
        itemBuilder: (context, index) {
          final category = _settingsCategories[index];
          final isSelected = index == _selectedCategoryIndex;
          
          return GestureDetector(
            onTap: () => setState(() => _selectedCategoryIndex = index),
            child: Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? AppTheme.primaryColor : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected ? AppTheme.primaryColor : Colors.grey.shade300,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    category['icon'],
                    size: 18,
                    color: isSelected ? Colors.white : Colors.grey.shade600,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    category['title'],
                    style: TextStyle(
                      color: isSelected ? Colors.white : Colors.grey.shade800,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCategorySidebar() {
    return Container(
      color: Colors.grey.shade50,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _settingsCategories.length,
        itemBuilder: (context, index) {
          final category = _settingsCategories[index];
          final isSelected = index == _selectedCategoryIndex;
          
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            color: isSelected ? AppTheme.primaryColor : Colors.white,
            child: ListTile(
              leading: Icon(
                category['icon'],
                color: isSelected ? Colors.white : AppTheme.primaryColor,
              ),
              title: Text(
                category['title'],
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.black,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
              subtitle: Text(
                category['description'],
                style: TextStyle(
                  color: isSelected ? Colors.white70 : Colors.grey.shade600,
                  fontSize: 12,
                ),
              ),
              onTap: () => setState(() => _selectedCategoryIndex = index),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSelectedCategory() {
    switch (_selectedCategoryIndex) {
      case 0:
        return _buildGeneralSettings();
      case 1:
        return _buildNotificationSettings();
      case 2:
        return _buildSecuritySettings();
      case 3:
        return _buildSystemSettings();
      case 4:
        return _buildReportSettings();
      case 5:
        return _buildIntegrationSettings();
      default:
        return _buildGeneralSettings();
    }
  }

  Widget _buildGeneralSettings() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'General Settings',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Configure basic application settings and preferences',
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 24),
          
          _buildSettingsCard([
            _buildSwitchSetting(
              'Auto Assignment',
              'Automatically assign reports to appropriate departments',
              _enableAutoAssignment,
              (value) => setState(() => _enableAutoAssignment = value),
            ),
            _buildSwitchSetting(
              'Public Reporting',
              'Allow public users to submit reports',
              _enablePublicReporting,
              (value) => setState(() => _enablePublicReporting = value),
            ),
            _buildSwitchSetting(
              'Anonymous Reporting',
              'Allow users to submit reports anonymously',
              _enableAnonymousReporting,
              (value) => setState(() => _enableAnonymousReporting = value),
            ),
          ]),
          
          const SizedBox(height: 16),
          
          _buildSettingsCard([
            _buildDropdownSetting(
              'Default Priority',
              'Default priority level for new reports',
              _defaultPriority,
              ['low', 'medium', 'high', 'critical'],
              (value) => setState(() => _defaultPriority = value ?? 'medium'),
            ),
            _buildSliderSetting(
              'Max File Size (MB)',
              'Maximum size for uploaded files',
              _maxReportFileSize,
              1.0,
              50.0,
              (value) => setState(() => _maxReportFileSize = value),
            ),
            _buildNumberSetting(
              'Report Retention (Days)',
              'How long to keep resolved reports',
              _reportRetentionDays,
              (value) => setState(() => _reportRetentionDays = value ?? 365),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _buildNotificationSettings() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Notification Settings',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Configure how and when users receive notifications',
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 24),
          
          _buildSettingsCard([
            _buildSwitchSetting(
              'Email Notifications',
              'Send notifications via email',
              _enableEmailNotifications,
              (value) => setState(() => _enableEmailNotifications = value),
            ),
            _buildSwitchSetting(
              'Push Notifications',
              'Send push notifications to mobile devices',
              _enablePushNotifications,
              (value) => setState(() => _enablePushNotifications = value),
            ),
            _buildSwitchSetting(
              'SMS Notifications',
              'Send SMS text message notifications',
              _enableSMSNotifications,
              (value) => setState(() => _enableSMSNotifications = value),
            ),
          ]),
          
          const SizedBox(height: 16),
          
          _buildSettingsCard([
            _buildSwitchSetting(
              'New Report Alerts',
              'Notify administrators of new reports',
              _notifyOnNewReport,
              (value) => setState(() => _notifyOnNewReport = value),
            ),
            _buildSwitchSetting(
              'Report Update Alerts',
              'Notify when reports are updated',
              _notifyOnReportUpdate,
              (value) => setState(() => _notifyOnReportUpdate = value),
            ),
            _buildSwitchSetting(
              'High Priority Alerts',
              'Send immediate alerts for high priority reports',
              _notifyOnHighPriority,
              (value) => setState(() => _notifyOnHighPriority = value),
            ),
          ]),
          
          const SizedBox(height: 16),
          
          _buildSettingsCard([
            _buildDropdownSetting(
              'Notification Frequency',
              'How often to send notification summaries',
              _notificationFrequency,
              ['immediate', 'hourly', 'daily', 'weekly'],
              (value) => setState(() => _notificationFrequency = value ?? 'immediate'),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _buildSecuritySettings() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Security Settings',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Manage user security and access control settings',
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 24),
          
          _buildSettingsCard([
            _buildSwitchSetting(
              'Two-Factor Authentication',
              'Require 2FA for admin accounts',
              _requireTwoFactor,
              (value) => setState(() => _requireTwoFactor = value),
            ),
            _buildSwitchSetting(
              'Password Policy',
              'Enforce strong password requirements',
              _enablePasswordPolicy,
              (value) => setState(() => _enablePasswordPolicy = value),
            ),
            _buildSwitchSetting(
              'Login Logging',
              'Log all login attempts and activities',
              _enableLoginLogging,
              (value) => setState(() => _enableLoginLogging = value),
            ),
          ]),
          
          const SizedBox(height: 16),
          
          _buildSettingsCard([
            _buildNumberSetting(
              'Minimum Password Length',
              'Required minimum characters in passwords',
              _passwordMinLength,
              (value) => setState(() => _passwordMinLength = value ?? 8),
            ),
            _buildNumberSetting(
              'Session Timeout (Minutes)',
              'Automatic logout after inactivity',
              _sessionTimeoutMinutes,
              (value) => setState(() => _sessionTimeoutMinutes = value ?? 60),
            ),
            _buildDropdownSetting(
              'Default User Role',
              'Default role assigned to new users',
              _defaultUserRole,
              ['citizen', 'reporter', 'moderator'],
              (value) => setState(() => _defaultUserRole = value ?? 'citizen'),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _buildSystemSettings() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'System Settings',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'System configuration and maintenance options',
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 24),
          
          _buildSettingsCard([
            _buildSwitchSetting(
              'Maintenance Mode',
              'Enable maintenance mode to restrict access',
              _enableMaintenanceMode,
              (value) => setState(() => _enableMaintenanceMode = value),
            ),
            _buildSwitchSetting(
              'Debug Mode',
              'Enable debug logging and developer tools',
              _enableDebugMode,
              (value) => setState(() => _enableDebugMode = value),
            ),
            _buildSwitchSetting(
              'Auto Updates',
              'Automatically install system updates',
              _enableAutoUpdates,
              (value) => setState(() => _enableAutoUpdates = value),
            ),
          ]),
          
          const SizedBox(height: 16),
          
          _buildSettingsCard([
            _buildDropdownSetting(
              'Log Level',
              'System logging verbosity level',
              _logLevel,
              ['error', 'warning', 'info', 'debug'],
              (value) => setState(() => _logLevel = value ?? 'info'),
            ),
            _buildNumberSetting(
              'Database Backup Interval (Hours)',
              'How often to backup the database',
              _databaseBackupInterval,
              (value) => setState(() => _databaseBackupInterval = value ?? 24),
            ),
            _buildSliderSetting(
              'Cache Size (MB)',
              'Amount of memory to use for caching',
              _cacheSize,
              64.0,
              1024.0,
              (value) => setState(() => _cacheSize = value),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _buildReportSettings() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Report Settings',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Configure how reports are handled and processed',
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 24),
          
          _buildSettingsCard([
            _buildSwitchSetting(
              'Require Report Approval',
              'Reports need admin approval before being published',
              _requireReportApproval,
              (value) => setState(() => _requireReportApproval = value),
            ),
            _buildSwitchSetting(
              'Enable Categories',
              'Allow reports to be categorized',
              _enableReportCategories,
              (value) => setState(() => _enableReportCategories = value),
            ),
            _buildSwitchSetting(
              'Allow Report Editing',
              'Users can edit their submitted reports',
              _allowReportEditing,
              (value) => setState(() => _allowReportEditing = value),
            ),
            _buildSwitchSetting(
              'Enable Geo-tagging',
              'Automatically tag reports with location data',
              _enableGeoTagging,
              (value) => setState(() => _enableGeoTagging = value),
            ),
          ]),
          
          const SizedBox(height: 16),
          
          _buildSettingsCard([
            _buildNumberSetting(
              'Max Photos per Report',
              'Maximum number of photos allowed per report',
              _maxPhotosPerReport,
              (value) => setState(() => _maxPhotosPerReport = value ?? 5),
            ),
            _buildDropdownSetting(
              'Report Status Flow',
              'Workflow for processing reports',
              _reportStatusFlow,
              ['standard', 'fast-track', 'approval-required'],
              (value) => setState(() => _reportStatusFlow = value ?? 'standard'),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _buildIntegrationSettings() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Integration Settings',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Configure third-party services and integrations',
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 24),
          
          _buildSettingsCard([
            _buildSwitchSetting(
              'Google Maps API',
              'Enable Google Maps integration for location services',
              _enableGoogleMapsAPI,
              (value) => setState(() => _enableGoogleMapsAPI = value),
            ),
            _buildSwitchSetting(
              'Supabase Integration',
              'Use Supabase for authentication and storage',
              _enableSupabaseIntegration,
              (value) => setState(() => _enableSupabaseIntegration = value),
            ),
            _buildSwitchSetting(
              'Analytics Tracking',
              'Enable analytics and usage tracking',
              _enableAnalyticsTracking,
              (value) => setState(() => _enableAnalyticsTracking = value),
            ),
            _buildSwitchSetting(
              'Third-party Authentication',
              'Allow login with Google, Facebook, etc.',
              _enableThirdPartyAuth,
              (value) => setState(() => _enableThirdPartyAuth = value),
            ),
          ]),
          
          const SizedBox(height: 16),
          
          _buildSettingsCard([
            _buildDropdownSetting(
              'Map Provider',
              'Choose the default map service provider',
              _mapProvider,
              ['google', 'apple', 'openstreetmap'],
              (value) => setState(() => _mapProvider = value ?? 'google'),
            ),
          ]),
          
          const SizedBox(height: 16),
          
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'API Configuration',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _configureAPIs,
                    icon: const Icon(Icons.settings),
                    label: const Text('Configure API Keys'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      foregroundColor: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Manage API keys and external service configurations',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsCard(List<Widget> children) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: children,
        ),
      ),
    );
  }

  Widget _buildSwitchSetting(String title, String description, bool value, Function(bool) onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: AppTheme.primaryColor,
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownSetting(String title, String description, String value, List<String> options, Function(String?) onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(8),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: value,
                isExpanded: true,
                onChanged: onChanged,
                items: options.map((option) => DropdownMenuItem(
                  value: option,
                  child: Text(option.toUpperCase()),
                )).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSliderSetting(String title, String description, double value, double min, double max, Function(double) onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Text(
                value.toStringAsFixed(1),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
            ),
          ),
          Slider(
            value: value,
            min: min,
            max: max,
            onChanged: onChanged,
            activeColor: AppTheme.primaryColor,
          ),
        ],
      ),
    );
  }

  Widget _buildNumberSetting(String title, String description, int value, Function(int?) onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          TextFormField(
            initialValue: value.toString(),
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            onChanged: (text) => onChanged(int.tryParse(text)),
          ),
        ],
      ),
    );
  }

  void _saveAllSettings() async {
    setState(() => _isLoading = true);
    
    // Simulate saving settings
    await Future.delayed(const Duration(seconds: 2));
    
    setState(() => _isLoading = false);
    
    if (!mounted) return;
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Settings saved successfully'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _exportSettings() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Export Settings'),
        content: const Text('Export current settings configuration to a file?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Settings exported successfully'),
                  backgroundColor: Colors.green,
                ),
              );
            },
            child: const Text('Export'),
          ),
        ],
      ),
    );
  }

  void _importSettings() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Import Settings'),
        content: const Text('Select a settings configuration file to import. This will override current settings.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Settings imported successfully'),
                  backgroundColor: Colors.green,
                ),
              );
            },
            child: const Text('Import'),
          ),
        ],
      ),
    );
  }

  void _configureAPIs() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('API Configuration'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Google Maps API Key',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Supabase Project URL',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Analytics Tracking ID',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('API configuration saved'),
                  backgroundColor: Colors.green,
                ),
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _handleMenuAction(String action) {
    switch (action) {
      case 'reset':
        _resetToDefaults();
        break;
      case 'backup':
        _backupSettings();
        break;
      case 'help':
        _showHelp();
        break;
    }
  }

  void _resetToDefaults() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset to Defaults'),
        content: const Text('This will reset all settings to their default values. Are you sure?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              setState(() {
                // Reset all settings to default values
                _enableAutoAssignment = true;
                _enablePublicReporting = true;
                _enableAnonymousReporting = false;
                // ... reset other settings
              });
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Settings reset to defaults'),
                  backgroundColor: Colors.green,
                ),
              );
            },
            child: const Text('Reset'),
          ),
        ],
      ),
    );
  }

  void _backupSettings() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Settings backup created successfully'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _showHelp() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Settings Help'),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'General Settings',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text('Configure basic application behavior and preferences.'),
              SizedBox(height: 16),
              Text(
                'Notifications',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text('Set up how users receive alerts and notifications.'),
              SizedBox(height: 16),
              Text(
                'Security',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text('Manage user access control and security policies.'),
              SizedBox(height: 16),
              Text(
                'System',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text('Configure system maintenance and performance settings.'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}