import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/emergency_notification.dart';
import '../../services/sos_service.dart';
import '../../services/supabase_service.dart';
import '../../utils/constants.dart';
import '../all_reports_feed_screen.dart';
import '../ai_report_creation_screen.dart';
import '../profile_screen.dart';
import '../../widgets/sos_button_widget.dart';

class _DepartmentPortalStyle {
  final String emoji;
  final String bannerTitle;
  final String bannerSubtitle;
  final String statusLabel;
  final Color primary;
  final Color secondary;
  final Color accent;
  final Color backgroundStart;
  final Color backgroundEnd;
  final List<String> issueTypes;

  const _DepartmentPortalStyle({
    required this.emoji,
    required this.bannerTitle,
    required this.bannerSubtitle,
    required this.statusLabel,
    required this.primary,
    required this.secondary,
    required this.accent,
    required this.backgroundStart,
    required this.backgroundEnd,
    required this.issueTypes,
  });
}

class DepartmentPortalScreen extends StatefulWidget {
  final String? initialDepartment;

  const DepartmentPortalScreen({super.key, this.initialDepartment});

  @override
  State<DepartmentPortalScreen> createState() => _DepartmentPortalScreenState();
}

class _DepartmentPortalScreenState extends State<DepartmentPortalScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;
  static const double _navOverlayHeight = 88;

  int _currentIndex = 0;
  bool _isLoading = true;
  bool _isFeedRefreshing = false;
  int _feedRefreshNonce = 0;
  String _departmentName = 'Department';
  Department? _departmentTheme;

  List<Map<String, dynamic>> _reports = [];
  List<Map<String, dynamic>> _notifications = [];
  final Set<String> _readEmergencyIds = <String>{};
  final Set<String> _resolvingEmergencyIds = <String>{};
  final Set<String> _resolvedEmergencyIds = <String>{};
  final Set<String> _updatingReportIds = <String>{};
  bool _lastStatusUpdateUsedRpc = false;

  static const Map<String, _DepartmentPortalStyle> _styleByDepartment = {
    'Public Works Department (PWD)': _DepartmentPortalStyle(
      emoji: '🏗️',
      bannerTitle: 'Infrastructure Command',
      bannerSubtitle: 'Roads, bridges and public works progress',
      statusLabel: 'Work Status: In Execution',
      primary: Color(0xFF1D4ED8),
      secondary: Color(0xFF475569),
      accent: Color(0xFF60A5FA),
      backgroundStart: Color(0xFF4F46E5),
      backgroundEnd: Color(0xFF1E3A8A),
      issueTypes: ['Potholes', 'Road Damage', 'Bridge Issues'],
    ),
    'Water Supply & Sewerage Department': _DepartmentPortalStyle(
      emoji: '💧',
      bannerTitle: 'Water Flow Control',
      bannerSubtitle: 'Supply, leakage and drainage monitoring',
      statusLabel: 'Supply Flow: Stable',
      primary: Color(0xFF0891B2),
      secondary: Color(0xFF0E7490),
      accent: Color(0xFF22D3EE),
      backgroundStart: Color(0xFF6366F1),
      backgroundEnd: Color(0xFF06B6D4),
      issueTypes: ['Leakage', 'No Water', 'Drainage'],
    ),
    'Electricity Department': _DepartmentPortalStyle(
      emoji: '⚡',
      bannerTitle: 'Power Grid Console',
      bannerSubtitle: 'Outages and street-light operations',
      statusLabel: 'Grid Status: Active',
      primary: Color(0xFFFACC15),
      secondary: Color(0xFF111827),
      accent: Color(0xFFFDE047),
      backgroundStart: Color(0xFF4C1D95),
      backgroundEnd: Color(0xFFFACC15),
      issueTypes: ['Power Cut', 'Street Light', 'Voltage Issue'],
    ),
    'Sanitation & Waste Management Department': _DepartmentPortalStyle(
      emoji: '🗑️',
      bannerTitle: 'Clean City Board',
      bannerSubtitle: 'Waste clearance and street cleaning updates',
      statusLabel: 'Cleaning Schedule: Ongoing',
      primary: Color(0xFF16A34A),
      secondary: Color(0xFF7C5E3C),
      accent: Color(0xFF4ADE80),
      backgroundStart: Color(0xFF4F46E5),
      backgroundEnd: Color(0xFF22C55E),
      issueTypes: ['Garbage', 'Street Cleaning', 'Waste Overflow'],
    ),
    'Traffic Department': _DepartmentPortalStyle(
      emoji: '🚦',
      bannerTitle: 'Traffic Signal Center',
      bannerSubtitle: 'Signal health, jams and route bottlenecks',
      statusLabel: 'Traffic Status: Moderate',
      primary: Color(0xFFDC2626),
      secondary: Color(0xFF111827),
      accent: Color(0xFFFBBF24),
      backgroundStart: Color(0xFF7C3AED),
      backgroundEnd: Color(0xFFEF4444),
      issueTypes: ['Traffic Jam', 'Signal Issue', 'Route Block'],
    ),
    'Law & Order (Police) Department': _DepartmentPortalStyle(
      emoji: '🚔',
      bannerTitle: 'Safety Response Desk',
      bannerSubtitle: 'Security alerts and action tracking',
      statusLabel: 'Response Mode: Alert',
      primary: Color(0xFF1E3A8A),
      secondary: Color(0xFFB91C1C),
      accent: Color(0xFF60A5FA),
      backgroundStart: Color(0xFF1E3A8A),
      backgroundEnd: Color(0xFF7C3AED),
      issueTypes: ['Theft', 'Safety', 'Emergency Alert'],
    ),
    'Environment & Parks Department': _DepartmentPortalStyle(
      emoji: '🌳',
      bannerTitle: 'Eco Watch Panel',
      bannerSubtitle: 'Parks, trees and pollution impact',
      statusLabel: 'Eco Score: Improving',
      primary: Color(0xFF15803D),
      secondary: Color(0xFF22C55E),
      accent: Color(0xFF86EFAC),
      backgroundStart: Color(0xFF6D28D9),
      backgroundEnd: Color(0xFF4ADE80),
      issueTypes: ['Tree Cutting', 'Pollution', 'Park Damage'],
    ),
    'Public Health Department': _DepartmentPortalStyle(
      emoji: '🏥',
      bannerTitle: 'Health Alert Board',
      bannerSubtitle: 'Hygiene and disease-risk monitoring',
      statusLabel: 'Risk Level: Medium',
      primary: Color(0xFFDC2626),
      secondary: Color(0xFFFFFFFF),
      accent: Color(0xFFFCA5A5),
      backgroundStart: Color(0xFF7C3AED),
      backgroundEnd: Color(0xFFF87171),
      issueTypes: ['Mosquito', 'Hygiene', 'Public Health'],
    ),
  };

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    try {
      await _loadDepartmentContext();
      await Future.wait([_loadReports(), _loadNotifications()]);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loadDepartmentContext() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;

    if (widget.initialDepartment != null &&
        widget.initialDepartment!.trim().isNotEmpty) {
      _departmentName = widget.initialDepartment!.trim();
      _departmentTheme = DepartmentExtension.fromString(_departmentName);
      return;
    }

    final adminRow = await _supabase
        .from('department_admins')
        .select('department')
        .eq('user_id', user.id)
        .eq('status', 'active')
        .maybeSingle();

    final departmentFromDb = (adminRow?['department'] ?? '').toString().trim();
    if (departmentFromDb.isNotEmpty) {
      _departmentName = departmentFromDb;
      _departmentTheme = DepartmentExtension.fromString(_departmentName);
      return;
    }

    final metadataDepartment = (user.userMetadata?['department'] ?? '')
        .toString()
        .trim();
    if (metadataDepartment.isNotEmpty) {
      _departmentName = metadataDepartment;
      _departmentTheme = DepartmentExtension.fromString(_departmentName);
      return;
    }

    final userEmail = (user.email ?? '').trim();
    if (userEmail.isNotEmpty) {
      final adminByEmail = await _supabase
          .from('department_admins')
          .select('department')
          .eq('email', userEmail)
          .eq('status', 'active')
          .maybeSingle();

      final departmentByEmail = (adminByEmail?['department'] ?? '')
          .toString()
          .trim();
      if (departmentByEmail.isNotEmpty) {
        _departmentName = departmentByEmail;
        _departmentTheme = DepartmentExtension.fromString(_departmentName);
      }
    }
  }

  Future<void> _loadReports() async {
    List<Map<String, dynamic>> allRows = const [];

    final selectCandidates = <String?>[
      'id, user_id, title, description, status, priority, category, department, assigned_department, assigned_to, user_name, created_at, image_urls, resolution_image_urls',
      'id, user_id, title, description, status, priority, category, department, assigned_to, user_name, created_at, image_urls',
      null,
    ];

    for (final candidate in selectCandidates) {
      try {
        final query = candidate == null
            ? _supabase.from('reports').select()
            : _supabase.from('reports').select(candidate);
        final reports = await query.order('created_at', ascending: false);
        allRows = List<Map<String, dynamic>>.from(reports as List);
        break;
      } catch (e) {
        if (kDebugMode) {
          print('⚠️ Reports query variant failed: $e');
        }
      }
    }

    if (mounted) {
      final filtered = allRows
          .where(_matchesCurrentDepartment)
          .toList(growable: false);

      setState(() {
        _reports = filtered;
      });
    }
  }

  bool _matchesCurrentDepartment(Map<String, dynamic> report) {
    final current = _resolvedDepartmentName;
    final currentNormalized = _normalizeDepartmentName(current);

    final candidates = <String>[
      (report['department'] ?? '').toString(),
      (report['assigned_department'] ?? '').toString(),
      (report['assigned_to'] ?? '').toString(),
    ].where((v) => v.trim().isNotEmpty).toList(growable: false);

    for (final raw in candidates) {
      final normalized = _normalizeDepartmentName(raw);
      if (normalized == currentNormalized) {
        return true;
      }

      final candidateDepartment = DepartmentExtension.fromString(raw);
      if (candidateDepartment != null) {
        final candidateDisplay = _normalizeDepartmentName(
          candidateDepartment.displayName,
        );
        if (candidateDisplay == currentNormalized) {
          return true;
        }
      }
    }

    final categoryRaw = (report['category'] ?? '').toString().toLowerCase();
    final titleRaw = (report['title'] ?? '').toString().toLowerCase();
    final descriptionRaw = (report['description'] ?? '')
        .toString()
        .toLowerCase();
    final searchableText = '$categoryRaw $titleRaw $descriptionRaw';
    final currentDepartment = DepartmentExtension.fromString(current);
    if (currentDepartment == null) {
      // Fail open so data does not disappear when department metadata is unexpected.
      return true;
    }

    switch (currentDepartment) {
      case Department.publicWorks:
        return searchableText.contains('infrastructure') ||
            searchableText.contains('road');
      case Department.waterResources:
        return searchableText.contains('water');
      case Department.powerEnergy:
        return searchableText.contains('utilities') ||
            searchableText.contains('electric') ||
            searchableText.contains('power') ||
            searchableText.contains('streetlight') ||
            searchableText.contains('street light') ||
            searchableText.contains('power cut') ||
            searchableText.contains('voltage') ||
            searchableText.contains('outage') ||
            searchableText.contains('line down');
      case Department.ruralUrbanDevelopment:
        return searchableText.contains('sanitation') ||
            searchableText.contains('waste') ||
            searchableText.contains('garbage');
      case Department.transportTraffic:
        return searchableText.contains('traffic') ||
            searchableText.contains('transport');
      case Department.lawOrder:
        return searchableText.contains('security') ||
            searchableText.contains('safety') ||
            searchableText.contains('law');
      case Department.environment:
        return searchableText.contains('environment') ||
            searchableText.contains('park');
      case Department.healthSanitation:
        return searchableText.contains('health');
    }
  }

  Future<void> _loadNotifications() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;

    List<Map<String, dynamic>> rows = const [];
    final selectCandidates = <String?>[
      'id, title, message, type, is_read, created_at, metadata',
      'id, title, message, type, is_read, created_at',
      null,
    ];

    for (final candidate in selectCandidates) {
      try {
        final query = candidate == null
            ? _supabase.from('notifications').select()
            : _supabase.from('notifications').select(candidate);
        final notifications = await query
            .eq('user_id', user.id)
            .order('created_at', ascending: false)
            .limit(100);
        rows = List<Map<String, dynamic>>.from(notifications as List);
        break;
      } catch (e) {
        if (kDebugMode) {
          print('⚠️ Notifications query variant failed: $e');
        }
      }
    }

    if (mounted) {
      final filtered = rows.where((notification) {
        final metadataRaw = notification['metadata'];
        if (metadataRaw is! Map) return true;

        final metadata = Map<String, dynamic>.from(metadataRaw as Map);
        final department = (metadata['department'] ?? '').toString().trim();
        if (department.isEmpty) return true;

        // Keep global SOS notifications visible for every department.
        if (department.toUpperCase() == 'ALL_DEPARTMENTS') return true;

        final notificationDept = DepartmentExtension.fromString(department);
        final currentDept = DepartmentExtension.fromString(_departmentName);
        if (notificationDept != null && currentDept != null) {
          return notificationDept == currentDept;
        }

        return department.toLowerCase() == _departmentName.toLowerCase();
      }).toList();

      final readEmergencyIds = <String>{};
      for (final n in filtered) {
        final metadataRaw = n['metadata'];
        if (metadataRaw is! Map) continue;
        final metadata = Map<String, dynamic>.from(metadataRaw as Map);
        final emergencyId = (metadata['emergency_id'] ?? '').toString();
        if (emergencyId.isEmpty) continue;
        final isRead = n['is_read'] == true;
        if (isRead) {
          readEmergencyIds.add(emergencyId);
        }
      }

      setState(() {
        _notifications = filtered;
        _readEmergencyIds
          ..clear()
          ..addAll(readEmergencyIds);
      });
    }
  }

  String _normalizeDepartmentName(String value) {
    return value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  String get _resolvedDepartmentName {
    final themedName = _departmentTheme?.displayName;
    if (themedName != null && themedName.trim().isNotEmpty) {
      return themedName;
    }
    return _departmentName;
  }

  _DepartmentPortalStyle get _style {
    final direct = _styleByDepartment[_departmentName];
    if (direct != null) {
      return direct;
    }

    final themedName = _departmentTheme?.displayName;
    if (themedName != null) {
      final themedDirect = _styleByDepartment[themedName];
      if (themedDirect != null) {
        return themedDirect;
      }
    }

    final normalizedTarget = _normalizeDepartmentName(_departmentName);
    _DepartmentPortalStyle? themed;
    for (final entry in _styleByDepartment.entries) {
      final normalizedKey = _normalizeDepartmentName(entry.key);
      if (normalizedKey == normalizedTarget) {
        themed = entry.value;
        break;
      }
    }

    if (themed != null) {
      return themed;
    }

    return _DepartmentPortalStyle(
      emoji: _departmentTheme?.icon ?? '🏢',
      bannerTitle: 'Department Operations',
      bannerSubtitle: 'Issues and progress tracking',
      statusLabel: 'Status: Active',
      primary: _departmentTheme?.primaryColor ?? const Color(0xFF0F766E),
      secondary: _departmentTheme?.accentColor ?? const Color(0xFF14B8A6),
      accent: (_departmentTheme?.accentColor ?? const Color(0xFF2DD4BF)),
      backgroundStart: const Color(0xFF4F46E5),
      backgroundEnd: const Color(0xFF0F766E),
      issueTypes: const ['Issue Type 1', 'Issue Type 2', 'Issue Type 3'],
    );
  }

  Color get _primary => _style.primary;
  Color get _accent => _style.accent;

  EdgeInsets _tabPadding({double horizontal = 16}) {
    final bottomSafeInset = MediaQuery.of(context).padding.bottom;
    return EdgeInsets.fromLTRB(
      horizontal,
      16,
      horizontal,
      16 + _navOverlayHeight + bottomSafeInset,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: false,
      backgroundColor: _style.backgroundStart,
      appBar: AppBar(
        elevation: 0,
        automaticallyImplyLeading: false,
        foregroundColor: Colors.white,
        title: Text('${_style.emoji} $_resolvedDepartmentName'),
        actions: [
          if (_currentIndex == 2)
            IconButton(
              tooltip: 'Refresh feed',
              onPressed: _isFeedRefreshing ? null : _refreshFeedOnly,
              icon: _isFeedRefreshing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.refresh),
            ),
        ],
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [_primary, _style.secondary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
      body: _isLoading
          ? Stack(
              children: [
                _buildBackgroundLayer(),
                const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              ],
            )
          : Stack(
              children: [
                _buildBackgroundLayer(),
                IndexedStack(
                  index: _currentIndex,
                  children: [
                    _buildDashboardTab(),
                    _buildProblemsTab(),
                    _buildFeedTab(),
                    _buildReportTab(),
                    _buildNotificationsTab(),
                    _buildSOSTab(),
                    _buildProfileTab(),
                  ],
                ),
                Transform.scale(
                  scale: 0.82,
                  child: SOSButtonWidget(
                    alignment: Alignment.centerRight,
                    onSOSTriggered: () {
                      debugPrint('✅ Department SOS triggered');
                    },
                  ),
                ),
              ],
            ),
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          backgroundColor: Colors.white.withValues(alpha: 0.92),
          indicatorColor: _primary.withValues(alpha: 0.2),
          iconTheme: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return IconThemeData(
              color: selected ? _primary : const Color(0xFF64748B),
            );
          }),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return TextStyle(
              color: selected ? _primary : const Color(0xFF64748B),
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              fontSize: 12,
            );
          }),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) async {
            setState(() => _currentIndex = index);
            if (index == 0 || index == 1 || index == 4) {
              await Future.wait([_loadReports(), _loadNotifications()]);
            }
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              label: 'Dashboard',
            ),
            NavigationDestination(
              icon: Icon(Icons.build_circle_outlined),
              label: 'Problems',
            ),
            NavigationDestination(
              icon: Icon(Icons.dynamic_feed_outlined),
              label: 'Feed',
            ),
            NavigationDestination(
              icon: Icon(Icons.add_circle_outline),
              label: 'Report',
            ),
            NavigationDestination(
              icon: Icon(Icons.notifications_active_outlined),
              label: 'Alerts',
            ),
            NavigationDestination(icon: Icon(Icons.sos_outlined), label: 'SOS'),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBackgroundLayer() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_style.backgroundStart, _style.backgroundEnd],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -40,
            right: -30,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _accent.withValues(alpha: 0.2),
              ),
            ),
          ),
          Positioned(
            bottom: 60,
            left: -40,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardTab() {
    final submitted = _reports.where((r) => _statusOf(r) == 'submitted').length;
    final inProgress = _reports
        .where(
          (r) => _statusOf(r) == 'inprogress' || _statusOf(r) == 'underreview',
        )
        .length;
    final resolved = _reports.where((r) => _statusOf(r) == 'resolved').length;

    return ListView(
      padding: _tabPadding(),
      children: [
        _buildDepartmentBanner(),
        const SizedBox(height: 14),
        _buildIssueTypeStrip(),
        const SizedBox(height: 14),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _metricCard(
              'Total Reports',
              _reports.length.toString(),
              Icons.assignment_rounded,
              _primary,
            ),
            _metricCard(
              'Submitted',
              submitted.toString(),
              Icons.upload_file_rounded,
              Colors.orange,
            ),
            _metricCard(
              'In Progress',
              inProgress.toString(),
              Icons.settings_suggest_rounded,
              Colors.blue,
            ),
            _metricCard(
              'Resolved',
              resolved.toString(),
              Icons.verified_rounded,
              Colors.green,
            ),
          ],
        ),
        const SizedBox(height: 20),
        _buildSectionTitle('📌 Recent Problems'),
        const SizedBox(height: 10),
        _buildDepartmentStatusWidget(),
        const SizedBox(height: 10),
        ..._reports.take(5).map(_reportTile),
      ],
    );
  }

  Widget _buildProblemsTab() {
    return ListView(
      padding: _tabPadding(),
      children: [
        _buildSectionTitle('${_style.emoji} Assigned Problems'),
        const SizedBox(height: 10),
        _buildIssueTypeStrip(),
        const SizedBox(height: 10),
        if (_reports.isEmpty)
          const _EmptyState(message: 'No department problems yet')
        else
          ..._reports.map(_reportTile),
      ],
    );
  }

  Widget _buildFeedTab() {
    // Reuse the exact user feed layout for consistency.
    return AllReportsFeedScreen(key: ValueKey('dept-feed-$_feedRefreshNonce'));
  }

  Future<void> _refreshFeedOnly() async {
    setState(() => _isFeedRefreshing = true);
    await Future<void>.delayed(const Duration(milliseconds: 250));

    if (!mounted) return;
    setState(() {
      _feedRefreshNonce++;
      _isFeedRefreshing = false;
    });

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Feed refreshed')));
  }

  Widget _buildReportTab() {
    // Reuse the exact user report creation layout.
    return const AIReportCreationScreen();
  }

  Widget _buildProfileTab() {
    // Reuse the exact user profile layout.
    return const ProfileScreen();
  }

  Widget _buildNotificationsTab() {
    if (_notifications.isEmpty) {
      return const Center(
        child: _EmptyState(message: 'No notifications for this department'),
      );
    }

    return ListView.builder(
      padding: _tabPadding(),
      itemCount: _notifications.length,
      itemBuilder: (_, index) {
        final n = _notifications[index];
        final metadata = n['metadata'] is Map
            ? Map<String, dynamic>.from(n['metadata'] as Map)
            : <String, dynamic>{};
        final reportTitle = (metadata['title'] ?? '').toString();

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: _cardDecoration(_primary),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: _primary.withValues(alpha: 0.15),
              child: Icon(Icons.notifications, color: _primary),
            ),
            title: Text(
              (n['title'] ?? 'Notification').toString(),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text((n['message'] ?? '').toString()),
                if (reportTitle.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Report: $reportTitle',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSOSTab() {
    return StreamBuilder<List<EmergencyNotification>>(
      stream: SOSService.getAllEmergenciesStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: Colors.white),
          );
        }

        final allAlerts = snapshot.data ?? const <EmergencyNotification>[];
        final alerts = allAlerts
            .where((e) => !e.isResolved)
            .toList(growable: false);

        final fallbackAlerts = _extractSOSFallbackAlerts();
        final useFallback = snapshot.hasError || alerts.isEmpty;
        final hasFallback = fallbackAlerts.isNotEmpty;

        if (!hasFallback && alerts.isEmpty) {
          return const Center(
            child: _EmptyState(message: 'No active SOS alerts'),
          );
        }

        if (useFallback && hasFallback) {
          return ListView.builder(
            padding: _tabPadding(),
            itemCount: fallbackAlerts.length,
            itemBuilder: (_, index) {
              final alert = fallbackAlerts[index];
              final emergencyId = (alert['emergency_id'] ?? '').toString();
              final problem = (alert['description'] ?? '').toString().trim();
              final address = (alert['address'] ?? 'Unknown location')
                  .toString();
              final sender = (alert['sender_name'] ?? 'Citizen').toString();
              final emergencyType = (alert['emergency_type'] ?? 'sos')
                  .toString()
                  .toUpperCase();

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: _cardDecoration(const Color(0xFFDC2626)),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: const Color(
                              0xFFDC2626,
                            ).withValues(alpha: 0.12),
                            child: const Text(
                              '🚨',
                              style: TextStyle(fontSize: 20),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'SOS by $sender',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          const Text(
                            'ACTIVE',
                            style: TextStyle(
                              color: Color(0xFFB91C1C),
                              fontWeight: FontWeight.w800,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Problem: ${problem.isEmpty ? 'Emergency assistance required' : problem}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      Text('Location: $address'),
                      const SizedBox(height: 8),
                      _smallChip('Type $emergencyType'),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: emergencyId.isEmpty
                            ? null
                            : () => _markSOSAsRead(emergencyId),
                        icon: const Icon(Icons.mark_email_read_outlined),
                        label: const Text('Mark Read'),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        }

        return ListView.builder(
          padding: _tabPadding(),
          itemCount: alerts.length,
          itemBuilder: (_, index) {
            final emergency = alerts[index];
            final problem = (emergency.description ?? '').trim();
            final hasProblem = problem.isNotEmpty;

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: _cardDecoration(const Color(0xFFDC2626)),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: const Color(
                            0xFFDC2626,
                          ).withValues(alpha: 0.12),
                          child: Text(
                            emergency.emoji,
                            style: const TextStyle(fontSize: 20),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'SOS by ${emergency.userName}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                              Text(
                                _timeAgo(emergency.createdAt),
                                style: const TextStyle(
                                  color: Colors.black54,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEE2E2),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Text(
                            'ACTIVE',
                            style: TextStyle(
                              color: Color(0xFFB91C1C),
                              fontWeight: FontWeight.w800,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Problem: ${hasProblem ? problem : 'Emergency assistance required'}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Location: ${emergency.address.isEmpty ? 'Unknown location' : emergency.address}',
                      style: const TextStyle(color: Colors.black87),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _smallChip(
                          'From ${emergency.userPhone.isEmpty ? 'N/A' : emergency.userPhone}',
                        ),
                        _smallChip(
                          'Type ${emergency.emergencyType.toUpperCase()}',
                        ),
                        _smallChip(
                          'Notified ${emergency.notifiedTo.length} groups',
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _openMap(
                              lat: emergency.latitude,
                              lon: emergency.longitude,
                              fallbackText: emergency.address,
                            ),
                            icon: const Icon(Icons.map_outlined),
                            label: const Text('Open Map'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isEmergencyRead(emergency.id)
                                ? null
                                : () => _markSOSAsRead(emergency.id),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: _isEmergencyRead(emergency.id)
                                  ? Colors.green
                                  : null,
                              side: BorderSide(
                                color: _isEmergencyRead(emergency.id)
                                    ? Colors.green
                                    : const Color(0xFF94A3B8),
                              ),
                              backgroundColor: _isEmergencyRead(emergency.id)
                                  ? Colors.green.withValues(alpha: 0.10)
                                  : null,
                            ),
                            icon: Icon(
                              _isEmergencyRead(emergency.id)
                                  ? Icons.done_all
                                  : Icons.mark_email_read_outlined,
                            ),
                            label: Text(
                              _isEmergencyRead(emergency.id)
                                  ? 'Marked Read'
                                  : 'Mark Read',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed:
                                (_resolvingEmergencyIds.contains(
                                      emergency.id,
                                    ) ||
                                    _isEmergencyResolved(emergency.id))
                                ? null
                                : () => _resolveSOS(emergency.id),
                            style: FilledButton.styleFrom(
                              backgroundColor:
                                  _isEmergencyResolved(emergency.id)
                                  ? Colors.green
                                  : null,
                            ),
                            icon: _resolvingEmergencyIds.contains(emergency.id)
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Icon(
                                    _isEmergencyResolved(emergency.id)
                                        ? Icons.check_circle
                                        : Icons.check_circle_outline,
                                  ),
                            label: Text(
                              _isEmergencyResolved(emergency.id)
                                  ? 'Resolved'
                                  : _resolvingEmergencyIds.contains(
                                      emergency.id,
                                    )
                                  ? 'Resolving...'
                                  : 'Mark Resolved',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  List<Map<String, dynamic>> _extractSOSFallbackAlerts() {
    final alerts = <Map<String, dynamic>>[];
    for (final notification in _notifications) {
      final metadataRaw = notification['metadata'];
      if (metadataRaw is! Map) continue;
      final metadata = Map<String, dynamic>.from(metadataRaw as Map);
      final emergencyId = (metadata['emergency_id'] ?? '').toString();
      if (emergencyId.isEmpty) continue;
      alerts.add(metadata);
    }

    return alerts;
  }

  Widget _smallChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: Colors.black.withValues(alpha: 0.05),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }

  bool _isEmergencyRead(String emergencyId) {
    if (_readEmergencyIds.contains(emergencyId)) return true;
    for (final n in _notifications) {
      final metadataRaw = n['metadata'];
      if (metadataRaw is! Map) continue;
      final metadata = Map<String, dynamic>.from(metadataRaw as Map);
      final candidate = (metadata['emergency_id'] ?? '').toString();
      if (candidate == emergencyId && n['is_read'] == true) {
        return true;
      }
    }
    return false;
  }

  bool _isEmergencyResolved(String emergencyId) {
    return _resolvedEmergencyIds.contains(emergencyId);
  }

  Future<void> _openMap({
    required double lat,
    required double lon,
    String? fallbackText,
  }) async {
    double resolvedLat = lat;
    double resolvedLon = lon;

    if ((resolvedLat == 0 && resolvedLon == 0) &&
        fallbackText != null &&
        fallbackText.trim().isNotEmpty) {
      final regex = RegExp(r'(-?\d+\.\d+)\s*,\s*(-?\d+\.\d+)');
      final match = regex.firstMatch(fallbackText);
      if (match != null) {
        resolvedLat = double.tryParse(match.group(1) ?? '') ?? 0;
        resolvedLon = double.tryParse(match.group(2) ?? '') ?? 0;
      }
    }

    if (resolvedLat == 0 && resolvedLon == 0) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Location coordinates not available for this SOS'),
        ),
      );
      return;
    }

    final uri = Uri.parse(
      'https://maps.google.com/?q=$resolvedLat,$resolvedLon',
    );
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
        mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open map location')),
      );
    }
  }

  Future<void> _markSOSAsRead(String emergencyId) async {
    final user = _supabase.auth.currentUser;
    if (user == null) return;

    try {
      final rows = await _supabase
          .from('notifications')
          .select('id, metadata')
          .eq('user_id', user.id);

      final idsToMark = <String>[];
      for (final row in (rows as List)) {
        final id = row['id']?.toString();
        final metadataRaw = row['metadata'];
        if (id == null || metadataRaw is! Map) continue;

        final metadata = Map<String, dynamic>.from(metadataRaw as Map);
        final candidateEmergencyId = (metadata['emergency_id'] ?? '')
            .toString()
            .trim();
        if (candidateEmergencyId == emergencyId) {
          idsToMark.add(id);
        }
      }

      if (idsToMark.isNotEmpty) {
        await _supabase
            .from('notifications')
            .update({'is_read': true})
            .inFilter('id', idsToMark);
      }

      if (!mounted) return;
      setState(() => _readEmergencyIds.add(emergencyId));
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('SOS marked as read')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to mark SOS as read: $e')));
    }
  }

  Future<void> _resolveSOS(String emergencyId) async {
    if (_resolvingEmergencyIds.contains(emergencyId)) return;

    setState(() {
      _resolvingEmergencyIds.add(emergencyId);
    });

    try {
      final ok = await SOSService.markSOSAsResolved(emergencyId);
      if (!mounted) return;

      if (ok) {
        setState(() {
          _resolvedEmergencyIds.add(emergencyId);
        });
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok ? 'SOS marked as resolved' : 'Failed to resolve SOS',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to resolve SOS: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _resolvingEmergencyIds.remove(emergencyId);
        });
      }
    }
  }

  String _timeAgo(DateTime dateTime) {
    final diff = DateTime.now().difference(dateTime);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  Widget _buildLeaderboardTab() {
    final Map<String, int> scoreBoard = {};
    for (final report in _reports) {
      final reporter = (report['user_name'] ?? 'Unknown Citizen').toString();
      scoreBoard[reporter] = (scoreBoard[reporter] ?? 0) + 1;
    }

    final entries = scoreBoard.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    if (entries.isEmpty) {
      return const Center(
        child: _EmptyState(message: 'No leaderboard data yet'),
      );
    }

    return ListView.builder(
      padding: _tabPadding(),
      itemCount: entries.length,
      itemBuilder: (_, index) {
        final e = entries[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: _cardDecoration(_primary),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: _primary.withValues(alpha: 0.15),
              child: Text(
                '${index + 1}',
                style: TextStyle(color: _primary, fontWeight: FontWeight.bold),
              ),
            ),
            title: Text(
              e.key,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            trailing: Text(
              '${e.value} reports',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        );
      },
    );
  }

  Widget _metricCard(String label, String value, IconData icon, Color color) {
    return SizedBox(
      width: 170,
      child: Container(
        decoration: _cardDecoration(_primary),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color),
              const SizedBox(height: 8),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(label, style: const TextStyle(color: Colors.black54)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _reportTile(Map<String, dynamic> report) {
    final reportId = (report['id'] ?? '').toString();
    final normalizedStatus = _statusOf(report);
    final canReview = _isSubmittedStatus(normalizedStatus);
    final canStartWorking = _isUnderReviewStatus(normalizedStatus);
    final canFinish = _isInProgressStatus(normalizedStatus);
    final isUpdating = _updatingReportIds.contains(reportId);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: _cardDecoration(_primary),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final isCompact = constraints.maxWidth < 430;

                return Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          backgroundColor: _primary.withValues(alpha: 0.12),
                          child: Icon(
                            Icons.report_problem_outlined,
                            color: _primary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                (report['title'] ?? 'Untitled Problem')
                                    .toString(),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                (report['description'] ?? '').toString(),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                        if (!isCompact) ...[
                          const SizedBox(width: 8),
                          _statusChip(normalizedStatus),
                        ],
                      ],
                    ),
                    if (isCompact) ...[
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: _statusChip(normalizedStatus),
                      ),
                    ],
                  ],
                );
              },
            ),
            const SizedBox(height: 6),
            Builder(
              builder: (context) {
                final imageUrl = _extractFirstReportImageUrl(report);
                if (imageUrl == null || imageUrl.isEmpty) {
                  return const SizedBox.shrink();
                }

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: AspectRatio(
                      aspectRatio: 16 / 9,
                      child: Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            color: const Color(0xFFE2E8F0),
                            alignment: Alignment.center,
                            child: const Text(
                              'Image unavailable',
                              style: TextStyle(color: Color(0xFF64748B)),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                );
              },
            ),
            Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: _buildIssueTypeTag(report),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    _timeAgo(
                      DateTime.tryParse(
                            (report['created_at'] ?? '').toString(),
                          ) ??
                          DateTime.now(),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.black45, fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _buildWorkflowTimeline(normalizedStatus),
            if (canReview) ...[
              const SizedBox(height: 10),
              LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 380;

                  if (compact) {
                    return Column(
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: isUpdating
                                ? null
                                : () => _acceptReport(report),
                            icon: const Icon(Icons.check_circle_outline),
                            label: const Text('Accept'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: isUpdating
                                ? null
                                : () => _rejectReport(report),
                            icon: const Icon(Icons.cancel_outlined),
                            label: Text(isUpdating ? 'Updating...' : 'Reject'),
                          ),
                        ),
                      ],
                    );
                  }

                  return Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: isUpdating
                              ? null
                              : () => _acceptReport(report),
                          icon: const Icon(Icons.check_circle_outline),
                          label: const Text('Accept'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: isUpdating
                              ? null
                              : () => _rejectReport(report),
                          icon: const Icon(Icons.cancel_outlined),
                          label: Text(isUpdating ? 'Updating...' : 'Reject'),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
            if (canStartWorking) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: isUpdating
                      ? null
                      : () => _moveReportToWorking(report),
                  icon: const Icon(Icons.play_circle_outline),
                  label: Text(isUpdating ? 'Updating...' : 'Start Working'),
                ),
              ),
            ],
            if (canFinish) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: isUpdating ? null : () => _finishReport(report),
                  icon: const Icon(Icons.task_alt),
                  label: Text(
                    isUpdating ? 'Updating...' : 'Finish & Give Reward Points',
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _acceptReport(Map<String, dynamic> report) async {
    await _updateReportStatusForDepartment(
      report: report,
      status: 'under_review',
    );
  }

  Future<void> _rejectReport(Map<String, dynamic> report) async {
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reject Problem'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Add a reason (optional):'),
            const SizedBox(height: 10),
            TextField(
              controller: reasonController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Reason for rejection',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Reject'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await _updateReportStatusForDepartment(
      report: report,
      status: 'rejected',
      rejectionReason: reasonController.text.trim(),
    );
  }

  Future<void> _moveReportToWorking(Map<String, dynamic> report) async {
    await _updateReportStatusForDepartment(
      report: report,
      status: 'in_progress',
    );
  }

  Future<void> _finishReport(Map<String, dynamic> report) async {
    final pointsController = TextEditingController(text: '200');
    XFile? selectedProofImage;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('Finish Problem & Reward'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Department can set reward points for this user:'),
                  const SizedBox(height: 10),
                  TextField(
                    controller: pointsController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Reward points',
                      hintText: 'Default 200',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final image = await ImagePicker().pickImage(
                        source: ImageSource.gallery,
                        imageQuality: 85,
                      );
                      if (image != null) {
                        setDialogState(() => selectedProofImage = image);
                      }
                    },
                    icon: const Icon(Icons.image_outlined),
                    label: const Text('Attach Proof Image (optional)'),
                  ),
                  if (selectedProofImage != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Attached: ${selectedProofImage!.name}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Finish'),
              ),
            ],
          ),
        );
      },
    );

    if (confirmed != true) return;

    final points = int.tryParse(pointsController.text.trim()) ?? 200;
    if (points < 0) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Points cannot be negative')),
      );
      return;
    }

    await _updateReportStatusForDepartment(
      report: report,
      status: 'resolved',
      rewardPoints: points,
      proofImage: selectedProofImage,
    );
  }

  Future<void> _updateReportStatusForDepartment({
    required Map<String, dynamic> report,
    required String status,
    String? rejectionReason,
    int? rewardPoints,
    XFile? proofImage,
  }) async {
    final reportId = (report['id'] ?? '').toString();
    if (reportId.isEmpty || _updatingReportIds.contains(reportId)) return;

    setState(() => _updatingReportIds.add(reportId));

    try {
      final appliedStatus = await _applyReportStatusUpdate(
        reportId: reportId,
        requestedStatus: status,
        rejectionReason: rejectionReason,
        rewardPoints: rewardPoints,
      );

      var reportUserId = (report['user_id'] ?? '').toString().trim();
      if (reportUserId.isEmpty) {
        reportUserId = await _resolveReportOwnerId(reportId);
      }
      if (reportUserId.isNotEmpty) {
        String? proofImageUrl;
        if (appliedStatus == 'resolved' && proofImage != null) {
          proofImageUrl = await _uploadResolutionProof(
            reportId: reportId,
            image: proofImage,
          );
          if (proofImageUrl != null && proofImageUrl.isNotEmpty) {
            await _saveResolutionProofImage(reportId, proofImageUrl);
          }
        }

        if (appliedStatus == 'resolved') {
          final points = rewardPoints ?? 200;
          if (!_lastStatusUpdateUsedRpc) {
            try {
              await _awardRewardPoints(reportUserId, points);
            } catch (e) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Report finished, but reward credit failed: $e',
                    ),
                  ),
                );
              }
            }
          }
        }

        String title;
        String message;
        if (appliedStatus == 'rejected') {
          title = 'Report rejected';
          message =
              'Your report "${(report['title'] ?? 'Problem').toString()}" was rejected by $_resolvedDepartmentName.${(rejectionReason ?? '').trim().isEmpty ? '' : ' Reason: ${rejectionReason!.trim()}'}';
        } else if (appliedStatus == 'in_progress') {
          title = 'Work started';
          message =
              'Your report "${(report['title'] ?? 'Problem').toString()}" is now in working stage by $_resolvedDepartmentName.';
        } else if (appliedStatus == 'resolved') {
          title = 'Work finished';
          final points = rewardPoints ?? 200;
          message =
              'Your report "${(report['title'] ?? 'Problem').toString()}" is finished by $_resolvedDepartmentName. Reward credited: $points points.';
          if (proofImageUrl != null && proofImageUrl.isNotEmpty) {
            message = '$message Proof image attached.';
          }
        } else {
          title = 'Report accepted';
          message =
              'Your report "${(report['title'] ?? 'Problem').toString()}" was accepted by $_resolvedDepartmentName and moved to initiative stage.';
        }

        try {
          await _supabase.from('notifications').insert({
            'user_id': reportUserId,
            'title': title,
            'message': message,
            'type': appliedStatus == 'rejected' ? 'error' : 'success',
            'is_read': false,
            'metadata': {
              'report_id': reportId,
              'department': _resolvedDepartmentName,
              'status': appliedStatus,
              if (rewardPoints != null) 'reward_points': rewardPoints,
              if (proofImageUrl != null && proofImageUrl.isNotEmpty)
                'resolution_image_url': proofImageUrl,
              if ((rejectionReason ?? '').trim().isNotEmpty)
                'rejection_reason': rejectionReason!.trim(),
            },
            'created_at': DateTime.now().toIso8601String(),
          });
        } catch (e) {
          if (kDebugMode) {
            print('⚠️ Notification insert failed after report update: $e');
          }
        }
      }

      await _loadReports();

      if (!mounted) return;
      final pointsText = rewardPoints != null
          ? ' and rewarded $rewardPoints points'
          : '';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            appliedStatus == 'rejected'
                ? 'Problem rejected successfully'
                : appliedStatus == 'in_progress'
                ? 'Problem moved to working stage'
                : appliedStatus == 'resolved'
                ? 'Problem finished successfully$pointsText'
                : 'Problem accepted and moved to initiative stage',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to update problem: $e')));
    } finally {
      if (mounted) {
        setState(() => _updatingReportIds.remove(reportId));
      }
    }
  }

  Future<String> _applyReportStatusUpdate({
    required String reportId,
    required String requestedStatus,
    String? rejectionReason,
    int? rewardPoints,
  }) async {
    final rpcUpdated = await _applyReportStatusViaRpc(
      reportId: reportId,
      requestedStatus: requestedStatus,
      rejectionReason: rejectionReason,
      rewardPoints: rewardPoints,
    );
    if (rpcUpdated) {
      _lastStatusUpdateUsedRpc = true;
      return requestedStatus;
    }

    _lastStatusUpdateUsedRpc = false;

    final nowIso = DateTime.now().toIso8601String();
    final statusCandidates = _statusCandidates(requestedStatus);
    Object? lastError;

    for (final statusValue in statusCandidates) {
      final payloadCandidates = <Map<String, dynamic>>[
        {
          'status': statusValue,
          'updated_at': nowIso,
          if (requestedStatus == 'rejected')
            'rejection_reason': rejectionReason ?? '',
        },
        {
          'status': statusValue,
          if (requestedStatus == 'rejected')
            'rejection_reason': rejectionReason ?? '',
        },
        {'status': statusValue},
      ];

      for (final payload in payloadCandidates) {
        try {
          final updatedRows = await _supabase
              .from('reports')
              .update(payload)
              .eq('id', reportId)
              .select('id');

          if (updatedRows is List && updatedRows.isNotEmpty) {
            return requestedStatus;
          }
        } catch (e) {
          lastError = e;
        }
      }
    }

    if (lastError == null) {
      throw Exception(
        'Unable to update report status (no rows updated). This is usually a reports RLS/policy permission issue.',
      );
    }

    throw Exception('Unable to update report status: $lastError');
  }

  Future<bool> _applyReportStatusViaRpc({
    required String reportId,
    required String requestedStatus,
    String? rejectionReason,
    int? rewardPoints,
  }) async {
    try {
      final response = await _supabase.rpc(
        'department_update_report_status',
        params: {
          'target_report_id': reportId,
          'new_status': requestedStatus,
          'rejection_reason': rejectionReason,
          'reward_points': rewardPoints,
        },
      );

      if (response is bool) {
        return response;
      }

      if (response is num) {
        return response.toInt() > 0;
      }

      if (response is Map<String, dynamic>) {
        final updated = response['updated'];
        if (updated is bool) return updated;
      }

      return false;
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ department_update_report_status RPC unavailable/failed: $e');
      }
      return false;
    }
  }

  List<String> _statusCandidates(String status) {
    switch (status) {
      case 'under_review':
        return ['under_review', 'underreview', 'underReview'];
      case 'in_progress':
        return ['in_progress', 'inprogress', 'inProgress'];
      case 'resolved':
        return ['resolved'];
      case 'rejected':
        return ['rejected'];
      default:
        return [status];
    }
  }

  Widget _buildDepartmentBanner() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: LinearGradient(
          colors: [
            _primary.withValues(alpha: 0.95),
            _style.secondary.withValues(alpha: 0.9),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(_style.emoji, style: const TextStyle(fontSize: 28)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _resolvedDepartmentName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _style.bannerSubtitle,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 6),
                Text(
                  'Logged in department: $_resolvedDepartmentName',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIssueTypeStrip() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(_primary),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: _style.issueTypes.map((issue) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: _primary.withValues(alpha: 0.09),
              border: Border.all(
                color: _primary.withValues(alpha: 0.25),
                width: 1,
              ),
            ),
            child: Text(
              issue,
              style: TextStyle(
                color: _primary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDepartmentStatusWidget() {
    final resolved = _reports.where((r) => _statusOf(r) == 'resolved').length;
    final total = _reports.isEmpty ? 1 : _reports.length;
    final ratio = resolved / total;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(_primary),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _style.statusLabel,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: _primary,
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              minHeight: 10,
              value: ratio.clamp(0, 1),
              valueColor: AlwaysStoppedAnimation<Color>(_primary),
              backgroundColor: _primary.withValues(alpha: 0.14),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Completion ${(ratio * 100).toStringAsFixed(0)}%',
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ],
      ),
    );
  }

  Widget _buildIssueTypeTag(Map<String, dynamic> report) {
    final category = (report['category'] ?? 'other').toString();
    final normalized = category.toLowerCase();

    String label = _style.issueTypes.first;
    if (normalized.contains('water') && _style.issueTypes.isNotEmpty) {
      label = _style.issueTypes.first;
    } else if (normalized.contains('traffic') && _style.issueTypes.length > 1) {
      label = _style.issueTypes[1];
    } else if (_style.issueTypes.length > 2) {
      label = _style.issueTypes[2];
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _style.secondary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: _style.secondary == const Color(0xFFFFFFFF)
              ? const Color(0xFF991B1B)
              : _style.secondary,
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: Colors.white,
        shadows: [
          Shadow(color: Color(0x33000000), blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
    );
  }

  BoxDecoration _cardDecoration(Color borderColor) {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(30),
      border: Border.all(
        color: borderColor.withValues(alpha: 0.12),
        width: 1.1,
      ),
      boxShadow: const [
        BoxShadow(
          color: Color(0x11000000),
          blurRadius: 20,
          offset: Offset(0, 8),
        ),
      ],
    );
  }

  Widget _statusChip(String status) {
    final clean = status.trim().toLowerCase();
    Color color;
    switch (clean) {
      case 'resolved':
        color = Colors.green;
        break;
      case 'inprogress':
      case 'underreview':
      case 'in_progress':
      case 'under_review':
        color = Colors.blue;
        break;
      case 'rejected':
        color = Colors.red;
        break;
      default:
        color = Colors.orange;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        _statusLabel(status),
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  String _statusOf(Map<String, dynamic> report) {
    return (report['status'] ?? 'submitted')
        .toString()
        .split('.')
        .last
        .toLowerCase();
  }

  bool _isSubmittedStatus(String status) {
    final s = status.toLowerCase();
    return s == 'submitted' || s == 'pending';
  }

  bool _isUnderReviewStatus(String status) {
    final s = status.toLowerCase();
    return s == 'under_review' || s == 'underreview';
  }

  bool _isInProgressStatus(String status) {
    final s = status.toLowerCase();
    return s == 'in_progress' || s == 'inprogress';
  }

  String _statusLabel(String status) {
    final s = status.toLowerCase();
    if (_isSubmittedStatus(s)) return 'Pending Review';
    if (_isUnderReviewStatus(s)) return 'Initiated';
    if (_isInProgressStatus(s)) return 'Working';
    if (s == 'resolved') return 'Finished';
    if (s == 'rejected') return 'Rejected';
    return status;
  }

  Widget _buildWorkflowTimeline(String status) {
    final accepted =
        _isUnderReviewStatus(status) ||
        _isInProgressStatus(status) ||
        status == 'resolved';
    final initiated =
        _isUnderReviewStatus(status) ||
        _isInProgressStatus(status) ||
        status == 'resolved';
    final working = _isInProgressStatus(status) || status == 'resolved';
    final finished = status == 'resolved';

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _stepChip('Accept/Reject', accepted || status == 'rejected'),
        _stepChip('Initiated', initiated),
        _stepChip('Working', working),
        _stepChip('Finished', finished),
      ],
    );
  }

  Widget _stepChip(String label, bool done) {
    final color = done ? Colors.green : const Color(0xFF94A3B8);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: done ? Colors.green.shade700 : const Color(0xFF64748B),
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Future<void> _awardRewardPoints(String userId, int points) async {
    // Preferred path: DB RPC can bypass table-level RLS safely when defined as
    // SECURITY DEFINER with internal role checks.
    try {
      await _supabase.rpc(
        'award_reward_points',
        params: {'target_user_id': userId, 'points_to_add': points},
      );
      return;
    } catch (_) {
      // Fall back to direct table updates if RPC is not installed yet.
    }

    Object? lastError;
    var updatedAny = false;

    // Update users table (profile screen reads from users.reward_points).
    try {
      final userRows = await _supabase
          .from('users')
          .select('reward_points')
          .eq('id', userId)
          .limit(1);
      final userRow = (userRows is List && userRows.isNotEmpty)
          ? Map<String, dynamic>.from(userRows.first as Map)
          : null;
      final current = (userRow?['reward_points'] as num?)?.toInt() ?? 0;
      await _supabase
          .from('users')
          .update({
            'reward_points': current + points,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', userId);
      updatedAny = true;
    } catch (e) {
      lastError = e;
    }

    // Also update profiles table (leaderboard historically reads from profiles).
    try {
      final profileRows = await _supabase
          .from('profiles')
          .select('reward_points')
          .eq('id', userId)
          .limit(1);
      final profile = (profileRows is List && profileRows.isNotEmpty)
          ? Map<String, dynamic>.from(profileRows.first as Map)
          : null;
      final currentProfilePoints =
          (profile?['reward_points'] as num?)?.toInt() ?? 0;
      await _supabase.from('profiles').upsert({
        'id': userId,
        'reward_points': currentProfilePoints + points,
        'updated_at': DateTime.now().toIso8601String(),
      });
      updatedAny = true;
    } catch (e) {
      lastError = e;
    }

    if (!updatedAny) {
      throw Exception(lastError ?? 'Failed to update reward points');
    }
  }

  Future<String?> _uploadResolutionProof({
    required String reportId,
    required XFile image,
  }) async {
    try {
      final bytes = await image.readAsBytes();
      final url = await SupabaseService.uploadImage(
        bytes,
        'reports/$reportId/resolution',
      );
      return url;
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ Proof image upload failed: $e');
      }
      return null;
    }
  }

  Future<void> _saveResolutionProofImage(
    String reportId,
    String imageUrl,
  ) async {
    try {
      await _supabase
          .from('reports')
          .update({
            'resolution_image_urls': [imageUrl],
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', reportId);
    } catch (e) {
      if (kDebugMode) {
        print('⚠️ Could not save proof image URL to report: $e');
      }
    }
  }

  String? _extractFirstReportImageUrl(Map<String, dynamic> report) {
    final raw = report['image_urls'];
    if (raw is List && raw.isNotEmpty) {
      return raw.first?.toString();
    }
    if (raw is String && raw.trim().isNotEmpty) {
      return raw;
    }
    return null;
  }

  Future<String> _resolveReportOwnerId(String reportId) async {
    try {
      final rows = await _supabase
          .from('reports')
          .select('user_id')
          .eq('id', reportId)
          .limit(1);
      final row = (rows is List && rows.isNotEmpty)
          ? Map<String, dynamic>.from(rows.first as Map)
          : null;
      return (row?['user_id'] ?? '').toString().trim();
    } catch (_) {
      return '';
    }
  }
}

class _EmptyState extends StatelessWidget {
  final String message;

  const _EmptyState({required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(Icons.inbox_outlined, size: 46, color: Colors.grey),
            const SizedBox(height: 8),
            Text(
              message,
              style: const TextStyle(
                color: Colors.grey,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
