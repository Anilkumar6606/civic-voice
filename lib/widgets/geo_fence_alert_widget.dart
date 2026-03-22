import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../services/geo_fence_service.dart';
import '../utils/theme.dart';

class GeoFenceAlertWidget extends StatefulWidget {
  const GeoFenceAlertWidget({super.key});

  @override
  State<GeoFenceAlertWidget> createState() => _GeoFenceAlertWidgetState();
}

class _GeoFenceAlertWidgetState extends State<GeoFenceAlertWidget>
    with TickerProviderStateMixin {
  final GeoFenceService _geoFenceService = GeoFenceService();
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  bool _isMonitoring = false;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _initializeGeoFence();
  }

  void _setupAnimations() {
    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(
      begin: 0.8,
      end: 1.2,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));
    _pulseController.repeat(reverse: true);
  }

  Future<void> _initializeGeoFence() async {
    try {
      final initialized = await _geoFenceService.initialize();
      if (initialized) {
        await _geoFenceService.startMonitoring();
        setState(() {
          _isMonitoring = _geoFenceService.isMonitoring;
        });
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Failed to initialize geo-fence: $e');
      }
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isMonitoring) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.all(8.0),
      child: Material(
        elevation: 4,
        borderRadius: BorderRadius.circular(12),
        color: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFF4CAF50), // Green
                Color(0xFF2E7D32), // Dark green
              ],
            ),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedBuilder(
                animation: _pulseAnimation,
                builder: (context, child) {
                  return Transform.scale(
                    scale: _pulseAnimation.value,
                    child: const Icon(
                      Icons.location_on,
                      color: Colors.white,
                      size: 16,
                    ),
                  );
                },
              ),
              const SizedBox(width: 6),
              Text(
                'Safety Alerts Active',
                style: AppTheme.bodyText.copyWith(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 4),
              GestureDetector(
                onTap: _showGeoFenceSettings,
                child: const Icon(
                  Icons.settings,
                  color: Colors.white70,
                  size: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showGeoFenceSettings() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => GeoFenceSettingsSheet(
        geoFenceService: _geoFenceService,
        onSettingsChanged: () {
          setState(() {
            _isMonitoring = _geoFenceService.isMonitoring;
          });
        },
      ),
    );
  }
}

class GeoFenceSettingsSheet extends StatefulWidget {
  final GeoFenceService geoFenceService;
  final VoidCallback onSettingsChanged;

  const GeoFenceSettingsSheet({
    super.key,
    required this.geoFenceService,
    required this.onSettingsChanged,
  });

  @override
  State<GeoFenceSettingsSheet> createState() => _GeoFenceSettingsSheetState();
}

class _GeoFenceSettingsSheetState extends State<GeoFenceSettingsSheet> {
  late double _alertRadius;
  late bool _isMonitoring;

  @override
  void initState() {
    super.initState();
    _alertRadius = widget.geoFenceService.alertRadius;
    _isMonitoring = widget.geoFenceService.isMonitoring;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              const Icon(
                Icons.shield_outlined,
                color: AppTheme.primaryColor,
              ),
              const SizedBox(width: 8),
              Text(
                'Safety Alert Settings',
                style: AppTheme.headingLarge.copyWith(
                  fontSize: 18,
                  color: AppTheme.textPrimaryLegacy,
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          
          const SizedBox(height: 20),
          
          // Monitoring toggle
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.cardBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.borderColor),
            ),
            child: Row(
              children: [
                Icon(
                  _isMonitoring ? Icons.shield : Icons.shield_outlined,
                  color: _isMonitoring ? Colors.green : Colors.grey,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Safety Monitoring',
                        style: AppTheme.bodyText.copyWith(
                          color: AppTheme.textPrimaryLegacy,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'Get alerts when near reported issues',
                        style: AppTheme.bodyText.copyWith(
                          color: AppTheme.textSecondaryLegacy,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: _isMonitoring,
                  onChanged: _toggleMonitoring,
                  activeColor: AppTheme.primaryColor,
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Alert radius slider
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.cardBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.radar,
                      color: AppTheme.primaryColor,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Alert Radius',
                      style: AppTheme.bodyText.copyWith(
                        color: AppTheme.textPrimaryLegacy,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${_alertRadius.toInt()}m',
                      style: AppTheme.bodyText.copyWith(
                        color: AppTheme.primaryColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 8),
                
                Slider(
                  value: _alertRadius,
                  min: 100,
                  max: 1000,
                  divisions: 18,
                  label: '${_alertRadius.toInt()}m',
                  onChanged: _isMonitoring ? _updateAlertRadius : null,
                  activeColor: AppTheme.primaryColor,
                ),
                
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '100m',
                      style: AppTheme.bodyText.copyWith(
                        color: AppTheme.textSecondaryLegacy,
                        fontSize: 10,
                      ),
                    ),
                    Text(
                      '500m (Recommended)',
                      style: AppTheme.bodyText.copyWith(
                        color: AppTheme.primaryColor,
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      '1000m',
                      style: AppTheme.bodyText.copyWith(
                        color: AppTheme.textSecondaryLegacy,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Monitoring stats
          if (_isMonitoring) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.info_outline,
                        color: Colors.blue,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Monitoring Status',
                        style: AppTheme.bodyText.copyWith(
                          color: Colors.blue,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  FutureBuilder<Map<String, dynamic>>(
                    future: Future.value(widget.geoFenceService.getMonitoringStats()),
                    builder: (context, snapshot) {
                      final stats = snapshot.data ?? {};
                      return Text(
                        'Monitoring ${stats['cachedReports'] ?? 0} active reports\n'
                        'Notified about ${stats['notifiedReports'] ?? 0} nearby issues',
                        style: AppTheme.bodyText.copyWith(
                          color: Colors.blue.shade700,
                          fontSize: 11,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
          
          const SizedBox(height: 20),
          
          // Test button (for development)
          if (kDebugMode) ...[
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isMonitoring ? _testAlert : null,
                icon: const Icon(Icons.bug_report),
                label: const Text('Test Alert'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.warningColor,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _toggleMonitoring(bool enabled) async {
    if (enabled) {
      final initialized = await widget.geoFenceService.initialize();
      if (initialized) {
        await widget.geoFenceService.startMonitoring();
      }
    } else {
      widget.geoFenceService.stopMonitoring();
    }
    
    setState(() {
      _isMonitoring = widget.geoFenceService.isMonitoring;
    });
    
    widget.onSettingsChanged();
  }

  void _updateAlertRadius(double value) {
    setState(() {
      _alertRadius = value;
    });
    widget.geoFenceService.setAlertRadius(value);
  }

  void _testAlert() {
    if (kDebugMode) {
      // Simulate a test alert
      widget.geoFenceService.clearNotificationHistory(); // Reset so we can test
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Test alert triggered - check notifications'),
          backgroundColor: AppTheme.warningColor,
        ),
      );
    }
  }
}