// ignore_for_file: undefined_method, undefined_getter, undefined_identifier, undefined_class, argument_type_not_assignable, uri_does_not_exist, body_might_complete_normally, instance_access_to_static_member, unchecked_use_of_nullable_value, unused_element, unused_import, undefined_named_parameter, use_build_context_synchronously
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/admin_service.dart';
import '../services/auth_service.dart';
import '../utils/theme.dart';
import '../screens/admin_login_screen.dart';

class AdminAuthWrapper extends StatefulWidget {
  final Widget child;
  final VoidCallback? onAccessDenied;
  final VoidCallback? onSessionExpired;

  const AdminAuthWrapper({
    super.key,
    required this.child,
    this.onAccessDenied,
    this.onSessionExpired,
  });

  @override
  State<AdminAuthWrapper> createState() => _AdminAuthWrapperState();
}

class _AdminAuthWrapperState extends State<AdminAuthWrapper> {
  final AdminService _adminService = AdminService();

  AdminSessionStatus _currentStatus = AdminSessionStatus.notAuthenticated;
  bool _hasShownDialog = false;

  @override
  void initState() {
    super.initState();
    _initializeAdminSession();
  }

  void _initializeAdminSession() {
    // Start admin session tracking
    _adminService.startAdminSession();
  }

  @override
  void dispose() {
    // End admin session when widget is disposed
    _adminService.endAdminSession();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context, listen: false);

