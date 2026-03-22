// ignore_for_file: undefined_method, undefined_getter, undefined_identifier, undefined_class, argument_type_not_assignable, uri_does_not_exist, body_might_complete_normally, instance_access_to_static_member, unchecked_use_of_nullable_value, unused_element, unused_import, undefined_named_parameter, use_build_context_synchronously
import 'package:flutter/material.dart';
import '../services/admin_service.dart';
import '../widgets/admin_auth_wrapper.dart';
import '../utils/theme.dart';

/// Test screen to demonstrate real-time admin authentication features
class AdminTestScreen extends StatefulWidget {
  const AdminTestScreen({super.key});

  @override
  State<AdminTestScreen> createState() => _AdminTestScreenState();
}

class _AdminTestScreenState extends State<AdminTestScreen> {
  final AdminService _adminService = AdminService();

  @override
  Widget build(BuildContext context) {
    return AdminAuthWrapper(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Admin Auth Test'),
          backgroundColor: AppTheme.primaryColor,
          foregroundColor: Colors.white,
        ),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Real-time Admin Authentication Test',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),

              // Real-time session status
              _buildStatusCard(),

              const SizedBox(height: 20),

              // Real-time admin profile
              _buildProfileCard(),

              const SizedBox(height: 20),

              // Real-time permissions
              _buildPermissionsCard(),

              const SizedBox(height: 20),

              // Test actions
              _buildTestActions(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Session Status',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            StreamBuilder<AdminSessionStatus>(
              stream: _adminService.adminSessionStream,
              builder: (context, snapshot) {
                final status =
                    snapshot.data ?? AdminSessionStatus.notAuthenticated;
                Color statusColor;
                String statusText;
                IconData statusIcon;

                switch (status) {
                  case AdminSessionStatus.active:
                    statusColor = Colors.green;
                    statusText = 'Active Session';
                    statusIcon = Icons.check_circle;
                    break;
                  case AdminSessionStatus.deactivated:
                    statusColor = Colors.orange;
                    statusText = 'Account Deactivated';
                    statusIcon = Icons.pause_circle;
                    break;
                  case AdminSessionStatus.banned:
                    statusColor = Colors.red;
                    statusText = 'Account Banned';
                    statusIcon = Icons.block;
                    break;
                  case AdminSessionStatus.notAdmin:
                    statusColor = Colors.amber;
                    statusText = 'Not Admin';
                    statusIcon = Icons.warning;
                    break;
                  case AdminSessionStatus.notAuthenticated:
                    statusColor = Colors.grey;
                    statusText = 'Not Authenticated';
                    statusIcon = Icons.person_off;
                    break;
                }

                return Row(
                  children: [
                    Icon(statusIcon, color: statusColor),
                    const SizedBox(width: 8),
                    Text(
                      statusText,
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: statusColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Admin Profile',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            StreamBuilder<Map<String, dynamic>?>(
              stream: _adminService.adminProfileStream,
              builder: (context, snapshot) {
                final profile = snapshot.data;

                if (profile == null) {
                  return const Text('No admin profile data');
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildProfileItem(
                      'Name',
                      profile['displayName'] ?? 'Unknown',
                    ),
                    _buildProfileItem('Email', profile['email'] ?? 'Unknown'),
                    _buildProfileItem('Role', profile['role'] ?? 'admin'),
                    _buildProfileItem(
                      'Department',
                      profile['department'] ?? 'General',
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Widget _buildPermissionsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Real-time Permissions',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Column(
              children: AdminPermission.values.map((permission) {
                return StreamBuilder<bool>(
                  stream: _adminService.hasPermissionStream(permission),
                  builder: (context, snapshot) {
                    final hasPermission = snapshot.data ?? false;
                    return ListTile(
                      dense: true,
                      leading: Icon(
                        hasPermission ? Icons.check_circle : Icons.cancel,
                        color: hasPermission ? Colors.green : Colors.red,
                        size: 20,
                      ),
                      title: Text(
                        permission.toString().split('.').last,
                        style: const TextStyle(fontSize: 14),
                      ),
                      trailing: hasPermission
                          ? const Text(
                              'Granted',
                              style: TextStyle(
                                color: Colors.green,
                                fontSize: 12,
                              ),
                            )
                          : const Text(
                              'Denied',
                              style: TextStyle(color: Colors.red, fontSize: 12),
                            ),
                    );
                  },
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTestActions() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Test Actions',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const Text(
              'These demonstrate real-time authentication:',
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton.icon(
                  onPressed: () =>
                      _testPermission(AdminPermission.reportManagement),
                  icon: const Icon(Icons.report, size: 16),
                  label: const Text('Test Report Mgmt'),
                ),
                ElevatedButton.icon(
                  onPressed: () =>
                      _testPermission(AdminPermission.userManagement),
                  icon: const Icon(Icons.people, size: 16),
                  label: const Text('Test User Mgmt'),
                ),
                ElevatedButton.icon(
                  onPressed: () => _testPermission(AdminPermission.analytics),
                  icon: const Icon(Icons.analytics, size: 16),
                  label: const Text('Test Analytics'),
                ),
                ElevatedButton.icon(
                  onPressed: () =>
                      _testPermission(AdminPermission.systemConfig),
                  icon: const Icon(Icons.settings, size: 16),
                  label: const Text('Test Settings'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'Note: If admin privileges are revoked in real-time, you will be automatically logged out.',
              style: TextStyle(
                fontSize: 12,
                color: Colors.orange,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _testPermission(AdminPermission permission) {
    _adminService.hasPermissionStream(permission).first.then((hasPermission) {
      final message = hasPermission
          ? 'Permission granted for ${permission.toString().split('.').last}'
          : 'Permission denied for ${permission.toString().split('.').last}';

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: hasPermission ? Colors.green : Colors.red,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    });
  }
}
