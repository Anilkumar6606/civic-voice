import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../utils/theme.dart';
import '../utils/constants.dart';
import '../widgets/glassmorphism_widgets.dart';
import 'super_admin_approval_dashboard.dart';
import 'super_admin_dashboard_screen.dart';
import 'department_portal/department_portal_screen.dart';

class AdminLoginScreenGlassmorphism extends StatefulWidget {
  const AdminLoginScreenGlassmorphism({super.key});

  @override
  State<AdminLoginScreenGlassmorphism> createState() =>
      _AdminLoginScreenGlassmorphismState();
}

class _AdminLoginScreenGlassmorphismState
    extends State<AdminLoginScreenGlassmorphism> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final AuthService _authService = AuthService();

  // Super Admin credentials
  static const String _superAdminEmail = 'admin@gmail.com';
  static const String _superAdminPassword = 'Admin\$6606@';

  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _loginAsAdmin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    // Check super admin credentials first — bypasses Supabase auth check
    if (email == _superAdminEmail && password == _superAdminPassword) {
      // Try Supabase sign-in — session is needed for data queries
      bool sessionEstablished = false;
      try {
        await _authService.signInWithEmail(email, password);
        sessionEstablished = true;
      } catch (_) {
        // Supabase account not found — warn user but allow access
      }

      if (mounted) {
        if (!sessionEstablished) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Warning: Supabase account not found for admin@gmail.com. '
                'Dashboard data will not load until you create this account in Supabase Auth.',
              ),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 6),
            ),
          );
          // Small delay so the snackbar is visible before navigation
          await Future.delayed(const Duration(milliseconds: 500));
        }
      }

      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => Provider<AuthService>(
              create: (_) => _authService,
              child: const SuperAdminDashboardScreen(),
            ),
          ),
        );
      }
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    try {
      if (kDebugMode) {
        print('🔐 Attempting admin login for: $email');
      }

      // Authenticate with Supabase
      await _authService.signInWithEmail(email, password);

      // Check admin role using role system
      final roleInfo = await _authService.getUserRoleInfo();
      final role = roleInfo['role'] as String?;
      final roleData = roleInfo['data'] as Map<String, dynamic>?;

      if (kDebugMode) {
        print('📊 User Role: $role');
      }

      if (role != 'super_admin' && role != 'department_admin') {
        await _authService.signOut();
        throw Exception(
          'Access Denied - You do not have administrator privileges',
        );
      }

      if (mounted) {
        Widget dashboardScreen;

        switch (role) {
          case 'super_admin':
            dashboardScreen = const SuperAdminDashboardScreen();
            break;
          case 'department_admin':
            final initialDepartment = (roleData?['department'] ?? '')
                .toString()
                .trim();
            dashboardScreen = DepartmentPortalScreen(
              initialDepartment: initialDepartment.isEmpty
                  ? null
                  : initialDepartment,
            );
            break;
          default:
            throw Exception('Invalid admin role');
        }

        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => Provider<AuthService>(
              create: (_) => _authService,
              child: dashboardScreen,
            ),
          ),
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Admin login error: $e');
      }

      if (mounted) {
        String errorMessage = e.toString();
        if (errorMessage.contains('Access Denied')) {
          errorMessage = 'Access Denied - Administrator privileges required';
        } else if (errorMessage.contains('invalid-credential') ||
            errorMessage.contains('user-not-found') ||
            errorMessage.contains('wrong-password') ||
            errorMessage.contains('Invalid login credentials')) {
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
                                  // Admin Icon with Glassmorphism Effect
                                  GlassmorphismContainer(
                                    width: 80,
                                    height: 80,
                                    borderRadius: AppTheme.radiusLarge,
                                    child: const Icon(
                                      Icons.admin_panel_settings,
                                      size: 40,
                                      color: AppTheme.accentPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: AppTheme.spacingLG),

                                  // Title
                                  Text(
                                    'Admin Login',
                                    style: AppTheme.headingLarge,
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: AppTheme.spacingSM),

                                  // Subtitle
                                  Text(
                                    'Administrator access required',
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
                                      // Email Input
                                      GlassmorphismInput(
                                        placeholder: 'Admin Email',
                                        icon: Icons.mail_outline,
                                        controller: _emailController,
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
                                        placeholder: 'Admin Password',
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
                                        text: 'LOGIN AS ADMIN',
                                        onPressed: _isLoading
                                            ? null
                                            : _loginAsAdmin,
                                        isLoading: _isLoading,
                                        width: double.infinity,
                                        icon: Icons.admin_panel_settings,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: AppTheme.spacingXL),

                            // Setup Help Section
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
                                      Icons.help_outline,
                                      color: AppTheme.textMuted,
                                      size: 24,
                                    ),
                                    const SizedBox(height: AppTheme.spacingSM),
                                    Text(
                                      'Need admin access?',
                                      style: AppTheme.bodyText.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: AppTheme.spacingSM),
                                    Text(
                                      'Contact your system administrator or use the admin setup tools.',
                                      style: AppTheme.bodyText.copyWith(
                                        color: AppTheme.textMuted,
                                        fontSize: 12,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: AppTheme.spacingMD),

                                    if (kDebugMode)
                                      GlassmorphismButton(
                                        text: 'Apply for Admin Role (Debug)',
                                        onPressed: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  const SuperAdminApprovalDashboard(),
                                            ),
                                          );
                                        },
                                        width: double.infinity,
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
