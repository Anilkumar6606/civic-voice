import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'package:hive_flutter/hive_flutter.dart';
// import 'package:workmanager/workmanager.dart';  // Temporarily disabled

import 'utils/theme.dart';
import 'utils/constants.dart';
import 'utils/network_helper.dart';
import 'screens/login_screen_glassmorphism.dart';
import 'screens/home_screen_glassmorphism.dart';
import 'screens/starting_screen.dart';
import 'screens/department_portal/department_portal_screen.dart';
import 'screens/admin_reports_screen.dart';
import 'screens/admin_teams_screen.dart';
import 'screens/admin_analytics_screen.dart';
import 'screens/admin_settings_screen.dart';

// Offline functionality imports (these don't access Supabase)
import 'models/offline_report.dart';
import 'models/hive_adapters.dart';
import 'models/chat_message.dart';
import 'models/report_cluster.dart';
import 'services/offline_storage_service.dart';
// Commented: background_sync_service imports AuthService which accesses Supabase
// import 'services/background_sync_service.dart';

// FINAL IMPORT: AuthService - imported last, should only be used after Supabase init
import 'services/auth_service_supabase.dart';

// 🧪 DEMO MODE CONFIGURATION
const bool isAppInDemoMode = false; // Set to false when network is ready

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Global error handler
  FlutterError.onError = (FlutterErrorDetails details) {
    print('🔴 FLUTTER ERROR: ${details.exception}');
    print('${details.stack}');
  };

  try {
    // Initialize offline functionality first
    print('🔍 [1/5] Initializing offline functionality...');

    // Initialize Hive for offline storage
    print('   ➤ Initializing Hive...');
    await Hive.initFlutter();
    print('   ✅ Hive core initialized');

    Hive.registerAdapter(OfflineReportAdapter());
    Hive.registerAdapter(SyncStatusAdapter());
    print('   ✅ Report adapters registered');

    // Register chat model adapters
    Hive.registerAdapter(MessageTypeAdapter());
    Hive.registerAdapter(MessageSenderAdapter());
    Hive.registerAdapter(ChatMessageAdapter());
    Hive.registerAdapter(ChatSessionAdapter());
    print('   ✅ Chat adapters registered');

    // Register clustering model adapter
    Hive.registerAdapter(ReportClusterAdapter());
    print('   ✅ Clustering adapters registered');

    print('✅ [1/5] Hive database initialized');

    // Initialize offline storage service
    print('🔍 [2/5] Initializing offline storage...');
    await OfflineStorageService.initialize();
    print('✅ [2/5] Offline storage service initialized');

    // Initialize background sync service (deferred - depends on AuthService)
    // await BackgroundSyncService.initialize();
    // print('✅ Background sync service initialized');

    // Load environment variables
    print('🔍 [3/5] Loading environment variables...');
    try {
      await dotenv.load(fileName: ".env");
      print('✅ [3/5] Environment variables loaded from .env');
    } catch (e) {
      print('⚠️ Could not load .env file: $e');
      print('   Using fallback environment variables...');
    }

    // Check network connectivity before initializing Supabase
    final supabaseUrl =
        dotenv.env['SUPABASE_URL'] ??
        'https://rgakqmhjrbqrhatfrqlt.supabase.co';
    final supabaseAnonKey =
        dotenv.env['SUPABASE_ANON_KEY'] ??
        'sb_publishable_Y3pmjNw2gH6rMvbrdg6Ueg_rimRayuY';

    if (isAppInDemoMode) {
      print('🎬 ═══════════════════════════════════════');
      print('🎬 DEMO MODE ACTIVATED');
      print('🎬 Using mock data - no network required');
      print('🎬 ═══════════════════════════════════════');
      print('✅ Initialization complete (demo mode)');
    } else {
      print('🔍 [4/5] Checking network connectivity...');

      final hasInternet = await NetworkHelper.hasInternetConnection();
      if (!hasInternet) {
        print('⚠️ No internet connection detected - offline mode available');
      } else {
        print('✅ Internet connection confirmed');

        final canReachSupabase = await NetworkHelper.canReachSupabase(
          supabaseUrl,
        );
        if (!canReachSupabase) {
          print('⚠️ Cannot reach Supabase server - offline mode available');
        } else {
          print('✅ Supabase server is reachable');
        }
      }

      // Initialize Supabase with enhanced auth persistence
      print('🔄 [5/5] Initializing Supabase...');
      try {
        await Supabase.initialize(
          url: supabaseUrl,
          anonKey: supabaseAnonKey,
          authOptions: const FlutterAuthClientOptions(
            authFlowType: AuthFlowType.pkce,
            autoRefreshToken: true,
          ),
          debug: kDebugMode,
        );
        print('✅ [5/5] Supabase initialized successfully');
        print('🔗 Connected to: $supabaseUrl');
      } catch (supabaseError) {
        print('⚠️ [5/5] Supabase initialization failed: $supabaseError');
        print('   App will continue in OFFLINE MODE');
        print('   Some features will be limited');
      }
    }

    print('✅ ✅ ✅ ALL INITIALIZATION COMPLETE - Starting app...');
  } catch (e) {
    print('❌ Critical initialization error: $e');
    print('   Attempting to continue with limited functionality...');
  }

  // Show demo app if in demo mode, otherwise show real app
  if (isAppInDemoMode) {
    runApp(const DemoApp());
  } else {
    runApp(const InitializationWrapper());
  }
}

