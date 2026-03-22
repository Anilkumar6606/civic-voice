import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../utils/theme.dart';
import '../utils/constants.dart';
import '../widgets/glassmorphism_widgets.dart';
import 'department_portal/department_portal_screen.dart';

class DepartmentLoginScreen extends StatefulWidget {
  const DepartmentLoginScreen({super.key});

  @override
  State<DepartmentLoginScreen> createState() => _DepartmentLoginScreenState();
}

class _DepartmentLoginScreenState extends State<DepartmentLoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final AuthService _authService = AuthService();

  bool _isLoading = false;
  String? _selectedDepartment;

  final List<String> departments = Department.values
      .map((department) => department.displayName)
      .toList();

  static const Map<String, String> _departmentEmails = {
    'Public Works Department (PWD)': 'pwddept@gmail.com',
    'Water Supply & Sewerage Department': 'waterdept@gmail.com',
    'Electricity Department': 'electricitydept@gmail.com',
    'Sanitation & Waste Management Department': 'sanitationdept@gmail.com',
    'Traffic Department': 'trafficdept@gmail.com',
    'Law & Order (Police) Department': 'policedept@gmail.com',
    'Environment & Parks Department': 'environmentdept@gmail.com',
    'Public Health Department': 'healthdept@gmail.com',
  };

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _onDepartmentChanged(String? value) {
    setState(() {
      _selectedDepartment = value;
      _emailController.text = value == null
          ? ''
          : (_departmentEmails[value] ?? '');
    });
  }

  String _normalizeDepartment(String value) {
    return value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  Future<void> _loginAsDepartmentAdmin() async {
    if (!_formKey.currentState!.validate() || _selectedDepartment == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill all fields and select a department'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text;
      final selectedDepartment = _selectedDepartment!;

      if (kDebugMode) {
        print('🔐 Department login attempt for: $email');
        print('🏢 Department: $_selectedDepartment');
      }

      // Authenticate with email and password
      final response = await _authService.signInWithEmail(email, password);

      if (response.user == null || response.session == null) {
        throw Exception('Authentication failed');
      }

      if (kDebugMode) {
        print('✅ Authentication successful');
      }

      // Validate department admin mapping from database.
      // Prefer user_id-based validation (source of truth) and fallback to email.
      final adminInfo =
          await _authService.getDepartmentAdminInfoByUserId(
            response.user!.id,
          ) ??
          await _authService.getDepartmentAdminInfo(email);
      final dbDepartment = (adminInfo?['department'] ?? '').toString().trim();
      final dbUserId = (adminInfo?['user_id'] ?? '').toString().trim();
      final signedInEmail = (response.user?.email ?? '').trim();

      final departmentMatches =
          _normalizeDepartment(dbDepartment) ==
          _normalizeDepartment(selectedDepartment);
      final dbEmail = (adminInfo?['email'] ?? '').toString().trim();
      final emailMatches =
          dbEmail.isEmpty ||
          (signedInEmail.isNotEmpty &&
              signedInEmail.toLowerCase() == dbEmail.toLowerCase());

      // Accept legacy rows where user_id is not linked yet; department+email+status
      // checks still prevent cross-department access.
      final userMatches = dbUserId.isEmpty || dbUserId == response.user!.id;

      if (kDebugMode) {
        print(
          '🔍 Department admin check result: ${adminInfo != null}, deptMatch=$departmentMatches, emailMatch=$emailMatches, userMatch=$userMatches',
        );
      }

      if (adminInfo == null ||
          !departmentMatches ||
          !emailMatches ||
          !userMatches) {
        await _authService.signOut();
        throw Exception(
          'Access Denied - Your account is not assigned to the selected department',
        );
      }

      if (kDebugMode) {
        print('🎉 Department admin login successful!');
      }

      // Navigate to department dashboard
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => Provider<AuthService>(
              create: (_) => _authService,
              child: DepartmentPortalScreen(
                initialDepartment: selectedDepartment,
              ),
            ),
          ),
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Department login error: $e');
      }

      if (mounted) {
        String errorMessage = e.toString();
        if (errorMessage.contains('Access Denied')) {
          errorMessage =
              'Access Denied - Department administrator privileges required';
        } else if (errorMessage.contains('invalid-credential') ||
            errorMessage.contains('user-not-found') ||
            errorMessage.contains('wrong-password')) {
          errorMessage = 'Invalid email or password';
        } else if (errorMessage.contains('too-many-requests')) {
          errorMessage = 'Too many failed attempts. Please try again later';
        } else {
          errorMessage = 'Login failed. Please try again';
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return GlassmorphismBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: AppTheme.textPrimary),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - kToolbarHeight,
                  ),
                  child: IntrinsicHeight(
                    child: AnimationLimiter(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: AnimationConfiguration.toStaggeredList(
                          duration: AppConstants.normalAnimation,
                          childAnimationBuilder: (widget) => SlideAnimation(
                            horizontalOffset: 20.0,
                            child: FadeInAnimation(child: widget),
                          ),
                          children: [
                            const SizedBox(height: 40),

                            // Header Section
                            AnimationConfiguration.staggeredList(
                              position: 0,
                              child: Column(
                                children: [
                                  // Department Icon with Glassmorphism
                                  GlassmorphismContainer(
                                    width: 80,
                                    height: 80,
                                    borderRadius: AppTheme.radiusLarge,
                                    child: const Icon(
                                      Icons.domain,
                                      size: 40,
                                      color: AppTheme.accentPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: AppTheme.spacingLG),

                                  // Title
                                  Text(
                                    'Department Admin Login',
                                    style: AppTheme.headingLarge,
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: AppTheme.spacingSM),

                                  // Subtitle
                                  Text(
                                    'Access your department\'s dashboard',
                                    style: AppTheme.bodyText,
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: AppTheme.spacing2XL),

                            // Login Form
                            AnimationConfiguration.staggeredList(
                              position: 1,
                              child: GlassmorphismContainer(
                                width: double.infinity,
                                padding: const EdgeInsets.all(
                                  AppTheme.spacingXL,
                                ),
                                child: Form(
                                  key: _formKey,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      // Department Selection Dropdown
                                      Text(
                                        'Select Your Department',
                                        style: AppTheme.bodyText.copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(
                                        height: AppTheme.spacingSM,
                                      ),

                                      Container(
                                        decoration: BoxDecoration(
                                          color: Colors.white.withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(
                                            AppTheme.radiusMedium,
                                          ),
                                          border: Border.all(
                                            color: Colors.white.withOpacity(
                                              0.2,
                                            ),
                                          ),
                                        ),
                                        child: DropdownButtonHideUnderline(
                                          child: DropdownButton<String>(
                                            isExpanded: true,
                                            value: _selectedDepartment,
                                            hint: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 16,
                                                  ),
                                              child: Text(
                                                'Choose department...',
                                                style: TextStyle(
                                                  color: Colors.white
                                                      .withOpacity(0.6),
                                                ),
                                              ),
                                            ),
                                            items: departments.map((dept) {
                                              return DropdownMenuItem<String>(
                                                value: dept,
                                                child: Padding(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 16,
                                                      ),
                                                  child: Text(
                                                    dept,
                                                    style: const TextStyle(
                                                      color: Colors.black,
                                                      fontSize: 14,
                                                    ),
                                                  ),
                                                ),
                                              );
                                            }).toList(),
                                            onChanged: _onDepartmentChanged,
                                            dropdownColor: Colors.white,
                                            style: const TextStyle(
                                              color: Colors.black,
                                              fontSize: 14,
                                            ),
                                          ),
                                        ),
                                      ),

                                      const SizedBox(
                                        height: AppTheme.spacingLG,
                                      ),

                                      // Email Input
                                      GlassmorphismInput(
                                        placeholder: 'Department Email',
                                        icon: Icons.mail_outline,
                                        controller: _emailController,
                                        enabled: false,
                                        keyboardType:
                                            TextInputType.emailAddress,
                                        validator: (value) {
                                          if (value?.isEmpty ?? true) {
                                            return 'Email is required';
                                          }
                                          if (!RegExp(
                                            r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                                          ).hasMatch(value!)) {
                                            return 'Enter a valid email address';
                                          }
                                          return null;
                                        },
                                      ),

                                      const SizedBox(
                                        height: AppTheme.spacingLG,
                                      ),

                                      // Password Input
                                      GlassmorphismInput(
                                        placeholder: 'Password',
                                        icon: Icons.lock_outline,
                                        controller: _passwordController,
                                        isPassword: true,
                                        validator: (value) {
                                          if (value?.isEmpty ?? true) {
                                            return 'Password is required';
                                          }
                                          return null;
                                        },
                                      ),

                                      const SizedBox(
                                        height: AppTheme.spacingXL,
                                      ),

                                      // Login Button
                                      GlassmorphismButton(
                                        text: 'LOGIN AS DEPT ADMIN',
                                        onPressed: _isLoading
                                            ? null
                                            : _loginAsDepartmentAdmin,
                                        isLoading: _isLoading,
                                        width: double.infinity,
                                        icon: Icons.domain,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: AppTheme.spacingXL),

                            // Help Section
                            AnimationConfiguration.staggeredList(
                              position: 2,
                              child: GlassmorphismContainer(
                                width: double.infinity,
                                padding: const EdgeInsets.all(
                                  AppTheme.spacingLG,
                                ),
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.info_outline,
                                      color: AppTheme.textMuted,
                                      size: 24,
                                    ),
                                    const SizedBox(height: AppTheme.spacingSM),
                                    Text(
                                      'Department Admin Access',
                                      style: AppTheme.bodyText.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: AppTheme.spacingSM),
                                    Text(
                                      'Select a department and the email will be filled automatically. Enter your password to login.',
                                      style: AppTheme.bodyText.copyWith(
                                        color: AppTheme.textMuted,
                                        fontSize: 12,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(height: 40),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
