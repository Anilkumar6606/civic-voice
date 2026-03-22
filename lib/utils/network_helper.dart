import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:connectivity_plus/connectivity_plus.dart';

class NetworkHelper {
  static final Connectivity _connectivity = Connectivity();

  // Smart connectivity check - prioritizes service connectivity over general internet
  static Future<bool> canConnectToSupabase(String supabaseUrl) async {
    try {
      if (kDebugMode) {
        print(
          '🔍 Smart connectivity check: Testing Supabase connection first...',
        );
      }

      // First, try to reach Supabase directly
      final canReachSupabase = await NetworkHelper.canReachSupabase(
        supabaseUrl,
      );

      if (canReachSupabase) {
        if (kDebugMode) {
          print(
            '✅ Smart connectivity: Supabase is reachable - login should work',
          );
        }
        return true;
      }

      // If Supabase isn't reachable, check general internet as fallback
      if (kDebugMode) {
        print(
          '❌ Supabase unreachable, checking general internet as fallback...',
        );
      }

      final hasInternet = await hasInternetConnection();
      if (!hasInternet) {
        if (kDebugMode) {
          print('❌ Smart connectivity: No internet connection detected');
        }
        return false;
      }

      // Has internet but can't reach Supabase - service may be down
      if (kDebugMode) {
        print(
          '❌ Smart connectivity: Internet available but Supabase unreachable',
        );
      }
      return false;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Smart connectivity check failed: $e');
      }
      return false;
    }
  }

  // Test network connectivity
  static Future<bool> hasInternetConnection() async {
    try {
      if (kIsWeb) {
        // On web, we can't use InternetAddress.lookup, so we try a simple HTTP request
        final response = await http
            .get(Uri.parse('https://www.google.com'))
            .timeout(const Duration(seconds: 5));
        return response.statusCode == 200;
      } else {
        // On mobile/desktop platforms
        final result = await InternetAddress.lookup('google.com');
        return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Internet connectivity check failed: $e');
      }
      return false;
    }
  }

  // Test Supabase connectivity
  static Future<bool> canReachSupabase(String supabaseUrl) async {
    try {
      // For login/signup, we skip the pre-check on slow connections
      // and let Supabase auth handle the actual connection
      // This prevents false negatives on slow networks

      final uri = Uri.parse('$supabaseUrl/rest/v1/');
      final response = await http
          .get(uri)
          .timeout(
            const Duration(seconds: 5),
          ); // Reduced from 10 to 5 seconds for faster feedback

      if (kDebugMode) {
        print('✅ Supabase connectivity test: ${response.statusCode}');
      }

      return response.statusCode == 200 ||
          response.statusCode == 401; // 401 is also OK (needs auth)
    } catch (e) {
      if (kDebugMode) {
        print(
          '⚠️ Supabase connectivity test timeout/failed (will retry with auth call): $e',
        );
      }
      // Return true anyway - let the actual auth call determine if Supabase is available
      // This allows login to proceed on slow networks
      return true;
    }
  }

  // DNS lookup test
  static Future<bool> canResolveSupabaseDns(String supabaseUrl) async {
    try {
      if (kIsWeb) {
        // On web, we can't do DNS lookups directly, so we use HTTP request as a proxy
        final uri = Uri.parse(supabaseUrl);
        final response = await http
            .head(uri)
            .timeout(const Duration(seconds: 10));

        if (kDebugMode) {
          print(
            '✅ Web connectivity test for ${uri.host}: ${response.statusCode}',
          );
        }

        return true; // If we got any response, DNS resolution worked
      } else {
        // On mobile/desktop platforms
        final uri = Uri.parse(supabaseUrl);
        final hostname = uri.host;

        final result = await InternetAddress.lookup(hostname);

        if (kDebugMode) {
          print(
            '✅ DNS lookup for $hostname: ${result.map((addr) => addr.address).join(', ')}',
          );
        }

        return result.isNotEmpty;
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ DNS lookup failed for ${Uri.parse(supabaseUrl).host}: $e');
      }
      return false;
    }
  }

  // Comprehensive network diagnostics
  static Future<Map<String, bool>> runNetworkDiagnostics(
    String supabaseUrl,
  ) async {
    if (kDebugMode) {
      print('🔍 Running network diagnostics...');
    }

    final results = <String, bool>{};

    results['hasInternet'] = await hasInternetConnection();
    results['canResolveDns'] = await canResolveSupabaseDns(supabaseUrl);
    results['canReachSupabase'] = await canReachSupabase(supabaseUrl);

    if (kDebugMode) {
      print('📊 Network Diagnostics Results:');
      results.forEach((test, result) {
        print('  $test: ${result ? '✅' : '❌'}');
      });
    }

    return results;
  }

  // Get user-friendly error message based on network issues
  static String getNetworkErrorMessage(Map<String, bool> diagnostics) {
    if (!diagnostics['hasInternet']!) {
      if (kIsWeb) {
        return 'Unable to connect to the internet. Please check your network connection.';
      } else {
        return 'No internet connection detected. Please check your network settings.';
      }
    } else if (!diagnostics['canResolveDns']!) {
      return 'Unable to resolve server address. Please check your DNS settings or try again later.';
    } else if (!diagnostics['canReachSupabase']!) {
      return 'Cannot connect to the server. The service may be temporarily unavailable.';
    } else {
      return 'Network connection issue. Please try again.';
    }
  }

  // === Offline Functionality Methods ===

  /// Get current connectivity type
  static Future<ConnectivityResult> getConnectivityType() async {
    try {
      return await _connectivity.checkConnectivity();
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getting connectivity type: $e');
      }
      return ConnectivityResult.none;
    }
  }

  /// Check if connected to WiFi
  static Future<bool> isConnectedToWiFi() async {
    try {
      final connectivityResult = await _connectivity.checkConnectivity();
      return connectivityResult == ConnectivityResult.wifi;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error checking WiFi connection: $e');
      }
      return false;
    }
  }

  /// Check if connected to mobile data
  static Future<bool> isConnectedToMobile() async {
    try {
      final connectivityResult = await _connectivity.checkConnectivity();
      return connectivityResult == ConnectivityResult.mobile;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error checking mobile connection: $e');
      }
      return false;
    }
  }

  /// Get connectivity stream for real-time monitoring
  static Stream<ConnectivityResult> get connectivityStream {
    return _connectivity.onConnectivityChanged;
  }

  /// Get connectivity status with emoji
  static Future<String> getConnectivityStatusDisplay() async {
    try {
      final connectivityResult = await _connectivity.checkConnectivity();
      final hasInternet = await hasInternetConnection();

      switch (connectivityResult) {
        case ConnectivityResult.wifi:
          return hasInternet ? '📶 WiFi Connected' : '📶 WiFi (No Internet)';
        case ConnectivityResult.mobile:
          return hasInternet ? '📱 Mobile Data' : '📱 Mobile (No Internet)';
        case ConnectivityResult.ethernet:
          return hasInternet
              ? '🔌 Ethernet Connected'
              : '🔌 Ethernet (No Internet)';
        case ConnectivityResult.none:
          return '📴 No Connection';
        default:
          return '❓ Unknown Connection';
      }
    } catch (e) {
      return '❌ Connection Error';
    }
  }

  /// Check if it's safe to sync over current connection
  /// (WiFi always safe, mobile data only for emergencies by default)
  static Future<bool> isSafeToSync({bool allowMobileData = false}) async {
    try {
      if (!await hasInternetConnection()) {
        return false;
      }

      final connectivityResult = await _connectivity.checkConnectivity();

      switch (connectivityResult) {
        case ConnectivityResult.wifi:
        case ConnectivityResult.ethernet:
          return true;
        case ConnectivityResult.mobile:
          return allowMobileData;
        default:
          return false;
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error checking safe sync conditions: $e');
      }
      return false;
    }
  }
}
