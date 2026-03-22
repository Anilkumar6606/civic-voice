import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import '../services/location_service.dart';
import '../services/notification_service.dart';
import '../services/auth_service.dart';

class GeoFenceService {
  static final GeoFenceService _instance = GeoFenceService._internal();
  factory GeoFenceService() => _instance;
  GeoFenceService._internal();

  final LocationService _locationService = LocationService();
  AuthService? _authServiceInstance;

  // Lazy initialization of AuthService - only creates when first accessed
  AuthService get _authService {
    _authServiceInstance ??= AuthService();
    return _authServiceInstance!;
  }

  StreamSubscription<Position>? _positionSubscription;
  List<Map<String, dynamic>> _cachedReports = [];
  Set<String> _notifiedReportIds =
      {}; // Track which reports we've already notified about
  bool _isMonitoring = false;
  double _alertRadius = 500.0; // Default 500 meters

  // Configuration
  static const Duration _locationUpdateInterval = Duration(seconds: 30);
  static const Duration _cacheRefreshInterval = Duration(minutes: 5);
  Timer? _cacheRefreshTimer;

  /// Initialize geo-fence monitoring
  Future<bool> initialize() async {
    try {
      if (kDebugMode) {
        print('🗺️ Initializing GeoFence Service...');
      }

      // Check if user is authenticated
      if (_authService.currentUser == null) {
        if (kDebugMode) {
          print('❌ GeoFence: User not authenticated');
        }
        return false;
      }

      // Request location permissions
      final hasPermission = await _requestLocationPermissions();
      if (!hasPermission) {
        if (kDebugMode) {
          print('❌ GeoFence: Location permissions denied');
        }
        return false;
      }

      // Initialize notification service
      await NotificationService.initialize();

      if (kDebugMode) {
        print('✅ GeoFence Service initialized successfully');
      }
      return true;
    } catch (e) {
      if (kDebugMode) {
        print('❌ GeoFence initialization failed: $e');
      }
      return false;
    }
  }

  /// Start monitoring user location for geo-fenced alerts
  Future<void> startMonitoring() async {
    if (_isMonitoring) {
      if (kDebugMode) {
        print('⚠️ GeoFence monitoring already active');
      }
      return;
    }

    try {
      if (kDebugMode) {
        print('🎯 Starting GeoFence monitoring...');
      }

      // Load initial reports cache
      await _refreshReportsCache();

      // Start periodic cache refresh
      _cacheRefreshTimer = Timer.periodic(_cacheRefreshInterval, (_) {
        _refreshReportsCache();
      });

      // Start location monitoring
      _positionSubscription =
          Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              distanceFilter: 50, // Only update when user moves 50+ meters
            ),
          ).listen(
            _onLocationUpdate,
            onError: (error) {
              if (kDebugMode) {
                print('❌ GeoFence location error: $error');
              }
            },
          );