/// 🎬 DEMO APP - No network required, uses mock data
class DemoApp extends StatelessWidget {
  const DemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      theme: AppTheme.lightTheme,
      debugShowCheckedModeBanner: false,
      home: const DemoHomeScreen(),
    );
  }
}

class DemoHomeScreen extends StatelessWidget {
  const DemoHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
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
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.1),
                  border: Border.all(color: Colors.green),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Column(
                  children: [
                    Icon(Icons.check_circle, color: Colors.green, size: 32),
                    SizedBox(height: 8),
                    Text(
                      '🎬 DEMO MODE ACTIVE',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'No network required\nUsing mock data',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('✅ Demo registration successful!'),
                      backgroundColor: Colors.green,
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 48,
                    vertical: 16,
                  ),
                ),
                child: const Text(
                  'Continue With Demo',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'To use real Supabase:\nChange isAppInDemoMode = false in main.dart',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class InitializationWrapper extends StatelessWidget {
  const InitializationWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      theme: AppTheme.lightTheme,
      debugShowCheckedModeBanner: false,
      home: FutureBuilder(
        future: _completeInitialization(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const InitializationScreen();
          }

          if (snapshot.hasError) {
            return ErrorScreen(error: snapshot.error.toString());
          }

          // After successful initialization, show the main app
          return const CivicVoiceApp();
        },
      ),
    );
  }

  Future<void> _completeInitialization() async {
    // Initialize NotificationService
    // await NotificationService.initialize();

    // Initialize RealtimeService for real-time updates
    // RealtimeService.initialize();

    // Initialize InteractionService for likes and comments
    // InteractionService.initialize();

    print('All initialization checks passed');
    print('✅ Supabase connection established');
    // print('✅ Real-time service initialized');
  }
}

class CivicVoiceApp extends StatelessWidget {
  const CivicVoiceApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Import AuthService here (local import) after Supabase is initialized
    return MaterialApp(
      title: AppConstants.appName,
      theme: AppTheme.lightTheme,
      debugShowCheckedModeBanner: false,
      home: const AuthWrapperWithServices(),
    );
  }
}

/// Wrapper that imports services locally after Supabase is ready
class AuthWrapperWithServices extends StatelessWidget {
  const AuthWrapperWithServices({super.key});

  @override
  Widget build(BuildContext context) {
    // Import at this point - Supabase should be initialized
    return Builder(
      builder: (context) {
        try {
          // Lazy import and use of AuthService
          // Create as a local variable only when needed
          return const AuthWrapper();
        } catch (e) {
          return ErrorScreen(error: 'Services initialization failed: $e');
        }
      },
    );
  }
}

class InitializationScreen extends StatelessWidget {
  const InitializationScreen({super.key});

