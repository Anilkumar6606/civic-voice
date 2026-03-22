import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/admin_notification_service.dart';
import '../widgets/glassmorphism_widgets.dart';
import '../utils/theme.dart';

class AdminNotificationsScreen extends StatefulWidget {
  const AdminNotificationsScreen({super.key});

  @override
  State<AdminNotificationsScreen> createState() => _AdminNotificationsScreenState();
}

class _AdminNotificationsScreenState extends State<AdminNotificationsScreen>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  
  String _selectedFilter = 'all';
  bool _isMarkingAllAsRead = false;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
  }

  void _setupAnimations() {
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

  Future<void> _markAllAsRead() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _isMarkingAllAsRead = true);
    
    try {
      await AdminNotificationService.markAllAsRead(user.uid);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('All notifications marked as read'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error marking notifications as read: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isMarkingAllAsRead = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    
    if (user == null) {
      return Scaffold(
        body: GlassmorphismBackground(
          child: const Center(
            child: Text(
              'Please log in to view notifications',
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: GlassmorphismBackground(
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: SlideTransition(
              position: _slideAnimation,
              child: Column(
                children: [
                  _buildHeader(),
                  _buildFilterTabs(),
                  Expanded(child: _buildNotificationsList(user.uid)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final user = FirebaseAuth.instance.currentUser;
    
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back, color: Colors.white),
          ),
          const SizedBox(width: 12),
          const Icon(
            Icons.notifications,
            size: 32,
            color: AppTheme.accentPrimary,
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Notifications',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          
          // Unread count badge
          if (user != null)
            StreamBuilder<int>(
              stream: AdminNotificationService.getUnreadNotificationsCount(user.uid),
              builder: (context, snapshot) {
                final unreadCount = snapshot.data ?? 0;
                if (unreadCount == 0) return const SizedBox.shrink();
                
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    unreadCount > 99 ? '99+' : unreadCount.toString(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              },
            ),
          
          const SizedBox(width: 12),
          
          // Mark all as read button
          IconButton(
            onPressed: _isMarkingAllAsRead ? null : _markAllAsRead,
            icon: _isMarkingAllAsRead
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Icon(Icons.done_all, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterTabs() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: GlassmorphismContainer(
        padding: const EdgeInsets.all(8),
        child: Row(
          children: [
            Expanded(child: _buildFilterTab('all', 'All')),
            const SizedBox(width: 8),
            Expanded(child: _buildFilterTab('unread', 'Unread')),
            const SizedBox(width: 8),
            Expanded(child: _buildFilterTab('admin', 'Admin')),
            const SizedBox(width: 8),
            Expanded(child: _buildFilterTab('reports', 'Reports')),
          ],
        ),
      ),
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
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationsList(String userId) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: StreamBuilder<List<NotificationData>>(
        stream: AdminNotificationService.getUserNotifications(userId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: GlassmorphismContainer(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error, color: Colors.red, size: 48),
                    const SizedBox(height: 16),
                    Text(
                      'Error loading notifications: ${snapshot.error}',
                      style: const TextStyle(color: Colors.white),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: AppTheme.accentPrimary),
            );
          }

          final allNotifications = snapshot.data ?? [];
          final filteredNotifications = _filterNotifications(allNotifications);

          if (filteredNotifications.isEmpty) {
            return Center(
              child: GlassmorphismContainer(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _getEmptyStateIcon(),
                      color: Colors.white.withValues(alpha: 0.5),
                      size: 64,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _getEmptyStateMessage(),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 16,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            itemCount: filteredNotifications.length,
            itemBuilder: (context, index) {
              final notification = filteredNotifications[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildNotificationCard(notification),
              );
            },
          );
        },
      ),
    );
  }

  List<NotificationData> _filterNotifications(List<NotificationData> notifications) {
    switch (_selectedFilter) {
      case 'unread':
        return notifications.where((n) => !n.isRead).toList();
      case 'admin':
        return notifications.where((n) => 
          n.type == NotificationType.adminRequest ||
          n.type == NotificationType.adminApproval ||
          n.type == NotificationType.adminRejection
        ).toList();
      case 'reports':
        return notifications.where((n) => 
          n.type == NotificationType.reportAssignment ||
          n.type == NotificationType.reportUpdate
        ).toList();
      default:
        return notifications;
    }
  }

  IconData _getEmptyStateIcon() {
    switch (_selectedFilter) {
      case 'unread':
        return Icons.mark_email_read;
      case 'admin':
        return Icons.admin_panel_settings;
      case 'reports':
        return Icons.assignment;
      default:
        return Icons.notifications_off;
    }
  }

  String _getEmptyStateMessage() {
    switch (_selectedFilter) {
      case 'unread':
        return 'No unread notifications.\nYou\'re all caught up!';
      case 'admin':
        return 'No admin-related notifications';
      case 'reports':
        return 'No report notifications';
      default:
        return 'No notifications yet.\nWe\'ll notify you when something happens.';
    }
  }

  Widget _buildNotificationCard(NotificationData notification) {
    return GestureDetector(
      onTap: () => _handleNotificationTap(notification),
      child: GlassmorphismContainer(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Notification icon
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: _getNotificationColor(notification.type).withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: _getNotificationColor(notification.type),
                  width: 2,
                ),
              ),
              child: Icon(
                _getNotificationIcon(notification.type),
                color: _getNotificationColor(notification.type),
                size: 20,
              ),
            ),
            
            const SizedBox(width: 12),
            
            // Notification content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          notification.title,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: notification.isRead 
                                ? FontWeight.w600 
                                : FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      if (!notification.isRead)
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppTheme.accentPrimary,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  
                  const SizedBox(height: 4),
                  
                  Text(
                    notification.message,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withValues(alpha: 0.8),
                      height: 1.4,
                    ),
                  ),
                  
                  const SizedBox(height: 8),
                  
                  Row(
                    children: [
                      Icon(
                        Icons.schedule,
                        color: Colors.white.withValues(alpha: 0.5),
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _formatDate(notification.createdAt),
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.5),
                          fontSize: 12,
                        ),
                      ),
                      const Spacer(),
                      if (notification.isRead && notification.readAt != null)
                        Text(
                          'Read ${_formatDate(notification.readAt!)}',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.5),
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getNotificationColor(NotificationType type) {
    switch (type) {
      case NotificationType.adminRequest:
      case NotificationType.adminApproval:
        return Colors.green;
      case NotificationType.adminRejection:
        return Colors.red;
      case NotificationType.reportAssignment:
      case NotificationType.reportUpdate:
        return Colors.blue;
      case NotificationType.departmentUpdate:
        return Colors.purple;
      case NotificationType.systemAnnouncement:
        return Colors.orange;
    }
  }

  IconData _getNotificationIcon(NotificationType type) {
    switch (type) {
      case NotificationType.adminRequest:
        return Icons.person_add;
      case NotificationType.adminApproval:
        return Icons.check_circle;
      case NotificationType.adminRejection:
        return Icons.cancel;
      case NotificationType.reportAssignment:
        return Icons.assignment_ind;
      case NotificationType.reportUpdate:
        return Icons.update;
      case NotificationType.departmentUpdate:
        return Icons.apartment;
      case NotificationType.systemAnnouncement:
        return Icons.campaign;
    }
  }

  Future<void> _handleNotificationTap(NotificationData notification) async {
    // Mark as read if not already read
    if (!notification.isRead) {
      await AdminNotificationService.markAsRead(notification.id);
    }

    // Handle navigation based on notification type
    switch (notification.type) {
      case NotificationType.adminRequest:
      case NotificationType.adminApproval:
      case NotificationType.adminRejection:
        // Navigate to admin dashboard or show details
        _showNotificationDetails(notification);
        break;
      case NotificationType.reportAssignment:
      case NotificationType.reportUpdate:
        // Navigate to report details
        final reportId = notification.metadata?['reportId'];
        if (reportId != null) {
          // Navigate to report detail screen
          _showNotificationDetails(notification);
        }
        break;
      default:
        _showNotificationDetails(notification);
    }
  }

  void _showNotificationDetails(NotificationData notification) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: GlassmorphismContainer(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    _getNotificationIcon(notification.type),
                    color: _getNotificationColor(notification.type),
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      notification.title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
              
              const SizedBox(height: 16),
              
              Text(
                notification.message,
                style: const TextStyle(
                  fontSize: 16,
                  color: Colors.white,
                  height: 1.5,
                ),
              ),
              
              const SizedBox(height: 16),
              
              Text(
                'Received: ${_formatDate(notification.createdAt)}',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 14,
                ),
              ),
              
              if (notification.metadata != null) ...[
                const SizedBox(height: 16),
                const Text(
                  'Additional Details:',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                ...notification.metadata!.entries.map((entry) {
                  if (entry.key.contains('At') || entry.key.contains('Id')) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '${_formatKey(entry.key)}: ${entry.value}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 14,
                      ),
                    ),
                  );
                }).toList(),
              ],
              
              const SizedBox(height: 20),
              
              SizedBox(
                width: double.infinity,
                child: GlassmorphismButton(
                  text: 'Close',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatKey(String key) {
    return key.split('_')
        .map((word) => word[0].toUpperCase() + word.substring(1))
        .join(' ');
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