      _isMonitoring = true;
      if (kDebugMode) {
        print('✅ GeoFence monitoring started');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Failed to start GeoFence monitoring: $e');
      }
    }
  }

  /// Stop monitoring
  void stopMonitoring() {
    if (kDebugMode) {
      print('🛑 Stopping GeoFence monitoring...');
    }

    _positionSubscription?.cancel();
    _positionSubscription = null;
    _cacheRefreshTimer?.cancel();
    _cacheRefreshTimer = null;
    _isMonitoring = false;
    _notifiedReportIds.clear();

    if (kDebugMode) {
      print('✅ GeoFence monitoring stopped');
    }
  }

  /// Set alert radius (in meters)
  void setAlertRadius(double radiusMeters) {
    _alertRadius = radiusMeters;
    if (kDebugMode) {
      print('🎯 GeoFence alert radius set to ${radiusMeters}m');
    }
  }

  /// Get current alert radius
  double get alertRadius => _alertRadius;

  /// Check if monitoring is active
  bool get isMonitoring => _isMonitoring;

  /// Request location permissions
  Future<bool> _requestLocationPermissions() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.deniedForever) {
        if (kDebugMode) {
          print('❌ Location permissions permanently denied');
        }
        return false;
      }

      if (permission == LocationPermission.denied) {
        if (kDebugMode) {
          print('❌ Location permissions denied');
        }
        return false;
      }

      // Check if location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (kDebugMode) {
          print('❌ Location services are disabled');
        }
        return false;
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error checking location permissions: $e');
      }
      return false;
    }
  }

  /// Refresh the cached reports from database
  Future<void> _refreshReportsCache() async {
    try {
      if (kDebugMode) {
        print('🔄 Refreshing reports cache for GeoFence...');
      }

      // Get all active reports
      final reports = await _authService.getAllReports();

      // Filter for active reports only
      _cachedReports = reports.where((report) {
        final status = report['status'] as String?;
        return status == 'pending' || status == 'in_progress';
      }).toList();

      if (kDebugMode) {
        print('📊 Cached ${_cachedReports.length} active reports for GeoFence');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Failed to refresh reports cache: $e');
      }
    }
  }

  /// Handle location updates
  void _onLocationUpdate(Position position) {
    if (kDebugMode) {
      print(
        '📍 GeoFence location update: ${position.latitude}, ${position.longitude}',
      );
    }

    _checkNearbyReports(position);
  }

  /// Check for nearby reports and send notifications
  void _checkNearbyReports(Position userPosition) {
    try {
      for (final report in _cachedReports) {
        final reportId = report['id'] as String;

        // Skip if we've already notified about this report
        if (_notifiedReportIds.contains(reportId)) {
          continue;
        }

        final reportLat = report['latitude'] as double?;
        final reportLng = report['longitude'] as double?;

        if (reportLat == null || reportLng == null) {
          continue;
        }

        // Calculate distance
        final distance = Geolocator.distanceBetween(
          userPosition.latitude,
          userPosition.longitude,
          reportLat,
          reportLng,
        );

        // Check if within alert radius
        if (distance <= _alertRadius) {
          _sendProximityAlert(report, distance);
          _notifiedReportIds.add(reportId);

          if (kDebugMode) {
            print(
              '🚨 Proximity alert sent for report $reportId at ${distance.toInt()}m',
            );
          }
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error checking nearby reports: $e');
      }
    }
  }

  /// Send proximity alert notification
  void _sendProximityAlert(Map<String, dynamic> report, double distance) {
    try {
      final category = report['category'] as String? ?? 'Issue';
      final title = report['title'] as String? ?? 'Reported Issue';
      final location = report['location'] as String? ?? 'Unknown Location';
      final distanceText = _formatDistance(distance);

      // Create alert message based on category
      final alertMessage = _createAlertMessage(
        category,
        title,
        location,
        distanceText,
      );
      final alertIcon = _getAlertIcon(category);

      // Send local notification
      NotificationService.showNotification(
        id: report['id'].hashCode,
        title: '⚠️ Safety Alert',
        body: alertMessage,
        payload: 'geo_fence_alert:${report['id']}',
      );

      if (kDebugMode) {
        print('📱 Proximity notification sent: $alertMessage');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Failed to send proximity alert: $e');
      }
    }
  }

  /// Create alert message based on issue type
  String _createAlertMessage(
    String category,
    String title,
    String location,
    String distance,
  ) {
    switch (category.toLowerCase()) {
      case 'roads & infrastructure':
      case 'traffic & transportation':
        return '⚠️ Road issue reported $distance ahead near $location. Drive carefully!';

      case 'public safety':
        return '🚨 Safety concern reported $distance away near $location. Stay alert!';

      case 'environment & pollution':
        return '🌡️ Environmental issue reported $distance away near $location. Consider alternate route.';

      case 'water & sanitation':
        return '💧 Water/sanitation issue $distance away near $location. Avoid area if possible.';

      case 'electricity & power':
        return '⚡ Power issue reported $distance away near $location. Exercise caution.';

      default:
        return '📍 $title reported $distance away near $location. Be aware of the situation.';
    }
  }

  /// Get appropriate icon for alert based on category
  String _getAlertIcon(String category) {
    switch (category.toLowerCase()) {
      case 'roads & infrastructure':
      case 'traffic & transportation':
        return '🚧';
      case 'public safety':
        return '🚨';
      case 'environment & pollution':
        return '🌡️';
      case 'water & sanitation':
        return '💧';
      case 'electricity & power':
        return '⚡';
      default:
        return '⚠️';
    }
  }

  /// Format distance for display
  String _formatDistance(double meters) {
    if (meters < 100) {
      return '${meters.toInt()}m';
    } else if (meters < 1000) {
      return '${(meters / 10).round() * 10}m';
    } else {
      return '${(meters / 1000).toStringAsFixed(1)}km';
    }
  }

  /// Clear notification history (for testing or reset)
  void clearNotificationHistory() {
    _notifiedReportIds.clear();
    if (kDebugMode) {
      print('🗑️ GeoFence notification history cleared');
    }
  }

  /// Get statistics about monitoring
  Map<String, dynamic> getMonitoringStats() {
    return {
      'isMonitoring': _isMonitoring,
      'alertRadius': _alertRadius,
      'cachedReports': _cachedReports.length,
      'notifiedReports': _notifiedReportIds.length,
    };
  }

  /// Dispose of resources
  void dispose() {
    stopMonitoring();
    if (kDebugMode) {
      print('🗑️ GeoFence Service disposed');
    }
  }
}
