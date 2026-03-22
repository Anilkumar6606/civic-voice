import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'pending_reports_screen.dart';
import 'sos_emergency_history_screen.dart';
import 'sos_settings_screen.dart';
import 'user_reports_status_screen.dart';
import 'leaderboard_screen.dart';
import 'login_screen_glassmorphism.dart';
import '../utils/badge_system.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  final User? user = Supabase.instance.client.auth.currentUser;
  final supabase = Supabase.instance.client;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  bool _isEditMode = false;

  // Form Controllers
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late TextEditingController _addressController;

  Map<String, dynamic>? _userData;
  bool _isLoadingUserData = true;

  // User stats — fetched from Supabase
  int _totalReports = 0;
  int _resolvedReports = 0;
  int _pendingReports = 0;
  int _userPoints = 0;
  String _userRank = 'Bronze Citizen';

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0.0, 0.3), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: Curves.easeOutCubic,
          ),
        );

    _animationController.forward();

    _initializeControllers();
    _loadUserData();
  }

  void _initializeControllers() {
    _nameController = TextEditingController();
    _emailController = TextEditingController();
    _phoneController = TextEditingController();
    _addressController = TextEditingController();
  }

  Future<void> _loadUserData() async {
    try {
      final userId = user?.id;
      if (userId == null) return;

      try {
        final response = await supabase
            .from('profiles')
            .select()
            .eq('id', userId)
            .maybeSingle();

        if (response != null) {
          setState(() {
            _userData = response;
            _nameController.text = response['full_name'] ?? '';
            _emailController.text = user?.email ?? '';
            _phoneController.text = response['phone_number'] ?? '';
            _addressController.text = response['address'] ?? '';
            _isLoadingUserData = false;
          });
          return;
        }

        // If no profiles row exists yet, try loading from users table.
        final userRow = await supabase
            .from('users')
            .select('display_name, email, phone_number, address')
            .eq('id', userId)
            .maybeSingle();

        if (userRow != null) {
          setState(() {
            _userData = userRow;
            _nameController.text = (userRow['display_name'] ?? '').toString();
            _emailController.text = (userRow['email'] ?? user?.email ?? '')
                .toString();
            _phoneController.text = (userRow['phone_number'] ?? '').toString();
            _addressController.text = (userRow['address'] ?? '').toString();
            _isLoadingUserData = false;
          });
          return;
        }
      } catch (e) {
        if (!_isMissingProfilesTableError(e)) {
          rethrow;
        }
        print('⚠️ profiles table not found, loading from auth metadata');
      }

      _loadFromAuthMetadata();
    } catch (e) {
      print('Error loading user data: $e');
      _loadFromAuthMetadata();
    } finally {
      // Keep stats and points in sync for badge/rank UI.
      _loadUserStats();
    }
  }

  Future<void> _loadUserStats() async {
    final userId = user?.id;
    if (userId == null) return;
    try {
      final reports = await supabase
          .from('reports')
          .select('status')
          .eq('user_id', userId);
      final list = List<Map<String, dynamic>>.from(reports);
      final resolved = list.where((r) {
        final s = (r['status'] as String? ?? '').toLowerCase();
        return s.contains('resolved') || s.contains('finished');
      }).length;
      final pending = list.where((r) {
        final s = (r['status'] as String? ?? '').toLowerCase();
        return s.contains('pending') || s.contains('submitted');
      }).length;

      // Fetch points from users table
      int points = 0;
      try {
        final userRow = await supabase
            .from('users')
            .select('reward_points')
            .eq('id', userId)
            .maybeSingle();
        points = (userRow?['reward_points'] as num?)?.toInt() ?? 0;
      } catch (_) {
        try {
          final profileRow = await supabase
              .from('profiles')
              .select('reward_points')
              .eq('id', userId)
              .maybeSingle();
          points = (profileRow?['reward_points'] as num?)?.toInt() ?? 0;
        } catch (_) {}
      }

      final badge = BadgeSystem.getBadgeForPoints(points);
      final rank = '${badge.starText} ${badge.name}';

      if (mounted) {
        setState(() {
          _totalReports = list.length;
          _resolvedReports = resolved;
          _pendingReports = pending;
          _userPoints = points;
          _userRank = rank;
        });
      }
    } catch (e) {
      print('Error loading user stats: $e');
    }
  }

  Future<void> _saveProfile() async {
    try {
      final userId = user?.id;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      print('💾 Saving profile data for user: $userId');

      final fullName = _nameController.text.trim();
      final email = _emailController.text.trim();
      final phoneNumber = _phoneController.text.trim();
      final address = _addressController.text.trim();

      // Save to profiles table when available
      final profileData = {
        'id': userId,
        'full_name': fullName,
        'email': email,
        'phone_number': phoneNumber,
        'address': address,
        'updated_at': DateTime.now().toIso8601String(),
      };

      print('📝 Profile data: $profileData');
      try {
        await supabase.from('profiles').upsert(profileData);
        print('✅ Profile saved to profiles table');
      } catch (e) {
        if (_isMissingProfilesTableError(e)) {
          print('⚠️ profiles table not found, saving to auth metadata only');
        } else {
          rethrow;
        }
      }

      // Mirror key profile fields into users table for role-based dashboards.
      try {
        await supabase
            .from('users')
            .update({
              'display_name': fullName,
              'email': email,
              'phone_number': phoneNumber,
              'address': address,
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('id', userId);
        print('✅ Profile synced to users table');
      } catch (e) {
        print('⚠️ Could not sync users table profile fields: $e');
      }

      await _saveToAuthMetadata(
        fullName: fullName,
        phoneNumber: phoneNumber,
        address: address,
      );
      print('✅ Profile metadata saved');

      // Also update email in auth if changed
      final currentEmail = user?.email ?? '';
      if (email != currentEmail && email.isNotEmpty) {
        try {
          print('📧 Updating email in auth system...');
          await supabase.auth.updateUser(UserAttributes(email: email));
          print('✅ Email updated successfully');
        } catch (e) {
          print('⚠️ Email update note: $e');
          // Email update might need confirmation, but profile is saved
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Profile updated successfully'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
        setState(() => _isEditMode = false);
      }
    } catch (e) {
      print('❌ Error saving profile: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error: $e'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
      }
    }
  }

  bool _isMissingProfilesTableError(dynamic error) {
    if (error is PostgrestException) {
      return error.code == 'PGRST205' ||
          (error.message.contains('public.profiles') &&
              error.message.toLowerCase().contains('could not find'));
    }

    final text = error.toString().toLowerCase();
    return text.contains('pgrst205') ||
        (text.contains('public.profiles') && text.contains('could not find'));
  }

  void _loadFromAuthMetadata() {
    setState(() {
      _nameController.text =
          (user?.userMetadata?['full_name'] ??
                  user?.userMetadata?['display_name'] ??
                  '')
              .toString();
      _emailController.text = user?.email ?? '';
      _phoneController.text = (user?.userMetadata?['phone_number'] ?? '')
          .toString();
      _addressController.text = (user?.userMetadata?['address'] ?? '')
          .toString();
      _isLoadingUserData = false;
    });
  }

  Future<void> _saveToAuthMetadata({
    required String fullName,
    required String phoneNumber,
    required String address,
  }) async {
    await supabase.auth.updateUser(
      UserAttributes(
        data: {
          'full_name': fullName,
          'display_name': fullName,
          'phone_number': phoneNumber,
          'address': address,
        },
      ),
    );
  }

  Future<void> _handleLogout() async {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              try {
                if (mounted) Navigator.pop(dialogContext);
                await Supabase.instance.client.auth.signOut();
                if (!mounted) return;

                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(
                    builder: (_) => const LoginScreenGlassmorphism(),
                  ),
                  (route) => false,
                );
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text('Logout failed: $e')));
                }
              }
            },
            child: const Text('Logout', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Show edit dialog if editing
    if (_isEditMode) {
      return Scaffold(
        backgroundColor: const Color(0xFFF8F9FA),
        appBar: AppBar(
          title: const Text('Edit Profile'),
          centerTitle: true,
          backgroundColor: Colors.white,
          elevation: 0,
          foregroundColor: Colors.black,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              // Profile Avatar
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Center(
                  child: Text(
                    _getInitials(),
                    style: const TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              // Edit Fields
              _buildEditFieldFull('Full Name', _nameController, Icons.person),
              const SizedBox(height: 16),
              _buildEditFieldFull(
                'Email',
                _emailController,
                Icons.email,
                enabled: true,
              ),
              const SizedBox(height: 16),
              _buildEditFieldFull(
                'Phone Number',
                _phoneController,
                Icons.phone,
              ),
              const SizedBox(height: 16),
              _buildEditFieldFull(
                'Address',
                _addressController,
                Icons.location_on,
              ),
              const SizedBox(height: 24),
              // Save/Cancel Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        setState(() => _isEditMode = false);
                        _loadUserData();
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _saveProfile,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF667EEA),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text('Save Profile ✓'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    // Main Profile Page
    return Scaffold(
      backgroundColor: Colors.white,
      body: AnimatedBuilder(
        animation: _animationController,
        builder: (context, child) {
          return FadeTransition(
            opacity: _fadeAnimation,
            child: SlideTransition(
              position: _slideAnimation,
              child: CustomScrollView(
                slivers: [
                  // Animated App Bar
                  SliverAppBar(
                    expandedHeight: 200,
                    pinned: true,
                    backgroundColor: Colors.transparent,
                    elevation: 0,
                    actions: [
                      Container(
                        margin: const EdgeInsets.only(right: 8.0, top: 8.0),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: IconButton(
                          icon: const Icon(
                            Icons.logout,
                            color: Colors.white,
                            size: 20,
                          ),
                          onPressed: _handleLogout,
                          tooltip: 'Logout',
                          splashRadius: 20,
                        ),
                      ),
                    ],
                    flexibleSpace: FlexibleSpaceBar(
                      background: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFF667eea),
                              Color(0xFF764ba2),
                              Color(0xFF667eea),
                            ],
                          ),
                        ),
                        child: SafeArea(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const SizedBox(height: 20),
                              Hero(
                                tag: 'profile_avatar',
                                child: Container(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.3),
                                        blurRadius: 20,
                                        offset: const Offset(0, 8),
                                      ),
                                    ],
                                  ),
                                  child: CircleAvatar(
                                    radius: 50,
                                    backgroundColor: Colors.white,
                                    backgroundImage:
                                        user?.userMetadata?['avatar_url'] !=
                                            null
                                        ? NetworkImage(
                                            user!.userMetadata!['avatar_url'],
                                          )
                                        : null,
                                    child:
                                        user?.userMetadata?['avatar_url'] ==
                                            null
                                        ? const Icon(
                                            Icons.person,
                                            size: 50,
                                            color: Color(0xFF667eea),
                                          )
                                        : null,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                _nameController.text.isEmpty
                                    ? (user?.userMetadata?['display_name'] ??
                                          user?.email?.split('@')[0] ??
                                          'User')
                                    : _nameController.text,
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                user?.email ?? 'No email',
                                style: const TextStyle(
                                  fontSize: 16,
                                  color: Colors.white70,
                                ),
                              ),
                              const SizedBox(height: 16),
                              // Points and Badge Display
                              _buildPointsBadgeDisplay(),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Content Section
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          // Profile Information Card
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.grey.withOpacity(0.1),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Profile Header Title with Edit Button
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'My Profile Information',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    GestureDetector(
                                      onTap: () =>
                                          setState(() => _isEditMode = true),
                                      child: Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: const Color(
                                            0xFF667EEA,
                                          ).withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: const Text(
                                          '✏️ Edit',
                                          style: TextStyle(
                                            color: Color(0xFF667EEA),
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                // Name
                                _buildProfileInfoRow(
                                  'Full Name',
                                  _nameController.text.isEmpty
                                      ? '—'
                                      : _nameController.text,
                                  Icons.person,
                                ),
                                const SizedBox(height: 12),
                                // Email
                                _buildProfileInfoRow(
                                  'Email Address',
                                  _emailController.text.isEmpty
                                      ? '—'
                                      : _emailController.text,
                                  Icons.email,
                                ),
                                const SizedBox(height: 12),
                                // Phone
                                _buildProfileInfoRow(
                                  'Phone Number',
                                  _phoneController.text.isEmpty
                                      ? '—'
                                      : _phoneController.text,
                                  Icons.phone,
                                ),
                                const SizedBox(height: 12),
                                // Address
                                _buildProfileInfoRow(
                                  'Address',
                                  _addressController.text.isEmpty
                                      ? '—'
                                      : _addressController.text,
                                  Icons.location_on,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          // Points Earned and Rank Card
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.purple.shade600,
                                  Colors.purple.shade800,
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.purple.withOpacity(0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.amber.withOpacity(0.3),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.star,
                                    color: Colors.amber,
                                    size: 32,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Points Earned: $_userPoints',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'Rank: $_userRank',
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          // Statistics Cards
                          Row(
                            children: [
                              Expanded(
                                child: _buildStatCard(
                                  icon: Icons.report,
                                  title: 'Total\nReports',
                                  value: '$_totalReports',
                                  color: Colors.blue,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _buildStatCard(
                                  icon: Icons.check_circle,
                                  title: 'Resolved',
                                  value: '$_resolvedReports',
                                  color: Colors.green,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _buildStatCard(
                                  icon: Icons.pending,
                                  title: 'Pending',
                                  value: '$_pendingReports',
                                  color: Colors.red,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          // My Reports Section
                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const UserReportsStatusScreen(),
                                ),
                              );
                            },
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.grey.withOpacity(0.1),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.purple.withOpacity(0.1),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.description,
                                      color: Colors.purple,
                                      size: 28,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: const [
                                        Text(
                                          'My Reports',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        SizedBox(height: 4),
                                        Text(
                                          'View all your submitted reports',
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: Colors.grey,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(
                                    Icons.arrow_forward_ios,
                                    color: Colors.grey,
                                    size: 18,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          // Leaderboard
                          _buildLeaderboard(),
                          const SizedBox(height: 16),
                          // SOS Functions Section
                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const SOSEmergencyHistoryScreen(),
                                ),
                              );
                            },
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.red.shade600,
                                    Colors.red.shade800,
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.red.withOpacity(0.3),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: const Row(
                                children: [
                                  Icon(
                                    Icons.warning_rounded,
                                    color: Colors.white,
                                    size: 32,
                                  ),
                                  SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'SOS Functions',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        SizedBox(height: 4),
                                        Text(
                                          'Emergency alerts & settings',
                                          style: TextStyle(
                                            color: Colors.white70,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    Icons.arrow_forward_ios,
                                    color: Colors.white70,
                                    size: 20,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 32),
                          // Achievement Section
                          _buildAchievementSection(),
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
      floatingActionButton: MediaQuery.of(context).viewInsets.bottom == 0
          ? ScaleTransition(
              scale: _fadeAnimation,
              child: FloatingActionButton.extended(
                onPressed: () => setState(() => _isEditMode = true),
                icon: const Icon(Icons.edit),
                label: const Text('Edit Profile'),
                backgroundColor: const Color(0xFF667eea),
              ),
            )
          : null,
    );
  }

  Widget _buildEditFieldFull(
    String label,
    TextEditingController controller,
    IconData icon, {
    bool enabled = true,
    bool obscure = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          enabled: enabled,
          obscureText: obscure,
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: const Color(0xFF667EEA)),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            filled: !enabled,
            fillColor: !enabled ? Colors.grey[100] : Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
          ),
        ),
      ],
    );
  }

  String _getInitials() {
    final name = _nameController.text.isEmpty
        ? (user?.userMetadata?['display_name'] ?? '')
        : _nameController.text;

    if (name.isEmpty) {
      return user?.email?.substring(0, 1).toUpperCase() ?? 'U';
    }
    final names = name.split(' ');
    if (names.length > 1) {
      return '${names[0][0]}${names[1][0]}'.toUpperCase();
    }
    return name.substring(0, 1).toUpperCase();
  }

  Widget _buildStatCard({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(title, style: const TextStyle(fontSize: 14, color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildAchievementSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Achievements',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          childAspectRatio: 1.1,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          children: [
            _buildAchievementCard(
              icon: Icons.emoji_events,
              title: 'First Reporter',
              description: 'Created your first\nreport',
              isUnlocked: true,
              backgroundColor: Colors.amber,
            ),
            _buildAchievementCard(
              icon: Icons.local_fire_department,
              title: 'Rising Star',
              description: 'Get 100 likes on\nreports',
              isUnlocked: true,
              backgroundColor: Colors.orange,
            ),
            _buildAchievementCard(
              icon: Icons.emoji_events,
              title: 'First Reporter',
              description: 'Created your first\nreport',
              isUnlocked: true,
              backgroundColor: Colors.amber,
            ),
            _buildAchievementCard(
              icon: Icons.public,
              title: 'Community\nHero',
              description: 'Help resolve 10\nissues',
              isUnlocked: true,
              backgroundColor: Colors.purple,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAchievementCard({
    required IconData icon,
    required String title,
    required String description,
    required bool isUnlocked,
    required Color backgroundColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: backgroundColor.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: backgroundColor, size: 32),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildPointsBadgeDisplay() {
    final points = _userPoints;
    final badge = BadgeSystem.getBadgeForPoints(points);
    final nextBadge = BadgeSystem.getNextBadge(points);
    final progress = BadgeSystem.getProgressToNextBadge(points);
    final pointsToNext = BadgeSystem.getPointsToNextBadge(points);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.3), width: 2),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Badge Icon
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: badge.color.withOpacity(0.2),
                  shape: BoxShape.circle,
                  border: Border.all(color: badge.color, width: 3),
                ),
                child: Center(
                  child: Text(
                    badge.emoji,
                    style: const TextStyle(fontSize: 30),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              // Points and Badge Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.star, color: Colors.amber, size: 20),
                        const SizedBox(width: 4),
                        Text(
                          '$points Points',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      badge.name,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: badge.color,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      badge.starText,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (nextBadge != null) ...[
            const SizedBox(height: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Next: ${nextBadge.name}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white70,
                      ),
                    ),
                    Text(
                      '$pointsToNext points to go',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white70,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: Colors.white.withOpacity(0.2),
                    valueColor: AlwaysStoppedAnimation<Color>(nextBadge.color),
                    minHeight: 8,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLeaderboard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Leadership',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const LeaderboardScreen(),
              ),
            );
          },
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.emoji_events,
                    color: Colors.amber,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        'Leaderboard',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'See top community reporters',
                        style: TextStyle(fontSize: 14, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios,
                  color: Colors.grey,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // Helper function to display profile information rows
  Widget _buildProfileInfoRow(String label, String value, IconData icon) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFF667EEA).withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: const Color(0xFF667EEA), size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