    return StreamBuilder<AuthState>(
      stream: authService.authStateChanges,
      builder: (context, authSnapshot) {
        if (!authSnapshot.hasData || authSnapshot.data!.session == null) {
          return _buildAccessDeniedScreen('Not Authenticated');
        }

        return StreamBuilder<AdminSessionStatus>(
          stream: _adminService.adminSessionStream,
          builder: (context, sessionSnapshot) {
            if (sessionSnapshot.connectionState == ConnectionState.waiting) {
              return _buildLoadingScreen();
            }

            final status =
                sessionSnapshot.data ?? AdminSessionStatus.notAuthenticated;

            // Handle status changes
            if (_currentStatus != status) {
              _handleStatusChange(_currentStatus, status);
              _currentStatus = status;
            }

            switch (status) {
              case AdminSessionStatus.active:
                return widget.child;

              case AdminSessionStatus.notAuthenticated:
                return _buildAccessDeniedScreen('Authentication Required');

              case AdminSessionStatus.notAdmin:
                return _buildAccessDeniedScreen('Admin Privileges Required');

              case AdminSessionStatus.deactivated:
                return _buildAccessDeniedScreen('Admin Account Deactivated');

              case AdminSessionStatus.banned:
                return _buildAccessDeniedScreen('Admin Account Suspended');
            }
          },
        );
      },
    );
  }

  void _handleStatusChange(
    AdminSessionStatus oldStatus,
    AdminSessionStatus newStatus,
  ) {
    // Prevent multiple dialogs
    if (_hasShownDialog) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      switch (newStatus) {
        case AdminSessionStatus.deactivated:
          _showStatusChangeDialog(
            'Admin Access Revoked',
            'Your admin privileges have been deactivated by a system administrator.',
            Colors.orange,
            Icons.warning,
          );
          break;

        case AdminSessionStatus.banned:
          _showStatusChangeDialog(
            'Account Suspended',
            'Your admin account has been suspended. Please contact a system administrator.',
            Colors.red,
            Icons.block,
          );
          break;

        case AdminSessionStatus.notAdmin:
          if (oldStatus == AdminSessionStatus.active) {
            _showStatusChangeDialog(
              'Admin Privileges Removed',
              'Your admin access has been removed by a system administrator.',
              Colors.red,
              Icons.security,
            );
          }
          break;

        case AdminSessionStatus.active:
          // Reset dialog flag when becoming active
          _hasShownDialog = false;
          break;

        case AdminSessionStatus.notAuthenticated:
          // Handle authentication loss
          break;
      }
    });
  }

  void _showStatusChangeDialog(
    String title,
    String message,
    Color color,
    IconData icon,
  ) {
    if (_hasShownDialog) return;
    _hasShownDialog = true;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 8),
            Text(title),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _handleAccessDenied();
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _handleAccessDenied() {
    if (widget.onAccessDenied != null) {
      widget.onAccessDenied!();
    } else {
      // Default behavior - navigate to login
      _navigateToLogin();
    }
  }

  void _navigateToLogin() async {
    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      await authService.signOut();
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const AdminLoginScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      // Handle sign out error
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error signing out: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildLoadingScreen() {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Verifying admin access...'),
          ],
        ),
      ),
    );
  }

  Widget _buildAccessDeniedScreen(String reason) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Access Denied'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.block, size: 64, color: Colors.red[600]),
              ),

              const SizedBox(height: 24),

              Text(
                'Access Denied',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.red[700],
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                reason,
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(color: AppTheme.textSecondary),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 32),

              // Session Status Indicator
              StreamBuilder<AdminSessionStatus>(
                stream: _adminService.adminSessionStream,
                builder: (context, snapshot) {
                  final status =
                      snapshot.data ?? AdminSessionStatus.notAuthenticated;
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: _getStatusColor(status).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _getStatusColor(status).withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _getStatusIcon(status),
                          size: 16,
                          color: _getStatusColor(status),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _getStatusText(status),
                          style: TextStyle(
                            color: _getStatusColor(status),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),

              const SizedBox(height: 32),

              ElevatedButton.icon(
                onPressed: _navigateToLogin,
                icon: const Icon(Icons.login),
                label: const Text('Go to Admin Login'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                ),
              ),

              const SizedBox(height: 16),

              TextButton(
                onPressed: () {
                  if (Navigator.canPop(context)) {
                    Navigator.pop(context);
                  }
                },
                child: const Text('Go Back'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getStatusColor(AdminSessionStatus status) {
    switch (status) {
      case AdminSessionStatus.active:
        return Colors.green;
      case AdminSessionStatus.notAuthenticated:
        return Colors.grey;
      case AdminSessionStatus.notAdmin:
        return Colors.orange;
      case AdminSessionStatus.deactivated:
        return Colors.orange;
      case AdminSessionStatus.banned:
        return Colors.red;
    }
  }

  IconData _getStatusIcon(AdminSessionStatus status) {
    switch (status) {
      case AdminSessionStatus.active:
        return Icons.check_circle;
      case AdminSessionStatus.notAuthenticated:
        return Icons.person_off;
      case AdminSessionStatus.notAdmin:
        return Icons.security;
      case AdminSessionStatus.deactivated:
        return Icons.pause_circle;
      case AdminSessionStatus.banned:
        return Icons.block;
    }
  }

  String _getStatusText(AdminSessionStatus status) {
    switch (status) {
      case AdminSessionStatus.active:
        return 'Active Admin';
      case AdminSessionStatus.notAuthenticated:
        return 'Not Authenticated';
      case AdminSessionStatus.notAdmin:
        return 'Not Admin';
      case AdminSessionStatus.deactivated:
        return 'Deactivated';
      case AdminSessionStatus.banned:
        return 'Suspended';
    }
  }
}

// Real-time admin permission checker widget
class AdminPermissionChecker extends StatelessWidget {
  final AdminPermission permission;
  final Widget child;
  final Widget? fallback;

  const AdminPermissionChecker({
    super.key,
    required this.permission,
    required this.child,
    this.fallback,
  });

  @override
  Widget build(BuildContext context) {
    final adminService = AdminService();

    return StreamBuilder<bool>(
      stream: adminService.hasPermissionStream(permission),
      builder: (context, snapshot) {
        final hasPermission = snapshot.data ?? false;

        if (hasPermission) {
          return child;
        } else {
          return fallback ?? const SizedBox.shrink();
        }
      },
    );
  }
}
