import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../services/geo_fence_service.dart';
import '../utils/theme.dart';

class GeoFenceTestScreen extends StatefulWidget {
  const GeoFenceTestScreen({super.key});

  @override
  State<GeoFenceTestScreen> createState() => _GeoFenceTestScreenState();
}

class _GeoFenceTestScreenState extends State<GeoFenceTestScreen> {
  final GeoFenceService _geoFenceService = GeoFenceService();
  bool _isInitialized = false;
  bool _isMonitoring = false;
  Map<String, dynamic> _stats = {};

  @override
  void initState() {
    super.initState();
    _initializeService();
  }

  Future<void> _initializeService() async {
    try {
      final initialized = await _geoFenceService.initialize();
      setState(() {
        _isInitialized = initialized;
        _isMonitoring = _geoFenceService.isMonitoring;
        _stats = _geoFenceService.getMonitoringStats();
      });
    } catch (e) {
      if (kDebugMode) {
        print('❌ Failed to initialize geo-fence service: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Geo-Fence Test'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Service Status',
                      style: AppTheme.headingLarge.copyWith(
                        fontSize: 18,
                        color: AppTheme.textPrimaryLegacy,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildStatusRow('Initialized', _isInitialized),
                    _buildStatusRow('Monitoring', _isMonitoring),
                    _buildStatusRow('Alert Radius', '${_geoFenceService.alertRadius.toInt()}m'),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Controls
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Controls',
                      style: AppTheme.headingLarge.copyWith(
                        fontSize: 18,
                        color: AppTheme.textPrimaryLegacy,
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _isInitialized && !_isMonitoring ? _startMonitoring : null,
                            icon: const Icon(Icons.play_arrow),
                            label: const Text('Start Monitoring'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.successColor,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _isMonitoring ? _stopMonitoring : null,
                            icon: const Icon(Icons.stop),
                            label: const Text('Stop Monitoring'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.errorColor,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    
                    const SizedBox(height: 8),
                    
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _isInitialized ? _simulateAlert : null,
                        icon: const Icon(Icons.warning),
                        label: const Text('Simulate Safety Alert'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.warningColor,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Statistics
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Statistics',
                      style: AppTheme.headingLarge.copyWith(
                        fontSize: 18,
                        color: AppTheme.textPrimaryLegacy,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildStatusRow('Cached Reports', '${_stats['cachedReports'] ?? 0}'),
                    _buildStatusRow('Notified Reports', '${_stats['notifiedReports'] ?? 0}'),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Test Examples
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Example Safety Alerts',
                      style: AppTheme.headingLarge.copyWith(
                        fontSize: 18,
                        color: AppTheme.textPrimaryLegacy,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildExampleAlert('🚧', 'Pothole reported 200m ahead near Main Street. Drive carefully!'),
                    _buildExampleAlert('🚨', 'Safety concern reported 150m away near City Park. Stay alert!'),
                    _buildExampleAlert('⚡', 'Power line issue 300m away near Oak Avenue. Exercise caution.'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusRow(String label, dynamic value) {
    final isBoolean = value is bool;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTheme.bodyText.copyWith(
              color: AppTheme.textSecondaryLegacy,
            ),
          ),
          if (isBoolean)
            Icon(
              value ? Icons.check_circle : Icons.cancel,
              color: value ? AppTheme.successColor : AppTheme.errorColor,
              size: 20,
            )
          else
            Text(
              value.toString(),
              style: AppTheme.bodyText.copyWith(
                color: AppTheme.textPrimaryLegacy,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildExampleAlert(String icon, String message) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.warningColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.warningColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Text(
            icon,
            style: const TextStyle(fontSize: 16),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: AppTheme.bodyText.copyWith(
                color: AppTheme.textPrimaryLegacy,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _startMonitoring() async {
    await _geoFenceService.startMonitoring();
    setState(() {
      _isMonitoring = _geoFenceService.isMonitoring;
      _stats = _geoFenceService.getMonitoringStats();
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Geo-fence monitoring started'),
        backgroundColor: AppTheme.successColor,
      ),
    );
  }

  void _stopMonitoring() {
    _geoFenceService.stopMonitoring();
    setState(() {
      _isMonitoring = _geoFenceService.isMonitoring;
      _stats = _geoFenceService.getMonitoringStats();
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Geo-fence monitoring stopped'),
        backgroundColor: AppTheme.errorColor,
      ),
    );
  }

  void _simulateAlert() {
    // Simulate a safety alert for testing
    final testReport = {
      'id': 'test_alert_${DateTime.now().millisecondsSinceEpoch}',
      'category': 'Roads & Infrastructure',
      'title': 'Test Pothole Report',
      'location': 'Test Street',
      'latitude': 0.0,
      'longitude': 0.0,
    };
    
    // This would normally be called by the geo-fence service
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('⚠️ Test Alert: Pothole reported 200m ahead near Test Street. Drive carefully!'),
        backgroundColor: AppTheme.warningColor,
        duration: Duration(seconds: 5),
      ),
    );
    
    if (kDebugMode) {
      print('🧪 Simulated geo-fence alert for testing');
    }
  }

  @override
  void dispose() {
    _geoFenceService.dispose();
    super.dispose();
  }
}