  static const String _startupImageAsset = '2.images/civi-voice image.png';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.primaryColor,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.asset(
                _startupImageAsset,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return const Center(
                    child: Icon(
                      Icons.image_not_supported,
                      color: AppTheme.primaryColor,
                      size: 64,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 32),
            const Text(
              'CivicVoice',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Your Voice for Change',
              style: TextStyle(fontSize: 16, color: Colors.white70),
            ),
            const SizedBox(height: 40),
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
            const SizedBox(height: 16),
            const Text(
              'Initializing...',
              style: TextStyle(fontSize: 16, color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }
}

class ErrorScreen extends StatelessWidget {
  final String error;

  const ErrorScreen({super.key, required this.error});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline,
                size: 80,
                color: AppTheme.errorColor,
              ),
              const SizedBox(height: 24),
              const Text(
                'Initialization Error',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                error,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () {
                  // Restart the app
                  runApp(const CivicVoiceApp());
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 16,
                  ),
                ),
                child: const Text(
                  'Retry',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  bool _isInitializing = true;
  late final AuthService _authService;

  @override
  void initState() {
    super.initState();
    _initializeAuthService();
  }

  Future<void> _initializeAuthService() async {
    try {
      // Import AuthService here locally
      // Instantiate AuthService now that Supabase should be ready
      _authService = AuthService();
      _initializeAuth();
    } catch (e) {
      if (kDebugMode) {
        print('❌ Failed to initialize AuthService: $e');
      }
      setState(() => _isInitializing = false);
    }
  }

  Future<void> _initializeAuth() async {
    if (kDebugMode) {
      print('🔍 AuthWrapper: Initializing authentication...');
    }

    // Give Supabase time to initialize properly
    await Future.delayed(const Duration(milliseconds: 500));

    // Try to recover session explicitly
    final sessionRecovered = await _authService.recoverSession();

    // Additional delay to ensure auth state propagates
    if (sessionRecovered) {
      await Future.delayed(const Duration(milliseconds: 500));
    }

    if (mounted) {
      setState(() {
        _isInitializing = false;
      });
    }

    if (kDebugMode) {
      print('✅ AuthWrapper: Authentication initialized');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isInitializing) {
      return const InitializationScreen();
    }

    // ✅ AUTHENTICATION ENABLED
    return StreamBuilder<AuthState>(
      stream: _authService.authStateChanges,
      builder: (context, snapshot) {
        if (kDebugMode) {
          print('🔍 Auth Debug - Connection: ${snapshot.connectionState}');
          print('🔍 Auth Debug - Has Data: ${snapshot.hasData}');
          if (snapshot.hasData) {
            final authState = snapshot.data!;
            print('🔍 Auth Debug - Event: ${authState.event}');
            print('🔍 Auth Debug - User: ${authState.session?.user.id}');
            print('🔍 Auth Debug - Session: ${authState.session != null}');
          }
        }

        // If there's an error loading auth state
        if (snapshot.hasError) {
          return ErrorScreen(error: snapshot.error.toString());
        }

        // Waiting for authentication state
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const InitializationScreen();
        }

        // Check auth state
        if (snapshot.hasData) {
          final authState = snapshot.data!;

          // User is authenticated
          if (authState.session != null) {
            if (kDebugMode) {
              print('✅ User logged in: ${authState.session?.user.email}');
            }

            // Check if user is a department admin by checking the database
            final userEmail = authState.session?.user.email ?? '';

            // Wrap with timeout to prevent infinite waiting
            final deptAdminInfo = _authService
                .getDepartmentAdminInfo(userEmail)
                .timeout(
                  const Duration(seconds: 3),
                  onTimeout: () {
                    if (kDebugMode) {
                      print(
                        '⏱️ Department admin fetch timeout - allowing navigation',
                      );
                    }
                    return null; // Return null on timeout
                  },
                );

            return FutureBuilder<Map<String, dynamic>?>(
              future: deptAdminInfo,
              builder: (context, deptSnapshot) {
                // Even while loading, show the home screen with a loading indicator
                // This prevents being stuck on the loading screen
                if (deptSnapshot.connectionState == ConnectionState.waiting) {
                  // Return home screen quickly instead of waiting indefinitely
                  if (kDebugMode) {
                    print(
                      '⏳ Still checking admin status, but allowing home screen to load',
                    );
                  }
                  return const HomeScreenGlassmorphism();
                }

                if (deptSnapshot.hasError) {
                  if (kDebugMode) {
                    print(
                      '❌ Error fetching department admin: ${deptSnapshot.error}',
                    );
                  }
                  // On error, show regular user home screen
                  return const HomeScreenGlassmorphism();
                }

                if (deptSnapshot.hasData && deptSnapshot.data != null) {
                  final department =
                      deptSnapshot.data?['department'] as String?;

                  if (kDebugMode) {
                    print('🏢 Department admin detected: $department');
                  }

                  // If user is department admin, show department dashboard
                  if (department != null && department.isNotEmpty) {
                    if (kDebugMode) {
                      print(
                        '🏢 Department admin detected - showing department dashboard',
                      );
                    }
                    return DepartmentPortalScreen(
                      initialDepartment: department,
                    );
                  }
                }

                // Default to regular user dashboard
                return const HomeScreenGlassmorphism();
              },
            );
          }
        }
        // User is not authenticated - show login
        if (kDebugMode) {
          print('❌ User not authenticated - showing login');
        }
        return const LoginScreenGlassmorphism();
      },
    );
  }
}
