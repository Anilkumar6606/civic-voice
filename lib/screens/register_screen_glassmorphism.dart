import 'package:flutter/material.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import '../services/auth_service.dart';
import '../utils/theme.dart';
import '../utils/constants.dart';
import '../widgets/glassmorphism_widgets.dart';
import '../widgets/civic_voice_logo.dart';
import 'login_screen_glassmorphism.dart';
import 'admin_registration_screen.dart';

class RegisterScreenGlassmorphism extends StatefulWidget {
  const RegisterScreenGlassmorphism({super.key});

  @override
  State<RegisterScreenGlassmorphism> createState() =>
      _RegisterScreenGlassmorphismState();
}

class _RegisterScreenGlassmorphismState
    extends State<RegisterScreenGlassmorphism> {
  final _formKey = GlobalKey<FormState>();
  final _displayNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _authService = AuthService();

  bool _isLoading = false;
  String _selectedRole = 'user'; // Default to user role

  @override
  void dispose() {
    _displayNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _registerWithEmail() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text;
      final displayName = _displayNameController.text.trim();

      if (_selectedRole == 'admin') {
        // Redirect to admin registration screen for department selection
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => const AdminRegistrationScreen(),
          ),
        );
        return;
      }

      // Use real Supabase authentication for regular users
      final result = await _authService.signUpWithEmail(
        email,
        password,
        displayName: displayName,
      );

      // Give auth state a moment to update
      await Future.delayed(const Duration(milliseconds: 500));

      if (result.session != null || result.user != null) {
        // Registration successful - Show instant success message
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white),
                  const SizedBox(width: 12),
                  Text('Welcome, $displayName! 🎉'),
                ],
              ),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 2),
            ),
          );
          // Small delay for snackbar to show
          await Future.delayed(const Duration(milliseconds: 800));
        }
        // AuthWrapper will automatically redirect to HomeScreenGlassmorphism
        print('✅ Registration successful: $email');
      } else {
        throw Exception(
          'Registration failed. User account was not created properly. Please try again.',
        );
      }
    } catch (e) {
      if (mounted) {
        String errorMessage = e.toString();
        if (errorMessage.contains('already exists')) {
          errorMessage =
              'This email is already registered. Please login instead.';
        } else if (errorMessage.contains('weak password')) {
          errorMessage =
              'Password is too weak. Use uppercase, lowercase, and numbers.';
        } else if (errorMessage.contains('invalid email')) {
          errorMessage = 'Please enter a valid email address.';
        } else if (errorMessage.contains('Unable to connect')) {
          errorMessage =
              'Network error. Please check your internet connection.';
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(child: Text(errorMessage)),
              ],
            ),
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

  String? _validatePassword(String? value) {
    if (value?.isEmpty ?? true) {
      return 'Password is required';
    }
    if (value!.length < 8) {
      return 'Password must be at least 8 characters';
    }
    if (!RegExp(r'^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)').hasMatch(value)) {
      return 'Password must contain uppercase, lowercase, and number';
    }
    return null;
  }

  String? _validatePhone(String? value) {
    if (value?.isEmpty ?? true) {
      return 'Phone number is required';
    }
    if (!RegExp(r'^\+?[\d\s\-\(\)]{10,}$').hasMatch(value!)) {
      return 'Enter a valid phone number';
    }
    return null;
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
                            const SizedBox(height: 40),

                            // Header Section
                            AnimationConfiguration.staggeredList(
                              position: 0,
                              child: Column(
                                children: [
                                  // App Logo with Glassmorphism Effect
                                  GlassmorphismContainer(
                                    width: 80,
                                    height: 80,
                                    borderRadius: AppTheme.radiusLarge,
                                    child: Padding(
                                      padding: const EdgeInsets.all(8.0),
                                      child: AnimatedCivicVoiceLogo(
                                        size: 64,
                                        primaryColor: AppTheme.accentPrimary,
                                        secondaryColor:
                                            AppTheme.primaryGradientStart,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: AppTheme.spacingLG),

                                  // Title
                                  Text(
                                    'Sign Up',
                                    style: AppTheme.headingLarge,
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: AppTheme.spacingSM),

                                  // Subtitle
                                  Text(
                                    'Create a new account to continue',
                                    style: AppTheme.bodyText,
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: AppTheme.spacing2XL),

                            // Registration Form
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
                                      // Display Name Input
                                      GlassmorphismInput(
                                        placeholder: 'Username',
                                        icon: Icons.person_outline,
                                        controller: _displayNameController,
                                        keyboardType: TextInputType.text,
                                        validator: (value) {
                                          if (value?.isEmpty ?? true) {
                                            return 'Username is required';
                                          }
                                          if (value!.length < 3) {
                                            return 'Username must be at least 3 characters';
                                          }
                                          return null;
                                        },
                                      ),

                                      const SizedBox(
                                        height: AppTheme.spacingLG,
                                      ),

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

                                      // Phone Input
                                      GlassmorphismInput(
                                        placeholder: 'Phone Number',
                                        icon: Icons.phone_outlined,
                                        controller: _phoneController,
                                        keyboardType: TextInputType.phone,
                                        validator: _validatePhone,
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
                                        validator: _validatePassword,
                                      ),

                                      const SizedBox(
                                        height: AppTheme.spacingLG,
                                      ),

                                      // Role Selection
                                      Text(
                                        'Account Type',
                                        style: AppTheme.bodyText.copyWith(
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(
                                        height: AppTheme.spacingMD,
                                      ),

                                      GlassmorphismContainer(
                                        width: double.infinity,
                                        padding: const EdgeInsets.all(
                                          AppTheme.spacingMD,
                                        ),
                                        child: Column(
                                          children: [
                                            // User Role Option
                                            GestureDetector(
                                              onTap: () => setState(
                                                () => _selectedRole = 'user',
                                              ),
                                              child: Container(
                                                padding: const EdgeInsets.all(
                                                  AppTheme.spacingMD,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: _selectedRole == 'user'
                                                      ? Colors.white.withValues(
                                                          alpha: 0.2,
                                                        )
                                                      : Colors.transparent,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        AppTheme.radiusMedium,
                                                      ),
                                                  border: Border.all(
                                                    color:
                                                        _selectedRole == 'user'
                                                        ? Colors.white
                                                              .withValues(
                                                                alpha: 0.4,
                                                              )
                                                        : Colors.white
                                                              .withValues(
                                                                alpha: 0.1,
                                                              ),
                                                  ),
                                                ),
                                                child: Row(
                                                  children: [
                                                    Icon(
                                                      _selectedRole == 'user'
                                                          ? Icons
                                                                .radio_button_checked
                                                          : Icons
                                                                .radio_button_unchecked,
                                                      color: Colors.white,
                                                    ),
                                                    const SizedBox(
                                                      width: AppTheme.spacingMD,
                                                    ),
                                                    Expanded(
                                                      child: Column(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        children: [
                                                          Text(
                                                            'Regular User',
                                                            style: AppTheme
                                                                .bodyText
                                                                .copyWith(
                                                                  color: Colors
                                                                      .white,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w600,
                                                                ),
                                                          ),
                                                          Text(
                                                            'Report issues and track progress',
                                                            style: AppTheme
                                                                .bodyText
                                                                .copyWith(
                                                                  color: Colors
                                                                      .white70,
                                                                  fontSize: 12,
                                                                ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),

                                            const SizedBox(
                                              height: AppTheme.spacingMD,
                                            ),

                                            // Admin Role Option
                                            GestureDetector(
                                              onTap: () => setState(
                                                () => _selectedRole = 'admin',
                                              ),
                                              child: Container(
                                                padding: const EdgeInsets.all(
                                                  AppTheme.spacingMD,
                                                ),
                                                decoration: BoxDecoration(
                                                  color:
                                                      _selectedRole == 'admin'
                                                      ? Colors.white.withValues(
                                                          alpha: 0.2,
                                                        )
                                                      : Colors.transparent,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        AppTheme.radiusMedium,
                                                      ),
                                                  border: Border.all(
                                                    color:
                                                        _selectedRole == 'admin'
                                                        ? Colors.white
                                                              .withValues(
                                                                alpha: 0.4,
                                                              )
                                                        : Colors.white
                                                              .withValues(
                                                                alpha: 0.1,
                                                              ),
                                                  ),
                                                ),
                                                child: Row(
                                                  children: [
                                                    Icon(
                                                      _selectedRole == 'admin'
                                                          ? Icons
                                                                .radio_button_checked
                                                          : Icons
                                                                .radio_button_unchecked,
                                                      color: Colors.white,
                                                    ),
                                                    const SizedBox(
                                                      width: AppTheme.spacingMD,
                                                    ),
                                                    Expanded(
                                                      child: Column(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        children: [
                                                          Text(
                                                            'Department Admin',
                                                            style: AppTheme
                                                                .bodyText
                                                                .copyWith(
                                                                  color: Colors
                                                                      .white,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w600,
                                                                ),
                                                          ),
                                                          Text(
                                                            'Manage reports for your department',
                                                            style: AppTheme
                                                                .bodyText
                                                                .copyWith(
                                                                  color: Colors
                                                                      .white70,
                                                                  fontSize: 12,
                                                                ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),

                                      const SizedBox(
                                        height: AppTheme.spacingXL,
                                      ),

                                      // Register Button
                                      GlassmorphismButton(
                                        text: 'REGISTER',
                                        onPressed: _isLoading
                                            ? null
                                            : _registerWithEmail,
                                        isLoading: _isLoading,
                                        width: double.infinity,
                                      ),

                                      const SizedBox(
                                        height: AppTheme.spacingLG,
                                      ),

                                      // Sign In Link
                                      GlassmorphismTextLink(
                                        text:
                                            "Already have an account? Sign In",
                                        onTap: () {
                                          Navigator.pushReplacement(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  const LoginScreenGlassmorphism(),
                                            ),
                                          );
                                        },
                                      ),
                                    ],
                                  ),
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
