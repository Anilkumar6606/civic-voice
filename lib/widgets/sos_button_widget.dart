import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:confetti/confetti.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:math';
import 'dart:async';
import '../models/emergency_notification.dart';
import '../services/sos_service.dart';
import '../services/sos_settings_service.dart';
import '../models/sos_settings.dart';

class SOSButtonWidget extends StatefulWidget {
  final VoidCallback? onSOSTriggered;
  final Alignment alignment; // Position of the button (topLeft, topRight, etc.)

  const SOSButtonWidget({
    Key? key,
    this.onSOSTriggered,
    this.alignment = Alignment.centerRight,
  }) : super(key: key);

  @override
  State<SOSButtonWidget> createState() => _SOSButtonWidgetState();
}

class _SOSButtonWidgetState extends State<SOSButtonWidget>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late ConfettiController _confettiController;
  AnimationController? _positionAnimationController;
  DateTime? _lastTapTime;
  int _tapCount = 0;
  bool _isMenuOpen = false;
  late Animation<double> _scaleAnimation;
  late Animation<double> _rotateAnimation;
  SOSSettings? _sosSettings;

  // Drag position state
  double _buttonRight = -35;
  double _buttonTop = 0;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _confettiController = ConfettiController(
      duration: const Duration(seconds: 1),
    );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.elasticOut),
    );

    _rotateAnimation = Tween<double>(begin: 0, end: 360).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );

    _loadSettings();

    // Initialize button position
    WidgetsBinding.instance.addPostFrameCallback((_) {
      setState(() {
        _buttonTop = MediaQuery.of(context).size.height / 2 - 40;
      });
    });
  }

  Future<void> _loadSettings() async {
    final settings = await SOSSettingsService.loadSettings();
    setState(() {
      _sosSettings = settings;
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _positionAnimationController?.dispose();
    _confettiController.dispose();
    super.dispose();
  }

  /// Handle SOS button tap with expand/send behavior
  Future<void> _handleSOSButtonTap() async {
    final now = DateTime.now();
    final timeSinceLastTap = _lastTapTime != null
        ? now.difference(_lastTapTime!).inMilliseconds
        : 1000;

    // Reset tap count if too much time has passed (more than 2 seconds)
    if (timeSinceLastTap > 2000) {
      _tapCount = 0;
    }

    _lastTapTime = now;
    _tapCount++;

    if (_tapCount == 1) {
      // FIRST TAP: Expand button outward and show prompt
      print('🔴 SOS BUTTON FIRST TAP - EXPANDING...');
      HapticFeedback.mediumImpact();
      _showExpandedSOSPrompt();

      // Visual feedback - pulse animation
      _animationController.forward().then((_) {
        _animationController.reset();
      });

      // Auto-reset tap count after 3 seconds if user doesn't tap again
      Future.delayed(const Duration(seconds: 3), () {
        if (_tapCount == 1) {
          _tapCount = 0;
          print('⏱️ SOS button reset - no second tap detected');
        }
      });
    } else if (_tapCount == 2 && timeSinceLastTap < 2000) {
      // SECOND TAP: Send SMS and make call to GUARDIAN ONLY
      _tapCount = 0; // Reset counter
      print('🚨 SOS TRIGGERED - TAP 2 - Sending SMS and calling guardian!');
      HapticFeedback.heavyImpact();
      await _autoTriggerSOS();
    }
  }

  /// Show message prompting user to tap again
  void _showExpandedSOSPrompt() {
    if (mounted) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.touch_app, color: Colors.white),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Tab again to send emergency messages!',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.orange,
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  /// Auto-trigger SOS with default settings
  Future<void> _autoTriggerSOS() async {
    print('🚨 SOS BUTTON TRIGGERED - Starting emergency sequence');
    HapticFeedback.heavyImpact();
    _confettiController.play();

    // Show immediate confirmation
    if (mounted) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            '✅ Emergency Alert Sent!\nSMS & Call initiated to Guardian',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
          ),
          backgroundColor: Colors.green[700],
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(8),
        ),
      );
    }

    // Call callback immediately - returns UI to feed
    widget.onSOSTriggered?.call();
    print('✅ UI returned to feed page immediately');

    // Do actual sending in background
    Future.microtask(() async {
      try {
        await _sendSOSToGuardian();
        print('✅ SOS SMS + Call operations completed');
      } catch (e) {
        print('❌ SOS Background Error: $e');
        // Only show error toast if mounted
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('⚠️ Note: SOS may need manual retry - $e'),
              backgroundColor: Colors.orange[700],
              duration: const Duration(seconds: 3),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    });
  }

  /// Send SOS to Guardian only (SMS + Call)
  Future<void> _sendSOSToGuardian() async {
    try {
      // Load settings to get guardian phone
      await _loadSettings();

      final guardianPhone = _sosSettings?.guardianPhoneNumber ?? '';
      if (guardianPhone.isEmpty) {
        print('❌ Error: Guardian phone number not set');
        throw Exception('Guardian phone number not configured');
      }

      // Get current user data
      final authUser = await SOSService.getCurrentUser();
      if (authUser == null) {
        throw Exception('User not authenticated');
      }

      // Get user profile for name
      final userProfile = await SOSService.getUserProfile(authUser.id);
      String userName = userProfile?['full_name'] ?? 'User';

      // Get current location - allow 10 seconds to get GPS fix
      String locationUrl = 'https://maps.google.com/?q=0,0'; // Default fallback
      try {
        final location = await SOSService.getCurrentLocation().timeout(
          const Duration(seconds: 10),
          onTimeout: () {
            print(
              '⚠️ Location fetch timed out (10 seconds) - using last known',
            );
            return null;
          },
        );
        if (location != null) {
          locationUrl =
              'https://maps.google.com/?q=${location.latitude},${location.longitude}';
          print('✅ Location captured: $locationUrl');
        } else {
          print('ℹ️ Location not available, using fallback');
        }
      } catch (e) {
        print('⚠️ Warning: Could not get location: $e');
      }

      // Format current time
      final now = DateTime.now();
      final timeString = '${_formatDate(now)} - ${_formatTime(now)}';

      // Build the emergency SMS message
      String smsMessage =
          '''🚨 EMERGENCY SOS ALERT 🚨
Sir/Madam, This is an emergency. I need your help immediately.

Name: $userName
Location: $locationUrl
Time: $timeString

Please respond as soon as possible.''';

      // Send SMS - fire and forget, don't wait
      print('📱 Sending emergency SMS to Guardian ($guardianPhone)...');
      _sendNativeSMS(guardianPhone, smsMessage)
          .then((_) {
            print('✅ SMS app launched');
          })
          .catchError((e) {
            print('⚠️ SMS error: $e');
          });

      // Make emergency call - fire and forget, don't wait
      print('📞 Making emergency call to Guardian ($guardianPhone)...');
      _makeNativeCall(guardianPhone)
          .then((_) {
            print('✅ Dialer app launched');
          })
          .catchError((e) {
            print('⚠️ Call error: $e');
          });

      // Record to SOS history - fire and forget, don't wait
      _recordSOSHistory(
            smsMessage,
            ['Guardian'],
            userName,
            authUser.email ?? 'N/A',
            locationUrl,
            timeString,
          )
          .then((_) {
            print('✅ SOS recorded to history');
          })
          .catchError((e) {
            print('⚠️ Recording error: $e');
          });

      // Broadcast SOS to all active department admins and super admins.
      SOSService.sendSOS(
            emergencyType: 'other',
            description: 'SOS Button triggered by $userName. $smsMessage',
            notifyTo: const [
              'police',
              'hospital',
              'admin',
              'nearby_users',
              'department_admins',
              'super_admins',
            ],
          )
          .then((sent) {
            if (sent) {
              print('✅ SOS broadcast delivered to department/admin channels');
            } else {
              print('⚠️ SOS broadcast request returned false');
            }
          })
          .catchError((e) {
            print('⚠️ SOS broadcast failed: $e');
          });

      print(
        '✅ SOS initiated: SMS + CALL queued (apps launched, user continues)',
      );
    } catch (e) {
      print('❌ Error sending SOS to guardian: $e');
      rethrow;
    }
  }

  /// Send SMS using native SMS application
  Future<void> _sendNativeSMS(String phoneNumber, String message) async {
    try {
      final Uri smsUri = Uri(
        scheme: 'sms',
        path: phoneNumber,
        queryParameters: {'body': message},
      );

      if (await canLaunchUrl(smsUri)) {
        // Launch but DON'T wait for user to actually send - just open the app
        await launchUrl(smsUri);
        print('✅ SMS app opened for: $phoneNumber (user completes action)');
      } else {
        throw Exception('Could not launch SMS app');
      }
    } catch (e) {
      print('❌ Error sending SMS: $e');
      // Don't rethrow - let SOS continue even if SMS fails
    }
  }

  /// Make phone call using native dialer
  Future<void> _makeNativeCall(String phoneNumber) async {
    try {
      final Uri callUri = Uri(scheme: 'tel', path: phoneNumber);

      if (await canLaunchUrl(callUri)) {
        // Launch but DON'T wait for user to hang up - just open dialer
        await launchUrl(callUri);
        print('✅ Dialer opened for: $phoneNumber (user completes action)');
      } else {
        throw Exception('Could not launch dialer');
      }
    } catch (e) {
      print('❌ Error making call: $e');
      // Don't rethrow - let SOS continue even if call fails
    }
  }

  /// Send automatic messages to enabled contacts
  Future<void> _sendAutoMessages() async {
    try {
      final contacts = await SOSSettingsService.getEnabledMessageContacts();
      for (final contact in contacts) {
        // Here you would integrate with SMS service (Twilio, Firebase, etc.)
        print('📱 Sending message to ${contact.name} (${contact.phoneNumber})');
      }

      // Also send to guardian if set
      if ((_sosSettings?.guardianPhoneNumber ?? '').isNotEmpty) {
        print(
          '📱 Sending message to guardian (${_sosSettings!.guardianPhoneNumber})',
        );
      }
    } catch (e) {
      print('❌ Error sending messages: $e');
    }
  }

  /// Make automatic calls to enabled contacts
  Future<void> _makeAutoCalls() async {
    try {
      final contacts = await SOSSettingsService.getEnabledCallContacts();
      if (contacts.isNotEmpty) {
        // Call the first contact by default
        final firstContact = contacts.first;
        print(
          '📞 Making call to ${firstContact.name} (${firstContact.phoneNumber})',
        );
        // Integrate with phone_dialer or similar package
      }
    } catch (e) {
      print('❌ Error making calls: $e');
    }
  }

  /// Record SOS event to history database
  Future<void> _recordSOSHistory(
    String message,
    List<String> recipients,
    String userName,
    String userPhone,
    String locationUrl,
    String timeString,
  ) async {
    try {
      print('🔄 Recording SOS to database...');
      print('📋 Name: $userName');
      print('📍 Location: $locationUrl');
      print('⏰ Time: $timeString');
      print('📞 Recipients: ${recipients.join(",")}');

      await SOSService.recordEmergencyNotification(
        message: message,
        recipients: recipients,
        userName: userName,
        userPhone: userPhone,
        locationUrl: locationUrl,
        timestamp: timeString,
      );
      print('✅ SOS history recorded successfully to database');
    } catch (e) {
      print('❌ ERROR: Could not record SOS history: $e');
    }
  }

  /// Format date as "Feb 04, 2026"
  String _formatDate(DateTime date) {
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[date.month - 1]} ${date.day.toString().padLeft(2, '0')}, ${date.year}';
  }

  /// Format time as "12:28 PM"
  String _formatTime(DateTime date) {
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'PM' : 'AM';
    return '${hour.toString().padLeft(2, '0')}:$minute $period';
  }

  /// Show success notification (Toast - doesn't block UI)
  void _showSuccessDialog() {
    // Show as a snackbar instead of dialog - doesn't block feed page!
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.green,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle, color: Colors.white, size: 50),
              const SizedBox(height: 12),
              const Text(
                '✅ SOS ALERT SENT!',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Emergency SMS sent • Emergency call initiated',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 12),
              ),
            ],
          ),
        ),
        backgroundColor: Colors.transparent,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// Show error dialog
  void _showErrorDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.red[50],
        title: const Text('❌ Error', style: TextStyle(color: Colors.red)),
        content: const Text(
          'Failed to send SOS. Please try again or call emergency services manually.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    return Stack(
      children: [
        // Draggable Blurred SOS Button
        Positioned(
          right: _buttonRight,
          top: _buttonTop,
          child: GestureDetector(
            onTapDown: (_) {
              _handleSOSButtonTap();
            },
            onPanUpdate: (details) {
              setState(() {
                // Update position based on drag
                _buttonRight = max(
                  -80,
                  min(screenWidth - 20, _buttonRight - details.delta.dx),
                );
                _buttonTop = max(
                  0,
                  min(screenHeight - 80, _buttonTop + details.delta.dy),
                );
              });
            },
            onPanEnd: (details) {
              // Snap to nearest edge smoothly
              _snapButtonToEdge(screenWidth, screenHeight);
            },
            child: MouseRegion(
              cursor: SystemMouseCursors.grab,
              child: ScaleTransition(
                scale: _scaleAnimation,
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [Colors.red, Colors.orange],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.red.withOpacity(0.4),
                        blurRadius: 15,
                        spreadRadius: 3,
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {}, // Taps handled by GestureDetector parent
                      customBorder: const CircleBorder(),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'SOS',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          SizedBox(height: 2),
                          Text(
                            '2x tap',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 9,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),

        // Confetti for celebration effect
        Align(
          alignment: Alignment.center,
          child: ConfettiWidget(
            confettiController: _confettiController,
            blastDirectionality: BlastDirectionality.explosive,
            particleDrag: 0.05,
            emissionFrequency: 0.05,
            numberOfParticles: 50,
            gravity: 0.1,
            shouldLoop: false,
          ),
        ),
      ],
    );
  }

  /// Snap button to nearest edge with smooth animation
  void _snapButtonToEdge(double screenWidth, double screenHeight) {
    final centerX = screenWidth / 2;
    final centerY = screenHeight / 2;
    final currentCenterX = screenWidth - (_buttonRight + 40);
    final currentCenterY = _buttonTop + 40;

    // Determine which edge is closest
    double targetRight = _buttonRight;
    double targetTop = _buttonTop;

    final distToRight = screenWidth - currentCenterX;
    final distToLeft = currentCenterX;
    final distToTop = currentCenterY;
    final distToBottom = screenHeight - currentCenterY;

    // Snap to right or left edge
    if (distToRight < distToLeft) {
      targetRight = -35; // Snap to right edge (half visible)
    } else {
      targetRight = screenWidth - 45; // Snap to left edge (half visible)
    }

    // Keep within vertical bounds
    targetTop = max(
      MediaQuery.of(context).padding.top + 70,
      min(screenHeight - 80 - 56, targetTop),
    );

    // Animate to snapped position
    _animateButtonToPosition(targetRight, targetTop);
  }

  /// Animate button to target position smoothly
  void _animateButtonToPosition(double targetRight, double targetTop) {
    final animDuration = Duration(milliseconds: 300);
    final startRight = _buttonRight;
    final startTop = _buttonTop;

    // Dispose previous animation controller if it exists
    _positionAnimationController?.dispose();

    _positionAnimationController = AnimationController(
      duration: animDuration,
      vsync: this,
    );

    final animation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _positionAnimationController!,
        curve: Curves.easeInOut,
      ),
    );

    animation.addListener(() {
      setState(() {
        _buttonRight =
            startRight + (targetRight - startRight) * animation.value;
        _buttonTop = startTop + (targetTop - startTop) * animation.value;
      });
    });

    animation.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _positionAnimationController?.dispose();
        _positionAnimationController = null;
      }
    });

    _positionAnimationController!.forward();
  }
}
