import 'package:flutter/material.dart';
import '../utils/theme.dart';
import 'home_screen_glassmorphism.dart';
import 'admin_main_screen.dart';
import 'super_admin_dashboard_screen.dart';

// Department sectors for division admins
enum DepartmentSector {
  water('Water Department', Icons.water_drop, Color(0xFF00BCD4)),
  fire('Fire Department', Icons.local_fire_department, Color(0xFFFF5722)),
  electricity('Electricity Department', Icons.flash_on, Color(0xFFFFC107)),
  health('Health Department', Icons.local_hospital, Color(0xFFE91E63)),
  sanitation(
    'Sanitation Department',
    Icons.cleaning_services,
    Color(0xFF8BC34A),
  ),
  transportation(
    'Transportation Department',
    Icons.directions_bus,
    Color(0xFF673AB7),
  ),
  education('Education Department', Icons.school, Color(0xFF2196F3)),
  publicSafety('Public Safety', Icons.security, Color(0xFF455A64));

  final String label;
  final IconData icon;
  final Color color;

  const DepartmentSector(this.label, this.icon, this.color);
}

class StartingScreen extends StatefulWidget {
  const StartingScreen({super.key});

  @override
  State<StartingScreen> createState() => _StartingScreenState();
}

class _StartingScreenState extends State<StartingScreen> {
  int _currentStep = 0; // 0: Main roles, 1: Department selection

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Container(
        color: Colors.white,
        child: _currentStep == 0
            ? _buildMainRoleSelection()
            : _buildDepartmentSelection(),
      ),
    );
  }

  /// Main Role Selection Screen
  Widget _buildMainRoleSelection() {
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // App Logo
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor,
                  borderRadius: BorderRadius.circular(100),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 20,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.report_problem,
                  size: 60,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 32),

              // App Title
              const Text(
                'CivicVoice',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Your Voice for Change',
                style: TextStyle(fontSize: 16, color: AppTheme.textSecondary),
              ),

              const SizedBox(height: 48),

              // Subtitle
              const Text(
                'Select Your Role',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),

              const SizedBox(height: 32),

              // 1. User Role
              RoleCard(
                title: 'User',
                icon: Icons.person,
                description: 'Report issues and contribute\nto your community',
                onTap: () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (context) => const HomeScreenGlassmorphism(),
                    ),
                  );
                },
                color: const Color(0xFF2196F3),
              ),

              const SizedBox(height: 16),

              // 2. Department Admin (Division/Sector Admin)
              RoleCard(
                title: 'Department Admin',
                icon: Icons.domain,
                description: 'Manage reports for your\ndepartment/sector',
                onTap: () {
                  setState(() {
                    _currentStep = 1; // Go to department selection
                  });
                },
                color: const Color(0xFFFF9800),
              ),

              const SizedBox(height: 16),

              // 3. Super Admin Role
              RoleCard(
                title: 'Super Admin',
                icon: Icons.admin_panel_settings,
                description:
                    'Full system control and\nadministration oversight',
                onTap: () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (context) => const SuperAdminDashboardScreen(),
                    ),
                  );
                },
                color: const Color(0xFF9C27B0),
              ),

              const SizedBox(height: 48),

              // Demo Mode Info
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.1),
                  border: Border.all(color: Colors.amber),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info, color: Colors.amber, size: 24),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Authentication disabled for development',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Department Selection Screen
  Widget _buildDepartmentSelection() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Back Button
            Align(
              alignment: Alignment.topLeft,
              child: IconButton(
                onPressed: () {
                  setState(() {
                    _currentStep = 0;
                  });
                },
                icon: const Icon(Icons.arrow_back),
              ),
            ),

            const SizedBox(height: 24),

            // Title
            const Text(
              'Select Your Department',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Choose the sector you manage',
              style: TextStyle(fontSize: 14, color: AppTheme.textSecondary),
            ),

            const SizedBox(height: 32),

            // Department Grid
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
              ),
              itemCount: DepartmentSector.values.length,
              itemBuilder: (context, index) {
                final dept = DepartmentSector.values[index];
                return DepartmentCard(
                  sector: dept,
                  onTap: () {
                    // Navigate to department admin screen
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        builder: (context) =>
                            AdminMainScreen(departmentSector: dept),
                      ),
                    );
                  },
                );
              },
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

/// Reusable Role Card Widget
class RoleCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final String description;
  final VoidCallback onTap;
  final Color color;

  const RoleCard({
    super.key,
    required this.title,
    required this.icon,
    required this.description,
    required this.onTap,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: color.withValues(alpha: 0.3), width: 2),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.1),
                blurRadius: 10,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Row(
            children: [
              // Icon
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 32),
              ),
              const SizedBox(width: 16),
              // Text
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              // Arrow
              Icon(Icons.arrow_forward, color: color, size: 24),
            ],
          ),
        ),
      ),
    );
  }
}

/// Department Card Widget for Grid Display
class DepartmentCard extends StatelessWidget {
  final DepartmentSector sector;
  final VoidCallback onTap;

  const DepartmentCard({super.key, required this.sector, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(
              color: sector.color.withValues(alpha: 0.3),
              width: 2,
            ),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: sector.color.withValues(alpha: 0.1),
                blurRadius: 10,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Department Icon
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: sector.color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(sector.icon, size: 48, color: sector.color),
              ),
              const SizedBox(height: 12),
              // Department Name
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  sector.label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
