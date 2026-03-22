import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import '../models/report.dart';
import '../services/auth_service.dart';
import '../services/supabase_service.dart';
import '../utils/constants.dart';
import 'report_detail_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> 
    with TickerProviderStateMixin {
  final AuthService _authService = AuthService();
  
  late TabController _tabController;
  late AnimationController _headerAnimationController;
  late AnimationController _statsAnimationController;
  late AnimationController _achievementAnimationController;
  late AnimationController _floatingActionController;
  
  late Animation<double> _headerSlideAnimation;
  late Animation<double> _avatarScaleAnimation;
  late Animation<double> _fadeInAnimation;
  late Animation<Offset> _slideFromBottomAnimation;
  late Animation<double> _rotationAnimation;
  
  List<Report> _userReports = [];
  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = '';
  Map<String, dynamic> _userStats = {};
  
  // Animation values for number counting
  late AnimationController _numberCountController;
  late Animation<double> _numberCountAnimation;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    
    // Initialize animation controllers
    _headerAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    
    _statsAnimationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    
    _achievementAnimationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    
    _floatingActionController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    
    _numberCountController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    
    // Setup animations
    _headerSlideAnimation = Tween<double>(
      begin: -100.0,
      end: 0.0,
    ).animate(CurvedAnimation(
      parent: _headerAnimationController,
      curve: const Interval(0.0, 0.6, curve: Curves.easeOutCubic),
    ));
    
    _avatarScaleAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _headerAnimationController,
      curve: const Interval(0.3, 0.8, curve: Curves.elasticOut),
    ));
    
    _fadeInAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _headerAnimationController,
      curve: const Interval(0.6, 1.0, curve: Curves.easeInOut),
    ));
    
    _slideFromBottomAnimation = Tween<Offset>(
      begin: const Offset(0.0, 1.0),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _statsAnimationController,
      curve: Curves.elasticOut,
    ));
    
    _rotationAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _floatingActionController,
      curve: Curves.elasticOut,
    ));
    
    _numberCountAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _numberCountController,
      curve: Curves.easeOutCubic,
    ));
    
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    try {
      setState(() {
        _isLoading = true;
        _hasError = false;
        _errorMessage = '';
      });

      final user = _authService.currentUser;
      if (user != null) {
        if (kDebugMode) {
          print('Loading reports for user: ${user.id}');
        }
        
        // Load user reports with timeout and better error handling
        try {
          final reportsList = await _authService.getUserReports();
          
          // Convert to Report objects
          _userReports = reportsList.map((data) {
            return Report(
              id: data['id'] ?? '',
              userId: data['user_id'] ?? '',
              userName: data['users']?['full_name'] ?? 'Unknown User',
              userEmail: data['users']?['email'] ?? '',
              title: data['title'] ?? 'Untitled',
              description: data['description'] ?? '',
              category: _parseCategory(data['category']),
              status: _parseStatus(data['status']),
              priority: _parsePriority(data['priority']),
              imageUrls: data['image_url'] != null ? [data['image_url']] : [],
              location: data['latitude'] != null && data['longitude'] != null 
                  ? Location((data['latitude'] as num).toDouble(), (data['longitude'] as num).toDouble())
                  : null,
              address: data['address'] ?? '',
              createdAt: DateTime.tryParse(data['created_at'] ?? '') ?? DateTime.now(),
              updatedAt: DateTime.tryParse(data['updated_at'] ?? '') ?? DateTime.now(),
              votes: 0, // Default values since these aren't in our Supabase schema yet
              viewCount: 0,
              comments: [],
            );
          }).toList();
          
          if (kDebugMode) {
            print('Loaded ${_userReports.length} reports for user');
          }
        } catch (e) {
          // If there's an error getting reports, continue with empty list
          if (kDebugMode) {
            print('Error loading user reports: $e');
            print('Continuing with empty reports list');
          }
          _userReports = [];
        }
        
        // Calculate user stats (works even with empty reports)
        _calculateUserStats();
        
        setState(() {
          _isLoading = false;
        });
        
        // Start animations after data is loaded
        _startAnimations();
      } else {
        setState(() {
          _isLoading = false;
          _hasError = true;
          _errorMessage = 'User not authenticated. Please sign in again.';
        });
      }
    } catch (e) {
      // Use developer logging instead of print for production code
      if (kDebugMode) {
        print('Error loading user data: $e');
      }
      setState(() {
        _isLoading = false;
        _hasError = true;
        _errorMessage = 'Failed to load profile data. Please try again.';
      });
    }
  }
  
  void _startAnimations() {
    _headerAnimationController.forward();
    
    Future.delayed(const Duration(milliseconds: 300), () {
      _statsAnimationController.forward();
    });
    
    Future.delayed(const Duration(milliseconds: 600), () {
      _numberCountController.forward();
    });
    
    Future.delayed(const Duration(milliseconds: 900), () {
      _achievementAnimationController.forward();
    });
    
    Future.delayed(const Duration(milliseconds: 1200), () {
      _floatingActionController.forward();
    });
  }

  Map<String, dynamic> _calculateStatsFromReports(List<Report> reports) {
    final resolved = reports.where((r) => r.status == ReportStatus.resolved).length;
    final inProgress = reports.where((r) => r.status == ReportStatus.inProgress).length;
    final submitted = reports.where((r) => r.status == ReportStatus.submitted).length;
    
    // Calculate total likes from reports
    final totalLikes = reports.fold<int>(0, (sum, report) => sum + report.votes);
    
    // Calculate total views from reports
    final totalViews = reports.fold<int>(0, (sum, report) => sum + report.viewCount);
    
    // Calculate points based on reports and status
    int points = 0;
    for (final report in reports) {
      switch (report.status) {
        case ReportStatus.submitted:
          points += 10;
          break;
        case ReportStatus.underReview:
          points += 15;
          break;
        case ReportStatus.inProgress:
          points += 20;
          break;
        case ReportStatus.resolved:
          points += 50;
          break;
        case ReportStatus.rejected:
          points += 5;
          break;
      }
    }
    
    return {
      'totalReports': reports.length,
      'resolved': resolved,
      'inProgress': inProgress,
      'submitted': submitted,
      'totalLikes': totalLikes,
      'totalViews': totalViews,
      'points': points,
      'level': _calculateLevel(points),
    };
  }

  void _calculateUserStats() {
    // Use the _userReports list directly
    final reports = _userReports;
    
    final resolved = reports.where((r) => r.status == ReportStatus.resolved).length;
    final inProgress = reports.where((r) => r.status == ReportStatus.inProgress).length;
    final submitted = reports.where((r) => r.status == ReportStatus.submitted).length;
    
    final totalLikes = reports.fold<int>(0, (sum, report) => sum + report.votes);
    final totalViews = reports.fold<int>(0, (sum, report) => sum + report.viewCount);
    
    // Calculate points based on activity
    final points = (resolved * 100) + (inProgress * 50) + (submitted * 25) + (totalLikes * 5);
    
    _userStats = {
      'totalReports': reports.length,
      'resolved': resolved,
      'inProgress': inProgress,
      'submitted': submitted,
      'totalLikes': totalLikes,
      'totalViews': totalViews,
      'points': points,
      'level': _calculateLevel(points),
    };
    
    if (kDebugMode) {
      print('User stats calculated: $_userStats');
    }
  }

  int _calculateLevel(int points) {
    if (points < 100) return 1;
    if (points < 500) return 2;
    if (points < 1000) return 3;
    if (points < 2500) return 4;
    return 5;
  }

  String _getLevelTitle(int level) {
    switch (level) {
      case 1: return 'Civic Newcomer';
      case 2: return 'Community Helper';
      case 3: return 'Civic Advocate';
      case 4: return 'Community Leader';
      case 5: return 'Civic Champion';
      default: return 'Civic Newcomer';
    }
  }

  Color _getLevelColor(int level) {
    switch (level) {
      case 1: return Colors.grey;
      case 2: return Colors.blue;
      case 3: return Colors.green;
      case 4: return Colors.orange;
      case 5: return Colors.purple;
      default: return Colors.grey;
    }
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return AnimatedBuilder(
      animation: _numberCountAnimation,
      builder: (context, child) {
        final currentValue = _numberCountAnimation.value * double.parse(value);
        
        return Hero(
          tag: 'stat_$title',
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  color.withValues(alpha: 0.1),
                  color.withValues(alpha: 0.05),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: color.withValues(alpha: 0.3),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                TweenAnimationBuilder<double>(
                  duration: const Duration(milliseconds: 800),
                  tween: Tween(begin: 0.0, end: 1.0),
                  builder: (context, animationValue, child) {
                    return Transform.rotate(
                      angle: animationValue * 0.1,
                      child: Icon(
                        icon,
                        color: color,
                        size: 32 + (animationValue * 8),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
                ShaderMask(
                  shaderCallback: (bounds) => LinearGradient(
                    colors: [color, color.withValues(alpha: 0.7)],
                  ).createShader(bounds),
                  child: Text(
                    currentValue.toInt().toString(),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    color: color.withValues(alpha: 0.8),
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildErrorWidget() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.red[300],
            ),
            const SizedBox(height: 16),
            const Text(
              'Oops! Something went wrong',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _loadUserData,
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1976D2),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportsList() {
    final user = _authService.currentUser;
    if (user == null) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.person_off, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'Please sign in to view your reports',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return StreamBuilder<List<Report>>(
      stream: SupabaseService.getUserReports(user.id),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 64, color: Colors.red.shade300),
                const SizedBox(height: 16),
                const Text(
                  'Error loading reports',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  '${snapshot.error}',
                  style: const TextStyle(color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => setState(() {}),
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        final userReports = snapshot.data ?? [];

        if (userReports.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.report_off, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text(
                  'No reports yet',
                  style: TextStyle(fontSize: 18, color: Colors.grey),
                ),
                SizedBox(height: 8),
                Text(
                  'Start making a difference in your community!',
                  style: TextStyle(color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: userReports.length,
          itemBuilder: (context, index) {
            final report = userReports[index];
            return _buildAnimatedReportCard(report, index);
          },
        );
      },
    );
  }

  Widget _buildReportCard(Report report) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ReportDetailScreen(
              report: report,
              reportId: report.id,
            ),
          ),
        ),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: _getStatusColor(report.status).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      report.status.name.toUpperCase(),
                      style: TextStyle(
                        color: _getStatusColor(report.status),
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    DateFormat('MMM dd, yyyy').format(report.createdAt),
                    style: const TextStyle(
                      color: Colors.grey,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                report.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                report.description,
                style: const TextStyle(color: Colors.grey),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1976D2).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      report.category.name,
                      style: const TextStyle(
                        color: Color(0xFF1976D2),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Icon(Icons.thumb_up, size: 16, color: Colors.grey[600]),
                      const SizedBox(width: 4),
                      Text('${report.votes}', style: const TextStyle(color: Colors.grey)),
                      const SizedBox(width: 16),
                      Icon(Icons.visibility, size: 16, color: Colors.grey[600]),
                      const SizedBox(width: 4),
                      Text('${report.viewCount}', style: const TextStyle(color: Colors.grey)),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getStatusColor(ReportStatus status) {
    switch (status) {
      case ReportStatus.submitted:
        return Colors.orange;
      case ReportStatus.underReview:
        return Colors.amber;
      case ReportStatus.inProgress:
        return Colors.blue;
      case ReportStatus.resolved:
        return Colors.green;
      case ReportStatus.rejected:
        return Colors.red;
    }
  }

  Widget _buildActivityTab() {
    final user = _authService.currentUser;
    if (user == null) {
      return const Center(
        child: Text(
          'Please sign in to view activity',
          style: TextStyle(fontSize: 16, color: Colors.grey),
        ),
      );
    }

    return FutureBuilder<List<Report>>(
      future: SupabaseService.getUserReports(user.id).first,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final userReports = snapshot.data ?? [];
        final userStats = _calculateStatsFromReports(userReports);

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Recent Activity Section
            const Text(
              'Recent Activity',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            
            // Activity Items
            if (userReports.isNotEmpty) ...[
              ...userReports.take(5).map((report) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: report.status.color.withValues(alpha: 0.1),
                    child: Icon(
                      _getActivityIcon(report.status),
                      color: report.status.color,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    'Report "${report.title}" is ${report.status.displayName}',
                    style: const TextStyle(fontSize: 14),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    DateFormat('MMM dd, yyyy at hh:mm a').format(report.updatedAt ?? report.createdAt),
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: Icon(
                    Icons.arrow_forward_ios,
                    size: 16,
                    color: Colors.grey[400],
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ReportDetailScreen(
                        report: report,
                        reportId: report.id,
                      ),
                    ),
                  ),
                ),
              )),
            ] else ...[
              const Center(
                child: Column(
                  children: [
                    SizedBox(height: 40),
                    Icon(Icons.timeline, size: 64, color: Colors.grey),
                    SizedBox(height: 16),
                    Text(
                      'No activity yet',
                      style: TextStyle(fontSize: 18, color: Colors.grey),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Your report activity will appear here',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ],
            
            const SizedBox(height: 24),
            
            // Statistics Overview
            const Text(
              'Your Impact',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total Reports Submitted'),
                        Text(
                          '${userStats["totalReports"] ?? 0}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1976D2),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Issues Resolved'),
                        Text(
                          '${userStats["resolved"] ?? 0}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Community Likes'),
                        Text(
                          '${userStats["totalLikes"] ?? 0}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.purple,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Civic Points'),
                        Text(
                          '${userStats["points"] ?? 0}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.amber,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  IconData _getActivityIcon(ReportStatus status) {
    switch (status) {
      case ReportStatus.submitted:
        return Icons.upload;
      case ReportStatus.underReview:
        return Icons.search;
      case ReportStatus.inProgress:
        return Icons.sync;
      case ReportStatus.resolved:
        return Icons.check_circle;
      case ReportStatus.rejected:
        return Icons.cancel;
    }
  }

  Widget _buildAchievements() {
    final achievements = [
      {
        'title': 'First Report',
        'description': 'Submit your first civic issue report',
        'achieved': _userReports.isNotEmpty,
        'icon': Icons.flag,
        'color': Colors.blue,
        'progress': _userReports.isNotEmpty ? 1.0 : 0.0,
      },
      {
        'title': 'Problem Solver',
        'description': 'Have 5 reports resolved',
        'achieved': (_userStats['resolved'] ?? 0) >= 5,
        'icon': Icons.check_circle,
        'color': Colors.green,
        'progress': ((_userStats['resolved'] ?? 0) / 5).clamp(0.0, 1.0),
      },
      {
        'title': 'Community Voice',
        'description': 'Submit 10 reports',
        'achieved': (_userStats['totalReports'] ?? 0) >= 10,
        'icon': Icons.volume_up,
        'color': Colors.orange,
        'progress': ((_userStats['totalReports'] ?? 0) / 10).clamp(0.0, 1.0),
      },
      {
        'title': 'Popular Reporter',
        'description': 'Get 50 total likes',
        'achieved': (_userStats['totalLikes'] ?? 0) >= 50,
        'icon': Icons.thumb_up,
        'color': Colors.purple,
        'progress': ((_userStats['totalLikes'] ?? 0) / 50).clamp(0.0, 1.0),
      },
      {
        'title': 'Civic Leader',
        'description': 'Reach level 4',
        'achieved': (_userStats['level'] ?? 0) >= 4,
        'icon': Icons.star,
        'color': Colors.amber,
        'progress': ((_userStats['level'] ?? 0) / 4).clamp(0.0, 1.0),
      },
    ];

    return AnimatedBuilder(
      animation: _achievementAnimationController,
      builder: (context, child) {
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: achievements.length,
          itemBuilder: (context, index) {
            final achievement = achievements[index];
            final achieved = achievement['achieved'] as bool;
            final progress = achievement['progress'] as double;
            
            // Staggered animation delay
            final delay = index * 0.1;
            final animationValue = (_achievementAnimationController.value - delay).clamp(0.0, 1.0);
            
            return Transform.translate(
              offset: Offset(0, (1 - animationValue) * 50),
              child: Opacity(
                opacity: animationValue,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  child: Stack(
                    children: [
                      // Main Card
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: achieved
                                ? [
                                    (achievement['color'] as Color).withValues(alpha: 0.1),
                                    (achievement['color'] as Color).withValues(alpha: 0.05),
                                  ]
                                : [
                                    Colors.grey.withValues(alpha: 0.05),
                                    Colors.grey.withValues(alpha: 0.02),
                                  ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: achieved
                                ? (achievement['color'] as Color).withValues(alpha: 0.3)
                                : Colors.grey.withValues(alpha: 0.2),
                            width: achieved ? 2 : 1,
                          ),
                          boxShadow: [
                            if (achieved)
                              BoxShadow(
                                color: (achievement['color'] as Color).withValues(alpha: 0.2),
                                blurRadius: 10,
                                offset: const Offset(0, 5),
                              ),
                          ],
                        ),
                        child: Row(
                          children: [
                            // Animated Icon
                            TweenAnimationBuilder<double>(
                              duration: Duration(milliseconds: 800 + (index * 200)),
                              tween: Tween(begin: 0.0, end: achieved ? 1.0 : 0.5),
                              builder: (context, iconAnimation, child) {
                                return Container(
                                  width: 60,
                                  height: 60,
                                  decoration: BoxDecoration(
                                    color: achieved
                                        ? achievement['color'] as Color
                                        : Colors.grey.withValues(alpha: 0.3),
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      if (achieved)
                                        BoxShadow(
                                          color: (achievement['color'] as Color).withValues(alpha: 0.4),
                                          blurRadius: 8,
                                          offset: const Offset(0, 2),
                                        ),
                                    ],
                                  ),
                                  child: Transform.scale(
                                    scale: 0.7 + (iconAnimation * 0.3),
                                    child: Icon(
                                      achievement['icon'] as IconData,
                                      color: Colors.white,
                                      size: 24,
                                    ),
                                  ),
                                );
                              },
                            ),
                            
                            const SizedBox(width: 16),
                            
                            // Content
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    achievement['title'] as String,
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: achieved ? Colors.black87 : Colors.grey,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    achievement['description'] as String,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: achieved ? Colors.grey[600] : Colors.grey,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  
                                  // Progress Bar
                                  if (!achieved) ...[
                                    Container(
                                      height: 4,
                                      decoration: BoxDecoration(
                                        color: Colors.grey.withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                      child: FractionallySizedBox(
                                        alignment: Alignment.centerLeft,
                                        widthFactor: progress,
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: achievement['color'] as Color,
                                            borderRadius: BorderRadius.circular(2),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${(progress * 100).toInt()}% Complete',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: achievement['color'] as Color,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            
                            // Achievement Badge
                            if (achieved)
                              TweenAnimationBuilder<double>(
                                duration: Duration(milliseconds: 1000 + (index * 100)),
                                tween: Tween(begin: 0.0, end: 1.0),
                                builder: (context, badgeAnimation, child) {
                                  return Transform.rotate(
                                    angle: badgeAnimation * 0.5,
                                    child: Transform.scale(
                                      scale: badgeAnimation,
                                      child: Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: achievement['color'] as Color,
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color: (achievement['color'] as Color).withValues(alpha: 0.4),
                                              blurRadius: 8,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        child: const Icon(
                                          Icons.verified,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                          ],
                        ),
                      ),
                      
                      // Shimmer effect for achieved items
                      if (achieved)
                        Positioned.fill(
                          child: TweenAnimationBuilder<double>(
                            duration: const Duration(seconds: 2),
                            tween: Tween(begin: 0.0, end: 1.0),
                            builder: (context, shimmerValue, child) {
                              return Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  gradient: LinearGradient(
                                    colors: [
                                      Colors.transparent,
                                      Colors.white.withValues(alpha: 0.1),
                                      Colors.transparent,
                                    ],
                                    stops: const [0.0, 0.5, 1.0],
                                    begin: Alignment(-1.0 + (shimmerValue * 2), -1.0),
                                    end: Alignment(-1.0 + (shimmerValue * 2) + 0.2, 1.0),
                                  ),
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
          },
        );
      },
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _headerAnimationController.dispose();
    _statsAnimationController.dispose();
    _achievementAnimationController.dispose();
    _floatingActionController.dispose();
    _numberCountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = _authService.currentUser;
    
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Profile'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
        actions: [
          AnimatedBuilder(
            animation: _floatingActionController,
            builder: (context, child) {
              return Transform.rotate(
                angle: _rotationAnimation.value * 0.1,
                child: IconButton(
                  icon: const Icon(Icons.settings),
                  onPressed: () {
                    // TODO: Navigate to settings screen
                  },
                ),
              );
            },
          ),
          AnimatedBuilder(
            animation: _floatingActionController,
            builder: (context, child) {
              return Transform.scale(
                scale: 0.8 + (_rotationAnimation.value * 0.2),
                child: IconButton(
                  icon: const Icon(Icons.logout),
                  onPressed: () async {
                    await _authService.signOut();
                    if (mounted) {
                      Navigator.pushReplacementNamed(context, '/auth');
                    }
                  },
                ),
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TweenAnimationBuilder<double>(
                    duration: const Duration(seconds: 2),
                    tween: Tween(begin: 0.0, end: 1.0),
                    builder: (context, value, child) {
                      return CircularProgressIndicator(
                        value: value,
                        strokeWidth: 3,
                        valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF1976D2)),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Loading your amazing profile...',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            )
          : _hasError
              ? _buildErrorWidget()
              : _buildProfileContent(user),
      floatingActionButton: AnimatedBuilder(
        animation: _floatingActionController,
        builder: (context, child) {
          return Transform.scale(
            scale: _floatingActionController.value,
            child: Transform.rotate(
              angle: _rotationAnimation.value * 0.1,
              child: FloatingActionButton.extended(
                onPressed: () {
                  Navigator.pushNamed(context, '/create-report');
                },
                backgroundColor: const Color(0xFF1976D2),
                foregroundColor: Colors.white,
                elevation: 8,
                icon: const Icon(Icons.add),
                label: const Text(
                  'New Report',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
  
  Widget _buildProfileContent(user) {
    return CustomScrollView(
      slivers: [
        // Animated Profile Header
        SliverToBoxAdapter(
          child: AnimatedBuilder(
            animation: _headerAnimationController,
            builder: (context, child) {
              return Transform.translate(
                offset: Offset(0, _headerSlideAnimation.value),
                child: Container(
                  height: 320,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFF667eea),
                        const Color(0xFF764ba2),
                        const Color(0xFF1976D2),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(30),
                      bottomRight: Radius.circular(30),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF1976D2).withValues(alpha: 0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      // Animated Background Pattern
                      Positioned.fill(
                        child: AnimatedBuilder(
                          animation: _headerAnimationController,
                          builder: (context, child) {
                            return Transform.rotate(
                              angle: _headerAnimationController.value * 0.1,
                              child: Opacity(
                                opacity: 0.1,
                                child: Container(
                                  decoration: const BoxDecoration(
                                    image: DecorationImage(
                                      image: NetworkImage('https://www.transparenttextures.com/patterns/cubes.png'),
                                      repeat: ImageRepeat.repeat,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      
                      // Profile Content
                      SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            children: [
                              const SizedBox(height: 40),
                              
                              // Animated Avatar
                              AnimatedBuilder(
                                animation: _avatarScaleAnimation,
                                builder: (context, child) {
                                  return Transform.scale(
                                    scale: _avatarScaleAnimation.value,
                                    child: Hero(
                                      tag: 'profile_avatar',
                                      child: Container(
                                        width: 120,
                                        height: 120,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: Colors.white,
                                            width: 4,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withValues(alpha: 0.2),
                                              blurRadius: 20,
                                              offset: const Offset(0, 10),
                                            ),
                                          ],
                                        ),
                                        child: CircleAvatar(
                                          radius: 56,
                                          backgroundImage: user?.userMetadata?['avatar_url'] != null
                                              ? CachedNetworkImageProvider(user!.userMetadata!['avatar_url']!)
                                              : null,
                                          backgroundColor: Colors.white,
                                          child: user?.userMetadata?['avatar_url'] == null
                                              ? const Icon(Icons.person, size: 60, color: Colors.grey)
                                              : null,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                              
                              const SizedBox(height: 20),
                              
                              // Animated Name and Email
                              FadeTransition(
                                opacity: _fadeInAnimation,
                                child: Column(
                                  children: [
                                    Text(
                                      user?.userMetadata?['full_name'] ?? 'User',
                                      style: const TextStyle(
                                        fontSize: 28,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                        shadows: [
                                          Shadow(
                                            color: Colors.black26,
                                            offset: Offset(0, 2),
                                            blurRadius: 4,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      user?.email ?? '',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        color: Colors.white70,
                                        fontWeight: FontWeight.w300,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              
                              const SizedBox(height: 20),
                              
                              // Animated Level Badge
                              FadeTransition(
                                opacity: _fadeInAnimation,
                                child: TweenAnimationBuilder<double>(
                                  duration: const Duration(milliseconds: 800),
                                  tween: Tween(begin: 0.0, end: 1.0),
                                  builder: (context, animationValue, child) {
                                    return Transform.scale(
                                      scale: animationValue,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              _getLevelColor(_userStats['level'] ?? 1),
                                              _getLevelColor(_userStats['level'] ?? 1).withValues(alpha: 0.8),
                                            ],
                                          ),
                                          borderRadius: BorderRadius.circular(25),
                                          boxShadow: [
                                            BoxShadow(
                                              color: _getLevelColor(_userStats['level'] ?? 1).withValues(alpha: 0.3),
                                              blurRadius: 10,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(Icons.star, color: Colors.white, size: 18),
                                            const SizedBox(width: 6),
                                            Text(
                                              'Level ${_userStats['level'] ?? 1} - ${_getLevelTitle(_userStats['level'] ?? 1)}',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        
        // Animated Stats Grid
        SliverToBoxAdapter(
          child: SlideTransition(
            position: _slideFromBottomAnimation,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                children: [
                  _buildStatCard(
                    'Reports',
                    '${_userStats['totalReports'] ?? 0}',
                    Icons.report,
                    const Color(0xFF1976D2),
                  ),
                  _buildStatCard(
                    'Resolved',
                    '${_userStats['resolved'] ?? 0}',
                    Icons.check_circle,
                    Colors.green,
                  ),
                  _buildStatCard(
                    'Points',
                    '${_userStats['points'] ?? 0}',
                    Icons.star,
                    Colors.amber,
                  ),
                ],
              ),
            ),
          ),
        ),
        
        // Animated Tab Bar
        SliverToBoxAdapter(
          child: SlideTransition(
            position: _slideFromBottomAnimation,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(25),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withValues(alpha: 0.2),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: TabBar(
                controller: _tabController,
                labelColor: const Color(0xFF1976D2),
                unselectedLabelColor: Colors.grey,
                indicatorColor: const Color(0xFF1976D2),
                indicatorSize: TabBarIndicatorSize.label,
                indicatorWeight: 3,
                labelStyle: const TextStyle(fontWeight: FontWeight.bold),
                tabs: const [
                  Tab(text: 'Reports'),
                  Tab(text: 'Activity'),
                  Tab(text: 'Achievements'),
                ],
              ),
            ),
          ),
        ),
        
        // Tab Content
        SliverFillRemaining(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildReportsList(),
              _buildActivityTab(),
              _buildAchievements(),
            ],
          ),
        ),
      ],
    );
  }
  
  Widget _buildAnimatedReportCard(Report report, int index) {
    return TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: 600 + (index * 100)),
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, animationValue, child) {
        return Transform.translate(
          offset: Offset(0, (1 - animationValue) * 30),
          child: Opacity(
            opacity: animationValue,
            child: Hero(
              tag: 'report_${report.id}',
              child: Container(
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.white,
                      Colors.grey.withValues(alpha: 0.02),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withValues(alpha: 0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                  border: Border.all(
                    color: Colors.grey.withValues(alpha: 0.1),
                    width: 1,
                  ),
                ),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        PageRouteBuilder(
                          pageBuilder: (context, animation, secondaryAnimation) =>
                              ReportDetailScreen(
                            report: report,
                            reportId: report.id,
                          ),
                          transitionsBuilder: (context, animation, secondaryAnimation, child) {
                            const begin = Offset(1.0, 0.0);
                            const end = Offset.zero;
                            const curve = Curves.ease;

                            var tween = Tween(begin: begin, end: end).chain(
                              CurveTween(curve: curve),
                            );

                            return SlideTransition(
                              position: animation.drive(tween),
                              child: child,
                            );
                          },
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              TweenAnimationBuilder<double>(
                                duration: Duration(milliseconds: 800 + (index * 100)),
                                tween: Tween(begin: 0.0, end: 1.0),
                                builder: (context, statusAnimation, child) {
                                  return Transform.scale(
                                    scale: statusAnimation,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            _getStatusColor(report.status),
                                            _getStatusColor(report.status).withValues(alpha: 0.8),
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(15),
                                        boxShadow: [
                                          BoxShadow(
                                            color: _getStatusColor(report.status).withValues(alpha: 0.3),
                                            blurRadius: 4,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: Text(
                                        report.status.name.toUpperCase(),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                              const Spacer(),
                              Text(
                                DateFormat('MMM dd, yyyy').format(report.createdAt),
                                style: const TextStyle(
                                  color: Colors.grey,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            report.title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            report.description,
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 14,
                              height: 1.4,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1976D2).withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  report.category.name,
                                  style: const TextStyle(
                                    color: Color(0xFF1976D2),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Row(
                                children: [
                                  Icon(Icons.favorite, size: 16, color: Colors.red[400]),
                                  const SizedBox(width: 4),
                                  Text('${report.votes}', style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                                  const SizedBox(width: 16),
                                  Icon(Icons.visibility, size: 16, color: Colors.blue[400]),
                                  const SizedBox(width: 4),
                                  Text('${report.viewCount}', style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // Helper methods for parsing enum values
  ReportCategory _parseCategory(String? category) {
    if (category == null) return ReportCategory.other;
    try {
      return ReportCategory.values.firstWhere(
        (e) => e.toString().split('.').last.toLowerCase() == category.toLowerCase(),
        orElse: () => ReportCategory.other,
      );
    } catch (e) {
      return ReportCategory.other;
    }
  }

  ReportStatus _parseStatus(String? status) {
    if (status == null) return ReportStatus.submitted;
    try {
      return ReportStatus.values.firstWhere(
        (e) => e.toString().split('.').last.toLowerCase() == status.toLowerCase(),
        orElse: () => ReportStatus.submitted,
      );
    } catch (e) {
      return ReportStatus.submitted;
    }
  }

  Priority _parsePriority(String? priority) {
    if (priority == null) return Priority.medium;
    try {
      return Priority.values.firstWhere(
        (e) => e.toString().split('.').last.toLowerCase() == priority.toLowerCase(),
        orElse: () => Priority.medium,
      );
    } catch (e) {
      return Priority.medium;
    }
  }
}