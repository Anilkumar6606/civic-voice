import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import '../services/auth_service.dart';
import '../utils/theme.dart';
import '../utils/constants.dart';
import '../widgets/glassmorphism_widgets.dart';

class DepartmentRegistrationScreen extends StatefulWidget {
  const DepartmentRegistrationScreen({super.key});

  @override
  State<DepartmentRegistrationScreen> createState() =>
      _DepartmentRegistrationScreenState();
}

class _DepartmentRegistrationScreenState
    extends State<DepartmentRegistrationScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final AuthService _authService = AuthService();

  bool _isLoading = false;
  bool _agreeToTerms = false;
  String? _selectedDepartment;

  final List<String> departments = Department.values
      .map((department) => department.displayName)
      .toList();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _requestDepartmentAccess() async {
    if (!_formKey.currentState!.validate() ||
        _selectedDepartment == null ||
        !_agreeToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please complete all fields and agree to terms'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text;
      final name = _nameController.text.trim();

      if (kDebugMode) {
        print('📝 Department registration attempt');
        print('👤 Name: $name');
        print('📧 Email: $email');
        print('🏢 Department: $_selectedDepartment');
      }

      // Register as department admin
      final success = await _authService.registerDepartmentAdmin(
        email: email,
        password: password,
        name: name,
        department: _selectedDepartment!,
      );

      if (!success) {
        throw Exception('Registration failed');
      }

      if (kDebugMode) {
        print('✅ Department admin request submitted');
      }

      // Sign out after registration
      await _authService.signOut();

      if (mounted) {
        // Show success dialog
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            backgroundColor: Colors.white.withOpacity(0.95),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
            ),
            icon: const Icon(Icons.check_circle, color: Colors.green, size: 48),
            title: const Text('Registration Successful'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: AppTheme.spacingSM),
                Text(
                  'Welcome to $_selectedDepartment\nDepartment Portal!',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.black87, fontSize: 14),
                ),
                const SizedBox(height: AppTheme.spacingSM),
                Container(
                  padding: const EdgeInsets.all(AppTheme.spacingLG),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '✅ You are now active!',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Colors.green,
                        ),
                      ),
                      const SizedBox(height: AppTheme.spacingSM),
                      const Text(
                        '1. Your account is immediately active\n'
                        '2. Go back to Sign In\n'
                        '3. Use "Department Login" to access your dashboard',
                        style: TextStyle(
                          color: Colors.black87,
                          fontSize: 12,
                          height: 1.6,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop(); // Close dialog
                  Navigator.of(context).pop(); // Go back to Sign In
                  Navigator.of(context).pop(); // Pop registration screen
                },
                child: const Text(
                  'Back to Login',
                  style: TextStyle(
                    color: AppTheme.accentPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Department registration error: $e');
      }

      if (mounted) {
        String errorMessage = e.toString();
        if (errorMessage.contains('email-already-in-use')) {
          errorMessage = 'This email is already registered';
        } else if (errorMessage.contains('weak-password')) {
          errorMessage = 'Password is too weak';
        } else if (errorMessage.contains('invalid-email')) {
          errorMessage = 'Invalid email format';
        } else {
          errorMessage = 'Registration failed. Please try again';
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
                                  // Registration Icon with Glassmorphism
                                  GlassmorphismContainer(
                                    width: 80,
                                    height: 80,
                                    borderRadius: AppTheme.radiusLarge,
                                    child: const Icon(
                                      Icons.person_add,
                                      size: 40,
                                      color: AppTheme.accentPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: AppTheme.spacingLG),

                                  // Title
                                  Text(
                                    'Request Department Access',
                                    style: AppTheme.headingLarge,
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: AppTheme.spacingSM),

                                  // Subtitle
                                  Text(
                                    'Join your department\'s admin team',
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
                                      // Full Name Input
                                      GlassmorphismInput(
                                        placeholder: 'Full Name',
                                        icon: Icons.person_outline,
                                        controller: _nameController,
                                        validator: (value) {
                                          if (value?.isEmpty ?? true) {
                                            return 'Full name is required';
                                          }
                                          if (value!.length < 3) {
                                            return 'Name must be at least 3 characters';
                                          }
                                          return null;
                                        },
                                      ),

                                      const SizedBox(
                                        height: AppTheme.spacingLG,
                                      ),

                                      // Email Input
                                      GlassmorphismInput(
                                        placeholder: 'Department Email',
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

                                      // Department Selection
                                      Text(
                                        'Select Department',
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
                                                'Choose your department...',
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
                                            onChanged: (value) {
                                              setState(
                                                () =>
                                                    _selectedDepartment = value,
                                              );
                                            },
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
                                        height: AppTheme.spacingLG,
                                      ),

                                      // Confirm Password Input
                                      GlassmorphismInput(
                                        placeholder: 'Confirm Password',
                                        icon: Icons.lock_outline,
                                        controller: _confirmPasswordController,
                                        isPassword: true,
                                        validator: (value) {
                                          if (value?.isEmpty ?? true) {
                                            return 'Confirm password is required';
                                          }
                                          if (value !=
                                              _passwordController.text) {
                                            return 'Passwords do not match';
                                          }
                                          return null;
                                        },
                                      ),

                                      const SizedBox(
                                        height: AppTheme.spacingLG,
                                      ),

                                      // Terms Checkbox
                                      Row(
                                        children: [
                                          Checkbox(
                                            value: _agreeToTerms,
                                            onChanged: (value) {
                                              setState(
                                                () => _agreeToTerms =
                                                    value ?? false,
                                              );
                                            },
                                            activeColor: AppTheme.accentPrimary,
                                            checkColor: Colors.white,
                                          ),
                                          Expanded(
                                            child: Text(
                                              'I agree to terms and understand that my access requires admin approval',
                                              style: AppTheme.bodyText.copyWith(
                                                fontSize: 12,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),

                                      const SizedBox(
                                        height: AppTheme.spacingXL,
                                      ),

                                      // Submit Button
                                      GlassmorphismButton(
                                        text: 'REQUEST DEPARTMENT ACCESS',
                                        onPressed: _isLoading
                                            ? null
                                            : _requestDepartmentAccess,
                                        isLoading: _isLoading,
                                        width: double.infinity,
                                        icon: Icons.check_circle_outline,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: AppTheme.spacingXL),

                            // Info Section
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
                                      'Admin Approval Required',
                                      style: AppTheme.bodyText.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: AppTheme.spacingSM),
                                    Text(
                                      'Your request will be reviewed and you\'ll be notified once approved.',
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
