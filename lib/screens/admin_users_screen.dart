import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../services/admin_service.dart';
import '../models/user.dart';
import '../utils/theme.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  final AdminService _adminService = AdminService();
  
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  bool _showBannedOnly = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // Search and Filters
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(16),
              ),
            ),
            child: Column(
              children: [
                // Search Bar
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search users...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _searchQuery = '';
                              });
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value.toLowerCase();
                    });
                  },
                ),
                
                const SizedBox(height: 12),
                
                // Filter Options
                Row(
                  children: [
                    FilterChip(
                      label: const Text('Show Banned Only'),
                      selected: _showBannedOnly,
                      onSelected: (selected) {
                        setState(() {
                          _showBannedOnly = selected;
                        });
                      },
                      avatar: const Icon(Icons.block, size: 16),
                    ),
                    
                    const Spacer(),
                    
                    // User Stats
                    StreamBuilder<List<AppUser>>(
                      stream: _adminService.getAllUsersStream(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) return const SizedBox.shrink();
                        
                        final users = snapshot.data!;
                        final bannedCount = users.where((u) => u.isBanned).length;
                        
                        return Text(
                          'Total: ${users.length} | Banned: $bannedCount',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                            fontWeight: FontWeight.w500,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          // Users List
          Expanded(
            child: StreamBuilder<List<AppUser>>(
              stream: _adminService.getAllUsersStream(limit: 200),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error, size: 64, color: Colors.red),
                        const SizedBox(height: 16),
                        const Text(
                          'Error loading users',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          snapshot.error.toString(),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.grey),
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
                
                List<AppUser> users = snapshot.data ?? [];
                
                // Apply filters
                if (_showBannedOnly) {
                  users = users.where((user) => user.isBanned).toList();
                }
                
                // Apply search filter
                if (_searchQuery.isNotEmpty) {
                  users = users.where((user) {
                    return user.displayName.toLowerCase().contains(_searchQuery) ||
                           user.email.toLowerCase().contains(_searchQuery);
                  }).toList();
                }
                
                if (users.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _searchQuery.isNotEmpty ? Icons.search_off : Icons.people_outline,
                          size: 64,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _searchQuery.isNotEmpty ? 'No users match your search' : 'No users found',
                          style: const TextStyle(fontSize: 18, color: Colors.grey),
                        ),
                        if (_searchQuery.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _searchQuery = '';
                              });
                            },
                            child: const Text('Clear search'),
                          ),
                        ],
                      ],
                    ),
                  );
                }
                
                return RefreshIndicator(
                  onRefresh: () async {
                    setState(() {}); // Refresh the stream
                    await Future.delayed(const Duration(seconds: 1));
                  },
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: users.length,
                    itemBuilder: (context, index) {
                      final user = users[index];
                      return _buildUserCard(user);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
      
      // Floating Action Button for Quick Actions
      floatingActionButton: FloatingActionButton(
        onPressed: _showUserManagementActions,
        backgroundColor: AppTheme.primaryColor,
        child: const Icon(Icons.admin_panel_settings, color: Colors.white),
      ),
    );
  }

  Widget _buildUserCard(AppUser user) {
    final isBanned = user.isBanned;
    final isAnonymous = user.isAnonymous;
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: InkWell(
        onTap: () => _showUserDetails(user),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row
              Row(
                children: [
                  // User Avatar
                  CircleAvatar(
                    radius: 25,
                    backgroundImage: user.photoUrl != null
                        ? CachedNetworkImageProvider(user.photoUrl!)
                        : null,
                    backgroundColor: isBanned 
                        ? Colors.red.withValues(alpha: 0.1)
                        : AppTheme.primaryColor,
                    child: user.photoUrl == null
                        ? Text(
                            user.displayName.isNotEmpty 
                                ? user.displayName.substring(0, 1).toUpperCase()
                                : 'U',
                            style: TextStyle(
                              color: isBanned ? Colors.red : Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          )
                        : null,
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
                                user.displayName.isNotEmpty ? user.displayName : 'Anonymous User',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: isBanned ? Colors.red : Colors.black,
                                  decoration: isBanned ? TextDecoration.lineThrough : null,
                                ),
                              ),
                            ),
                            
                            // Status Badges
                            if (isBanned)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.red.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
                                ),
                                child: const Text(
                                  'BANNED',
                                  style: TextStyle(
                                    color: Colors.red,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            
                            if (isAnonymous) ...[
                              const SizedBox(width: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.orange.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  'GUEST',
                                  style: TextStyle(
                                    color: Colors.orange,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        
                        const SizedBox(height: 4),
                        
                        Text(
                          user.email.isNotEmpty ? user.email : 'No email',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                        
                        const SizedBox(height: 4),
                        
                        Row(
                          children: [
                            Text(
                              'Joined: ${DateFormat('MMM dd, yyyy').format(user.createdAt)}',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[500],
                              ),
                            ),
                            
                            const SizedBox(width: 16),
                            
                            if (user.lastLogin != null)
                              Text(
                                'Last seen: ${DateFormat('MMM dd').format(user.lastLogin!)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[500],
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  
                  // Actions Menu
                  PopupMenuButton<String>(
                    onSelected: (value) => _handleUserAction(value, user),
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'view',
                        child: Row(
                          children: [
                            Icon(Icons.visibility, size: 16),
                            SizedBox(width: 8),
                            Text('View Details'),
                          ],
                        ),
                      ),
                      if (!isBanned)
                        const PopupMenuItem(
                          value: 'ban',
                          child: Row(
                            children: [
                              Icon(Icons.block, size: 16, color: Colors.red),
                              SizedBox(width: 8),
                              Text('Ban User', style: TextStyle(color: Colors.red)),
                            ],
                          ),
                        )
                      else
                        const PopupMenuItem(
                          value: 'unban',
                          child: Row(
                            children: [
                              Icon(Icons.check_circle, size: 16, color: Colors.green),
                              SizedBox(width: 8),
                              Text('Unban User', style: TextStyle(color: Colors.green)),
                            ],
                          ),
                        ),
                      const PopupMenuItem(
                        value: 'reports',
                        child: Row(
                          children: [
                            Icon(Icons.report, size: 16),
                            SizedBox(width: 8),
                            Text('View Reports'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              
              const SizedBox(height: 12),
              
              // User Statistics
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildUserStat('Reports', '${user.reportsSubmitted}', Icons.report, AppTheme.primaryColor),
                    _buildUserStat('Resolved', '${user.reportsResolved}', Icons.check_circle, Colors.green),
                    _buildUserStat('Points', '${user.totalPoints}', Icons.star, Colors.amber),
                    _buildUserStat('Level', _calculateUserLevel(user.totalPoints).toString(), Icons.trending_up, Colors.purple),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUserStat(String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  int _calculateUserLevel(int points) {
    if (points < 100) return 1;
    if (points < 500) return 2;
    if (points < 1000) return 3;
    if (points < 2500) return 4;
    return 5;
  }

  void _showUserDetails(AppUser user) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(user.displayName.isNotEmpty ? user.displayName : 'User Details'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (user.photoUrl != null) ...[
                Center(
                  child: CircleAvatar(
                    radius: 40,
                    backgroundImage: CachedNetworkImageProvider(user.photoUrl!),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              
              _buildDetailRow('User ID', user.id),
              _buildDetailRow('Email', user.email.isNotEmpty ? user.email : 'Not provided'),
              _buildDetailRow('Display Name', user.displayName.isNotEmpty ? user.displayName : 'Not set'),
              _buildDetailRow('Account Type', user.isAnonymous ? 'Anonymous/Guest' : 'Registered'),
              _buildDetailRow('Status', user.isBanned ? 'Banned' : 'Active'),
              _buildDetailRow('Member Since', DateFormat('MMM dd, yyyy HH:mm').format(user.createdAt)),
              
              if (user.lastLogin != null)
                _buildDetailRow('Last Login', DateFormat('MMM dd, yyyy HH:mm').format(user.lastLogin!)),
              
              const SizedBox(height: 12),
              
              const Text(
                'Statistics',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              
              const SizedBox(height: 8),
              
              _buildDetailRow('Reports Submitted', '${user.reportsSubmitted}'),
              _buildDetailRow('Reports Resolved', '${user.reportsResolved}'),
              _buildDetailRow('Total Points', '${user.totalPoints}'),
              _buildDetailRow('User Level', '${_calculateUserLevel(user.totalPoints)}'),
              
              if (user.badges.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  'Badges',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 4,
                  children: user.badges.map((badge) => Chip(
                    label: Text(badge, style: const TextStyle(fontSize: 12)),
                    backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.1),
                  )).toList(),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          if (!user.isBanned)
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _handleUserAction('ban', user);
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Ban User', style: TextStyle(color: Colors.white)),
            )
          else
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _handleUserAction('unban', user);
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
              child: const Text('Unban User', style: TextStyle(color: Colors.white)),
            ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: Colors.grey),
            ),
          ),
        ],
      ),
    );
  }

  void _handleUserAction(String action, AppUser user) {
    switch (action) {
      case 'view':
        _showUserDetails(user);
        break;
      case 'ban':
        _showBanConfirmation(user);
        break;
      case 'unban':
        _showUnbanConfirmation(user);
        break;
      case 'reports':
        _showUserReports(user);
        break;
    }
  }

  void _showBanConfirmation(AppUser user) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ban User'),
        content: Text('Are you sure you want to ban ${user.displayName.isNotEmpty ? user.displayName : 'this user'}? They will not be able to access the app.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _banUser(user, true);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Ban User', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showUnbanConfirmation(AppUser user) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Unban User'),
        content: Text('Are you sure you want to unban ${user.displayName.isNotEmpty ? user.displayName : 'this user'}? They will regain access to the app.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await _banUser(user, false);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: const Text('Unban User', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _banUser(AppUser user, bool ban) async {
    try {
      await _adminService.updateUserStatus(user.id, ban);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ban ? 'User has been banned' : 'User has been unbanned'),
            backgroundColor: ban ? Colors.red : Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating user status: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showUserReports(AppUser user) {
    // Navigate to a filtered reports view for this user
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text('${user.displayName}\'s Reports'),
            backgroundColor: AppTheme.primaryColor,
            foregroundColor: Colors.white,
          ),
          body: StreamBuilder<List<dynamic>>(
            stream: _adminService.firestore
                .collection('reports')
                .where('userId', isEqualTo: user.id)
                .orderBy('createdAt', descending: true)
                .snapshots()
                .map((snapshot) => snapshot.docs.map((doc) => {
                      'id': doc.id,
                      ...doc.data()
                    }).toList()),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(
                  child: Text('No reports found for this user'),
                );
              }
              
              final reports = snapshot.data!;
              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: reports.length,
                itemBuilder: (context, index) {
                  final report = reports[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      title: Text(report['title'] ?? 'Unknown'),
                      subtitle: Text(report['description'] ?? 'No description'),
                      trailing: Text(
                        DateFormat('MMM dd').format(
                          (report['createdAt'] as dynamic)?.toDate() ?? DateTime.now(),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  void _showUserManagementActions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'User Management',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.refresh),
              title: const Text('Refresh Users'),
              onTap: () {
                Navigator.pop(context);
                setState(() {});
              },
            ),
            ListTile(
              leading: const Icon(Icons.filter_alt_off),
              title: const Text('Clear Filters'),
              onTap: () {
                Navigator.pop(context);
                setState(() {
                  _showBannedOnly = false;
                  _searchController.clear();
                  _searchQuery = '';
                });
              },
            ),
            ListTile(
              leading: const Icon(Icons.admin_panel_settings),
              title: const Text('Manage Admins'),
              onTap: () {
                Navigator.pop(context);
                _showAdminManagement();
              },
            ),
            ListTile(
              leading: const Icon(Icons.download),
              title: const Text('Export User Data'),
              onTap: () {
                Navigator.pop(context);
                // TODO: Implement export functionality
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Export feature coming soon')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showAdminManagement() {
    // Show admin management interface
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Admin Management'),
        content: const Text('Admin management features are under development.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}