import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../utils/badge_system.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({Key? key}) : super(key: key);

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  final supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _leaderboardData = [];
  bool _isLoading = true;
  String? _currentUserId;

  @override
  void initState() {
    super.initState();
    _currentUserId = supabase.auth.currentUser?.id;
    _loadLeaderboard();
  }

  Future<void> _loadLeaderboard() async {
    setState(() => _isLoading = true);

    try {
      final merged = <String, Map<String, dynamic>>{};

      // Source 1: users table (primary source for current app points)
      try {
        final usersRows = await supabase
            .from('users')
            .select('id, display_name, email, reward_points')
            .limit(200);
        for (final raw in (usersRows as List)) {
          final row = Map<String, dynamic>.from(raw as Map);
          final id = (row['id'] ?? '').toString();
          if (id.isEmpty) continue;
          final points = (row['reward_points'] as num?)?.toInt() ?? 0;
          final displayName = (row['display_name'] ?? '').toString().trim();
          final email = (row['email'] ?? '').toString().trim();

          merged[id] = {
            'id': id,
            'full_name': displayName,
            'email': email,
            'reward_points': points,
          };
        }
      } catch (_) {}

      // Source 2: profiles table (legacy/fallback source)
      try {
        final profileRows = await supabase
            .from('profiles')
            .select('id, full_name, email, reward_points')
            .limit(200);

        for (final raw in (profileRows as List)) {
          final row = Map<String, dynamic>.from(raw as Map);
          final id = (row['id'] ?? '').toString();
          if (id.isEmpty) continue;

          final profilePoints = (row['reward_points'] as num?)?.toInt() ?? 0;
          final profileName = (row['full_name'] ?? '').toString().trim();
          final profileEmail = (row['email'] ?? '').toString().trim();

          if (!merged.containsKey(id)) {
            merged[id] = {
              'id': id,
              'full_name': profileName,
              'email': profileEmail,
              'reward_points': profilePoints,
            };
          } else {
            final current = merged[id]!;
            final currentPoints =
                (current['reward_points'] as num?)?.toInt() ?? 0;
            // Keep the higher value when sources are temporarily out of sync.
            if (profilePoints > currentPoints) {
              current['reward_points'] = profilePoints;
            }
            final currentName = (current['full_name'] ?? '').toString().trim();
            if (currentName.isEmpty && profileName.isNotEmpty) {
              current['full_name'] = profileName;
            }
            final currentEmail = (current['email'] ?? '').toString().trim();
            if (currentEmail.isEmpty && profileEmail.isNotEmpty) {
              current['email'] = profileEmail;
            }
          }
        }
      } catch (_) {}

      final rows = merged.values.toList(growable: false)
        ..sort(
          (a, b) => ((b['reward_points'] as num?)?.toInt() ?? 0).compareTo(
            (a['reward_points'] as num?)?.toInt() ?? 0,
          ),
        );

      setState(() {
        _leaderboardData = rows
            .take(50)
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading leaderboard: $e');

      // Check if it's a missing table error
      if (e.toString().contains('PGRST205') ||
          e.toString().contains('could not find') ||
          e.toString().toLowerCase().contains('public.profiles')) {
        print(
          '⚠️ Profiles table not found - leaderboard will be empty until database is set up',
        );
        setState(() {
          _leaderboardData = [];
          _isLoading = false;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Leaderboard requires database setup. Please run the migration SQL.',
              ),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 5),
            ),
          );
        }
      } else {
        setState(() => _isLoading = false);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error loading leaderboard: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [const Color(0xFF667eea), const Color(0xFF764ba2)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      '🏆 Leaderboard',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.refresh, color: Colors.white),
                      onPressed: _loadLeaderboard,
                    ),
                  ],
                ),
              ),

              // Leaderboard List
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      )
                    : _leaderboardData.isEmpty
                    ? _buildEmptyState()
                    : RefreshIndicator(
                        color: const Color(0xFF667eea),
                        onRefresh: _loadLeaderboard,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _leaderboardData.length,
                          itemBuilder: (context, index) {
                            final user = _leaderboardData[index];
                            final isCurrentUser = user['id'] == _currentUserId;
                            return _buildLeaderboardCard(
                              user,
                              index + 1,
                              isCurrentUser,
                            );
                          },
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLeaderboardCard(
    Map<String, dynamic> user,
    int rank,
    bool isCurrentUser,
  ) {
    final points = (user['reward_points'] as num?)?.toInt() ?? 0;
    final badge = BadgeSystem.getBadgeForPoints(points);
    final name = user['full_name'] ?? user['email']?.split('@')[0] ?? 'User';

    // Trophy color for top 3
    Color? rankColor;
    IconData? rankIcon;
    if (rank == 1) {
      rankColor = const Color(0xFFFFD700); // Gold
      rankIcon = Icons.emoji_events;
    } else if (rank == 2) {
      rankColor = const Color(0xFFC0C0C0); // Silver
      rankIcon = Icons.emoji_events;
    } else if (rank == 3) {
      rankColor = const Color(0xFFCD7F32); // Bronze
      rankIcon = Icons.emoji_events;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isCurrentUser ? Colors.amber.withOpacity(0.15) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: isCurrentUser
            ? Border.all(color: Colors.amber, width: 2)
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Rank
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: rankColor ?? Colors.grey.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: rankIcon != null
                    ? Icon(rankIcon, color: Colors.white, size: 20)
                    : Text(
                        '$rank',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: rankColor != null
                              ? Colors.white
                              : Colors.black54,
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 16),

            // User Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: isCurrentUser
                                ? Colors.amber.shade900
                                : Colors.black87,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isCurrentUser)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.amber,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'YOU',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.star, color: Colors.amber, size: 16),
                      const SizedBox(width: 4),
                      Text(
                        '$points points',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: isCurrentUser
                              ? Colors.black87
                              : Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(width: 12),

            // Badge
            Column(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: badge.color.withOpacity(0.2),
                    shape: BoxShape.circle,
                    border: Border.all(color: badge.color, width: 2),
                  ),
                  child: Center(
                    child: Text(
                      badge.emoji,
                      style: const TextStyle(fontSize: 24),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  badge.name,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: badge.color,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.emoji_events_outlined,
            size: 80,
            color: Colors.white.withOpacity(0.5),
          ),
          const SizedBox(height: 16),
          Text(
            'No rankings yet',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white.withOpacity(0.8),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Complete reports to earn points\nand appear on the leaderboard!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Colors.white.withOpacity(0.6),
            ),
          ),
        ],
      ),
    );
  }
}
