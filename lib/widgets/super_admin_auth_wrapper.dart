// ignore_for_file: undefined_method, undefined_getter, undefined_identifier, undefined_class, argument_type_not_assignable, uri_does_not_exist, body_might_complete_normally, instance_access_to_static_member, unchecked_use_of_nullable_value, unused_element, unused_import, undefined_named_parameter, use_build_context_synchronously
import 'package:flutter/material.dart';
import 'package:civic_voice/services/super_admin_service.dart';

/// SuperAdmin authentication wrapper
class SuperAdminAuthWrapper extends StatelessWidget {
  final Widget child;
  final Widget? fallback;

  const SuperAdminAuthWrapper({Key? key, required this.child, this.fallback})
    : super(key: key);

  @override
  Widget build(BuildContext context) {
    final superAdminService = SuperAdminService();

    return StreamBuilder<bool>(
      stream: superAdminService.superAdminStatusStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final isSuperAdmin = snapshot.data ?? false;

        if (isSuperAdmin) {
          return child;
        }

        return fallback ?? const SuperAdminAccessDeniedScreen();
      },
    );
  }
}

/// Screen shown when SuperAdmin access is denied
class SuperAdminAccessDeniedScreen extends StatelessWidget {
  const SuperAdminAccessDeniedScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Access Denied'),
        backgroundColor: Colors.red[600],
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.admin_panel_settings_outlined,
                size: 80,
                color: Colors.red[400],
              ),
              const SizedBox(height: 24),
              Text(
                'SuperAdmin Access Required',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: Colors.red[700],
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                'You need SuperAdmin privileges to access this section.',
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(color: Colors.grey[600]),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back),
                label: const Text('Go Back'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue[600],
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
