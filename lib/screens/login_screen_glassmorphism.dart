import 'package:flutter/material.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import '../services/auth_service.dart';
import '../utils/theme.dart';
import '../utils/constants.dart';
import '../utils/network_helper.dart';
import '../widgets/glassmorphism_widgets.dart';
import '../widgets/civic_voice_logo.dart';
import 'register_screen_glassmorphism.dart';
import 'admin_login_screen_glassmorphism.dart';
import 'admin_registration_screen.dart';
import 'department_login_screen.dart';
import 'department_registration_screen.dart';

class LoginScreenGlassmorphism extends StatefulWidget {
  const LoginScreenGlassmorphism({super.key});

  @override
  State<LoginScreenGlassmorphism> createState() =>
      _LoginScreenGlassmorphismState();
}

class _LoginScreenGlassmorphismState extends State<LoginScreenGlassmorphism> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _authService = AuthService();

  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signInWithEmail() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text;

      // Smart network connectivity check - prioritize Supabase connectivity
      print('🔍 Running smart connectivity check...');
      final canConnect = await NetworkHelper.canConnectToSupabase(
        'https://riwqqsfbtsagorhuqtos.supabase.co',
      );

      if (!canConnect) {
        throw Exception(
          'Unable to connect to the authentication server. Please check your internet connection and try again.',
        );
      }

      print('🔐 Attempting login for: $email');

      // Use real Supabase authentication
      final result = await _authService.signInWithEmail(email, password);

      // Don't manually navigate - let AuthWrapper handle it automatically
      // The auth state stream will trigger and AuthWrapper will handle routing
      if (result.session != null) {
        // Login successful - AuthWrapper will handle navigation
        print('✅ Login successful, AuthWrapper will handle navigation');

        // Show success message
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Welcome back, ${result.user?.email ?? 'User'}!'),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 2),
            ),
          );
        }
      } else {
        throw Exception('Login failed: No session created. Please try again.');
      }
    } catch (e) {
      print('❌ Login error: $e');

      if (mounted) {
        String errorMessage = _authService.handleAuthException(e);

        // Show user-friendly error message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(child: Text(errorMessage)),
              ],
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
            action: SnackBarAction(
              label: 'Retry',
              textColor: Colors.white,
              onPressed: () {
                // Clear the error and allow retry
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
              },
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _showForgotPasswordDialog() async {
    final TextEditingController emailController = TextEditingController();

    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.white.withOpacity(0.95),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
          ),
          title: Row(
            children: [
              Icon(Icons.lock_reset, color: AppTheme.primaryColor),
              const SizedBox(width: 8),
              const Text('Reset Password'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter your email address and we\'ll send you a link to reset your password.',
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: 'Email Address',
                  prefixIcon: const Icon(Icons.email),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                  ),
                ),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                ),
              ),
              child: const Text('Send Reset Link'),
              onPressed: () async {
                final email = emailController.text.trim();
                if (email.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Please enter your email address'),
                      backgroundColor: Colors.orange,
                    ),
                  );
                  return;
                }

                try {
                  await _authService.resetPassword(email);
                  Navigator.of(context).pop();

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Row(
                        children: [
                          const Icon(Icons.check_circle, color: Colors.white),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text('Password reset link sent to $email'),
                          ),
                        ],
                      ),
                      backgroundColor: Colors.green,
                      duration: const Duration(seconds: 4),
                    ),
                  );
                } catch (e) {
                  Navigator.of(context).pop();

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Row(
                        children: [
                          const Icon(Icons.error_outline, color: Colors.white),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Failed to send reset link: ${_authService.handleAuthException(e)}',
                            ),
                          ),
                        ],
                      ),
                      backgroundColor: Colors.red,
                      duration: const Duration(seconds: 4),
                    ),
                  );
                }
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _showClearSessionDialog() async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.white.withOpacity(0.95),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
          ),
          title: Row(
            children: [
              Icon(Icons.cleaning_services, color: AppTheme.primaryColor),
              const SizedBox(width: 8),
              const Text('Clear Session Data'),
            ],
          ),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'This will clear all stored session data and may help resolve login issues.',
                style: TextStyle(fontSize: 14),
              ),
              SizedBox(height: 12),
              Text(
                'You will need to log in again after this action.',
                style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                ),
              ),
              child: const Text('Clear Data'),
              onPressed: () async {
                try {
                  await _authService.clearAllSessionData();
                  Navigator.of(context).pop();

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Row(
                        children: [
                          Icon(Icons.check_circle, color: Colors.white),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text('Session data cleared successfully'),
                          ),
                        ],
                      ),
                      backgroundColor: Colors.green,
                      duration: Duration(seconds: 3),
                    ),
                  );
                } catch (e) {
                  Navigator.of(context).pop();

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Row(
                        children: [
                          const Icon(Icons.error_outline, color: Colors.white),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Failed to clear session data: ${e.toString()}',
                            ),
                          ),
                        ],
                      ),
                      backgroundColor: Colors.red,
                      duration: const Duration(seconds: 4),
                    ),
                  );
                }
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return GlassmorphismBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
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
                            const SizedBox(height: 60),

                            // Header Section
                            AnimationConfiguration.staggeredList(
                              position: 0,
                              child: Column(
                                children: [
                                  // App Logo with Glassmorphism Effect
                                  GlassmorphismContainer(
                                    width: 120,
                                    height: 120,
                                    borderRadius: AppTheme.radiusLarge,
                                    child: const Padding(
                                      padding: EdgeInsets.all(8.0),
                                      child: AnimatedCivicVoiceLogo(
                                        size: 100,
                                        primaryColor: AppTheme.accentPrimary,
                                        secondaryColor:
                                            AppTheme.primaryGradientStart,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: AppTheme.spacingLG),

                                  // Title
                                  Text(
                                    'Sign In',
                                    style: AppTheme.headingLarge,
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: AppTheme.spacingSM),

                                  // Subtitle
                                  Text(
                                    'Login with your registered email to continue',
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
                                        placeholder: 'Email Address',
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
                                        placeholder: 'Password',
                                        icon: Icons.lock_outline,
                                        controller: _passwordController,
                                        isPassword: true,
                                        validator: (value) {
                                          if (value?.isEmpty ?? true) {
                                            return 'Password is required';
                                          }
                                          if (value!.length < 6) {
                                            return 'Password must be at least 6 characters';
                                          }
                                          return null;
                                        },
                                      ),

                                      const SizedBox(
                                        height: AppTheme.spacingXL,
                                      ),

                                      // Login Button
                                      GlassmorphismButton(
                                        text: 'LOGIN',
                                        onPressed: _isLoading
                                            ? null
                                            : _signInWithEmail,
                                        isLoading: _isLoading,
                                        width: double.infinity,
                                      ),

                                      const SizedBox(
                                        height: AppTheme.spacingMD,
                                      ),

                                      // Forgot Password Link
                                      GlassmorphismTextLink(
                                        text: "Forgot your password?",
                                        onTap: _isLoading
                                            ? null
                                            : _showForgotPasswordDialog,
                                      ),

                                      const SizedBox(
                                        height: AppTheme.spacingLG,
                                      ),

                                      // Sign Up Link
                                      GlassmorphismTextLink(
                                        text: "Don't have an account? Sign Up",
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  const RegisterScreenGlassmorphism(),
                                            ),
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: AppTheme.spacing2XL),

                            // Department Admin Section
                            AnimationConfiguration.staggeredList(
                              position: 2,
                              child: GlassmorphismContainer(
                                width: double.infinity,
                                padding: const EdgeInsets.all(
                                  AppTheme.spacingLG,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.domain,
                                          color: AppTheme.accentPrimary,
                                          size: 20,
                                        ),
                                        const SizedBox(
                                          width: AppTheme.spacingSM,
                                        ),
                                        Text(
                                          'Department Portal',
                                          style: AppTheme.bodyText.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: AppTheme.spacingMD),

                                    GlassmorphismButton(
                                      text: 'Department Login',
                                      icon: Icons.domain,
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                const DepartmentLoginScreen(),
                                          ),
                                        );
                                      },
                                      width: double.infinity,
                                    ),

                                    const SizedBox(height: AppTheme.spacingMD),

                                    GlassmorphismButton(
                                      text: 'Request Department Access',
                                      icon: Icons.person_add,
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                const DepartmentRegistrationScreen(),
                                          ),
                                        );
                                      },
                                      width: double.infinity,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: AppTheme.spacingLG),

                            // Admin Access Section
                            AnimationConfiguration.staggeredList(
                              position: 3,
                              child: GlassmorphismContainer(
                                width: double.infinity,
                                padding: const EdgeInsets.all(
                                  AppTheme.spacingLG,
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      'Administrator Access',
                                      style: AppTheme.bodyText.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: AppTheme.spacingMD),

                                    GlassmorphismButton(
                                      text: 'Admin Login',
                                      icon: Icons.admin_panel_settings,
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                const AdminLoginScreenGlassmorphism(),
                                          ),
                                        );
                                      },
                                      width: double.infinity,
                                    ),

                                    const SizedBox(height: AppTheme.spacingMD),

                                    GlassmorphismButton(
                                      text: 'Apply for Admin Role',
                                      icon: Icons.person_add,
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                const AdminRegistrationScreen(),
                                          ),
                                        );
                                      },
                                      width: double.infinity,
                                    ),

                                    const SizedBox(height: AppTheme.spacingMD),

                                    // Troubleshooting option
                                    GlassmorphismTextLink(
                                      text:
                                          "Having login issues? Clear session data",
                                      onTap: _showClearSessionDialog,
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
