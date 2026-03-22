import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:math' as math;
import '../utils/theme.dart';
import '../utils/constants.dart';
import 'ai_report_creation_screen.dart';
import 'all_reports_feed_screen.dart';
import 'maps_screen.dart';
import 'profile_screen.dart';
import 'notifications_screen.dart';
import 'chatbot_screen.dart';
import 'emergency_notifications_screen.dart';
import '../widgets/geo_fence_alert_widget.dart';
import '../widgets/sos_button_widget.dart';

class HomeScreenGlassmorphism extends StatefulWidget {
  const HomeScreenGlassmorphism({super.key});

  @override
  State<HomeScreenGlassmorphism> createState() =>
      _HomeScreenGlassmorphismState();
}

class _HomeScreenGlassmorphismState extends State<HomeScreenGlassmorphism>
    with TickerProviderStateMixin {
  int _currentIndex = 0;

  late AnimationController _backgroundController;
  late AnimationController _pulseController;
  late AnimationController _rotationController;
  late AnimationController _floatingController;

  late Animation<double> _pulseAnimation;
  late Animation<double> _rotationAnimation;
  late Animation<double> _floatingAnimation;

  final List<Widget> _screens = [
    const AllReportsFeedScreen(),
    const MapsScreen(),
    const AIReportCreationScreen(),
    const NotificationsScreen(),
    const ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();

    // Background animation controller
    _backgroundController = AnimationController(
      duration: const Duration(seconds: 20),
      vsync: this,
    )..repeat();

    // Pulse animation for floating elements
    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    // Rotation animation for background elements
    _rotationController = AnimationController(
      duration: const Duration(seconds: 30),
      vsync: this,
    )..repeat();

    // Floating animation
    _floatingController = AnimationController(
      duration: const Duration(seconds: 3),
      vsync: this,
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.8, end: 1.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _rotationAnimation = Tween<double>(
      begin: 0.0,
      end: 2 * math.pi,
    ).animate(_rotationController);

    _floatingAnimation = Tween<double>(begin: -10.0, end: 10.0).animate(
      CurvedAnimation(parent: _floatingController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _backgroundController.dispose();
    _pulseController.dispose();
    _rotationController.dispose();
    _floatingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          // Animated Background
          _buildAnimatedBackground(),

          // Main Content
          IndexedStack(index: _currentIndex, children: _screens),

          // Geo-fence safety alerts moved to SOS screen (removed from here)
          // Previously: Positioned(
          //   top: MediaQuery.of(context).padding.top + 8,
          //   left: 16,
          //   child: const GeoFenceAlertWidget(),
          // ),

          // Floating Create Report Button (only on Feed page)
          if (_currentIndex == 0) _buildFloatingCreateButton(),

          // Chatbot floating button positioned on the left
          _buildChatbotFloatingButton(),

          // SOS Button at the right edge (half-circle)
          SOSButtonWidget(
            alignment: Alignment.centerRight,
            onSOSTriggered: () {
              // SOS sent - do nothing, let the toast from the button show
              print('✅ SOS triggered - user returned to feed');
            },
          ),
        ],
      ),
      bottomNavigationBar: _buildGlassmorphismBottomNav(),
    );
  }

  Widget _buildAnimatedBackground() {
    return Positioned.fill(
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFE8F4F8), // Light cyan
              Color(0xFFF0F8FB), // Lighter blue-white
              Color(0xFFE3F2FD), // Light blue
            ],
            stops: [0.0, 0.5, 1.0],
          ),
        ),
      ),
    );
  }

  Widget _buildGlassmorphismBottomNav() {
    return Container(
      margin: const EdgeInsets.all(AppTheme.spacingLG),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        border: Border.all(color: Colors.grey.shade300, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 2,
            spreadRadius: 0,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        child: Container(
          height: 70,
          color: Colors.white,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildNavItem(Icons.home, 'Feed', 0),
              _buildNavItem(Icons.map, 'Map', 1),
              _buildNavItem(Icons.add_circle, 'Report', 2, isCenter: true),
              _buildNavItem(Icons.notifications, 'Alerts', 3),
              _buildNavItem(Icons.person, 'Profile', 4),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
    IconData icon,
    String label,
    int index, {
    bool isCenter = false,
  }) {
    final isSelected = _currentIndex == index;

    return AnimatedBuilder(
      animation: _floatingAnimation,
      builder: (context, child) {
        return GestureDetector(
          onTap: () {
            setState(() {
              _currentIndex = index;
            });

            // Add haptic feedback
            HapticFeedback.selectionClick();
          },
          child: AnimatedContainer(
            duration: AppConstants.fastAnimation,
            curve: Curves.easeInOut,
            transform: Matrix4.identity()
              ..translate(0.0, isSelected ? _floatingAnimation.value : 0.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: AppConstants.fastAnimation,
                  padding: EdgeInsets.all(isCenter ? 8 : 6),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppTheme.accentPrimary.withValues(alpha: 0.2)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(isCenter ? 16 : 12),
                    border: isSelected && isCenter
                        ? Border.all(
                            color: AppTheme.accentPrimary.withValues(
                              alpha: 0.5,
                            ),
                            width: 1,
                          )
                        : null,
                  ),
                  child: AnimatedBuilder(
                    animation: _pulseAnimation,
                    builder: (context, child) {
                      return Transform.scale(
                        scale: isSelected
                            ? _pulseAnimation.value * 0.1 + 0.9
                            : 1.0,
                        child: Icon(
                          icon,
                          color: isSelected
                              ? AppTheme.accentPrimary
                              : AppTheme.textMuted,
                          size: isCenter ? 28 : 24,
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 2),
                AnimatedDefaultTextStyle(
                  duration: AppConstants.fastAnimation,
                  style: AppTheme.bodyText.copyWith(
                    fontSize: 10,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    color: isSelected
                        ? AppTheme.accentPrimary
                        : AppTheme.textMuted,
                  ),
                  child: Text(label),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFloatingCreateButton() {
    return Positioned(
      bottom: 100,
      right: 20,
      child: AnimatedBuilder(
        animation: _floatingAnimation,
        builder: (context, child) {
          return Transform.translate(
            offset: Offset(0, _floatingAnimation.value),
            child: AnimatedBuilder(
              animation: _pulseAnimation,
              builder: (context, child) {
                return Transform.scale(
                  scale: _pulseAnimation.value * 0.1 + 0.9,
                  child: GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AIReportCreationScreen(),
                        ),
                      );
                    },
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        gradient: AppTheme.primaryButtonGradient,
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.accentPrimary.withValues(
                              alpha: 0.4,
                            ),
                            blurRadius: 20,
                            spreadRadius: 0,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.add,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildChatbotFloatingButton() {
    return Positioned(
      bottom: 120, // Higher position to avoid conflicts
      left: 20, // Position on the left side
      child: AnimatedBuilder(
        animation: _floatingAnimation,
        builder: (context, child) {
          return Transform.translate(
            offset: Offset(0, _floatingAnimation.value),
            child: AnimatedBuilder(
              animation: _pulseAnimation,
              builder: (context, child) {
                return Transform.scale(
                  scale: _pulseAnimation.value * 0.1 + 0.9,
                  child: Material(
                    elevation: 8,
                    borderRadius: BorderRadius.circular(30),
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(30),
                      onTap: () {
                        // Add haptic feedback
                        HapticFeedback.lightImpact();
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const ChatbotScreen(),
                          ),
                        );
                      },
                      child: Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.blue.shade600,
                              Colors.blue.shade700,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(32),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.blue.shade600.withOpacity(0.4),
                              spreadRadius: 0,
                              blurRadius: 15,
                              offset: const Offset(0, 6),
                            ),
                            BoxShadow(
                              color: Colors.blue.shade400.withOpacity(0.2),
                              spreadRadius: 0,
                              blurRadius: 30,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.chat_bubble_outline,
                          color: Colors.white,
                          size: 30,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

// Enhanced Feed Tab with modern UI
// This class is no longer used - AllReportsFeedScreen is used instead
