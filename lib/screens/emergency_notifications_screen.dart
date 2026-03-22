import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/emergency_notification.dart';
import '../services/sos_service.dart';
import 'package:url_launcher/url_launcher.dart';

class EmergencyNotificationsScreen extends StatefulWidget {
  const EmergencyNotificationsScreen({Key? key}) : super(key: key);

  @override
  State<EmergencyNotificationsScreen> createState() =>
      _EmergencyNotificationsScreenState();
}

class _EmergencyNotificationsScreenState
    extends State<EmergencyNotificationsScreen> {
  List<EmergencyNotification> _emergencies = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadEmergencies();
  }

  /// Load emergency notifications from database
  Future<void> _loadEmergencies() async {
    setState(() => _isLoading = true);
    try {
      // Fetch from Supabase
      // For now, using a stream - you can implement pagination if needed
    } catch (e) {
      print('❌ Error loading emergencies: $e');
    }
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: _buildAppBar(), body: _buildBody());
  }

  /// Build app bar
  AppBar _buildAppBar() {
    return AppBar(
      title: const Text('🚨 Emergency Notifications'),
      backgroundColor: Colors.red[600],
      elevation: 0,
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh),
          onPressed: _loadEmergencies,
        ),
      ],
    );
  }

  /// Build body with tabs
  Widget _buildBody() {
    return Column(
      children: [
        // Tabs for filtering
        Padding(
          padding: const EdgeInsets.all(12.0),
          child: Row(
            children: [
              Expanded(child: _buildFilterChip('All', Icons.list, Colors.grey)),
              Expanded(
                child: _buildFilterChip(
                  'Nearby',
                  Icons.location_on,
                  Colors.blue,
                ),
              ),
              Expanded(
                child: _buildFilterChip(
                  'Unresolved',
                  Icons.warning,
                  Colors.red,
                ),
              ),
            ],
          ),
        ),
        const Divider(),
        // Emergency list
        Expanded(child: _buildEmergencyList()),
      ],
    );
  }

  /// Build filter chips
  Widget _buildFilterChip(String label, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(color: color, fontSize: 12)),
        ],
      ),
    );
  }

  /// Build emergency list
  Widget _buildEmergencyList() {
    return StreamBuilder<List<EmergencyNotification>>(
      stream: SOSService.getAllEmergenciesStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.check_circle, size: 64, color: Colors.green[400]),
                const SizedBox(height: 16),
                const Text(
                  'No emergency alerts',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const Text(
                  'All is well in your area',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          );
        }

        final emergencies = snapshot.data!;
        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: emergencies.length,
          itemBuilder: (context, index) {
            final emergency = emergencies[index];
            return _buildEmergencyCard(context, emergency);
          },
        );
      },
    );
  }

  /// Build individual emergency card
  Widget _buildEmergencyCard(
    BuildContext context,
    EmergencyNotification emergency,
  ) {
    final timeAgo = _getTimeAgo(emergency.createdAt);
    final sosType =
        SOSTypes.getByType(emergency.emergencyType) ?? SOSTypes.other;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: emergency.isResolved ? Colors.green : Colors.red,
            width: 2,
          ),
          gradient: LinearGradient(
            colors: emergency.isResolved
                ? [Colors.green[50]!, Colors.green[100]!]
                : [Colors.red[50]!, Colors.orange[50]!],
          ),
        ),
        child: Column(
          children: [
            // Header with emoji, type, and status
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
                gradient: LinearGradient(
                  colors: emergency.isResolved
                      ? [Colors.green[600]!, Colors.green[700]!]
                      : [Colors.red[600]!, Colors.orange[600]!],
                ),
              ),
              child: Row(
                children: [
                  // Emoji and type
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(sosType.emoji, style: const TextStyle(fontSize: 36)),
                      const SizedBox(height: 4),
                      Text(
                        sosType.name.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  // Status badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: emergency.isResolved
                          ? Colors.green[300]
                          : Colors.orange[300],
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      emergency.isResolved ? '✅ RESOLVED' : '🚨 ACTIVE',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // User info
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Person card with photo
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.7),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[300]!),
                    ),
                    child: Row(
                      children: [
                        // User avatar
                        CircleAvatar(
                          radius: 32,
                          backgroundColor: Colors.grey[300],
                          backgroundImage: emergency.userPhotoUrl != null
                              ? NetworkImage(emergency.userPhotoUrl!)
                              : null,
                          child: emergency.userPhotoUrl == null
                              ? Text(
                                  emergency.userName.isNotEmpty
                                      ? emergency.userName[0].toUpperCase()
                                      : '?',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(width: 12),
                        // User details
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                emergency.userName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '📱 ${emergency.userPhone}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey,
                                ),
                              ),
                              Text(
                                '📧 ${emergency.userEmail}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Time and location info
                  _buildInfoRow(
                    icon: Icons.schedule,
                    label: timeAgo,
                    color: Colors.blue,
                  ),

                  const SizedBox(height: 8),

                  _buildInfoRow(
                    icon: Icons.location_on,
                    label: emergency.address,
                    color: Colors.red,
                  ),

                  // Description if available
                  if (emergency.description != null &&
                      emergency.description!.isNotEmpty)
                    Column(
                      children: [
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              const Text('📝', style: TextStyle(fontSize: 18)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  emergency.description!,
                                  style: const TextStyle(fontSize: 14),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                  // Notified to info
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.purple[50],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.purple[200]!),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '📢 Alert Sent To:',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.purple,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: emergency.notifiedTo
                              .map(
                                (recipient) => _buildRecipientBadge(recipient),
                              )
                              .toList(),
                        ),
                      ],
                    ),
                  ),

                  // Responses count
                  if (emergency.responsesCount > 0)
                    Column(
                      children: [
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.blue[50],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              const Text('👥', style: TextStyle(fontSize: 20)),
                              const SizedBox(width: 8),
                              Text(
                                '${emergency.responsesCount} people responded',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),

            // Action buttons
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: Colors.grey[300]!)),
              ),
              child: Row(
                children: [
                  // Call button
                  Expanded(
                    child: _buildActionButton(
                      icon: Icons.call,
                      label: 'Call',
                      color: Colors.green,
                      onTap: () => _callUser(emergency.userPhone),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // View on map
                  Expanded(
                    child: _buildActionButton(
                      icon: Icons.map,
                      label: 'Map',
                      color: Colors.blue,
                      onTap: () =>
                          _openMap(emergency.latitude, emergency.longitude),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Resolve (if admin)
                  Expanded(
                    child: _buildActionButton(
                      icon: Icons.check,
                      label: 'Resolved',
                      color: Colors.purple,
                      onTap: () => _markResolved(emergency.id),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build info row
  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 14),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  /// Build recipient badge
  Widget _buildRecipientBadge(String recipient) {
    String emoji = '';
    String label = '';

    switch (recipient) {
      case 'police':
        emoji = '🚔';
        label = 'Police';
        break;
      case 'hospital':
        emoji = '🏥';
        label = 'Hospital';
        break;
      case 'reporter':
        emoji = '📰';
        label = 'Reporters';
        break;
      case 'admin':
        emoji = '👨‍💼';
        label = 'Admin';
        break;
      case 'nearby_users':
        emoji = '👥';
        label = 'Nearby Users';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.purple[200],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '$emoji $label',
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }

  /// Build action button
  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  /// Call user
  Future<void> _callUser(String phone) async {
    if (phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Phone number not available')),
      );
      return;
    }

    final uri = Uri(scheme: 'tel', path: phone);
    if (await canLaunch(uri.toString())) {
      await launch(uri.toString());
    }
  }

  /// Open map
  Future<void> _openMap(double lat, double lon) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$lat,$lon',
    );
    if (await canLaunch(uri.toString())) {
      await launch(uri.toString());
    }
  }

  /// Mark emergency as resolved
  Future<void> _markResolved(String emergencyId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mark as Resolved?'),
        content: const Text('Are you sure this emergency is resolved?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: const Text('Yes, Resolved'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await SOSService.markSOSAsResolved(emergencyId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              success ? '✅ Marked as resolved' : '❌ Error marking resolved',
            ),
          ),
        );
      }
    }
  }

  /// Get time ago string
  String _getTimeAgo(DateTime dateTime) {
    final difference = DateTime.now().difference(dateTime);

    if (difference.inSeconds < 60) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return DateFormat('MMM d, yyyy HH:mm').format(dateTime);
    }
  }
}
