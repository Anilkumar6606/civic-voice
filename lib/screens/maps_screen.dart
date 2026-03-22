import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../models/report.dart';
import '../services/supabase_service.dart';
import '../services/location_service.dart';
import '../utils/constants.dart';
import 'report_detail_screen.dart';

class MapsScreen extends StatefulWidget {
  const MapsScreen({super.key});

  @override
  State<MapsScreen> createState() => _MapsScreenState();
}

class _MapsScreenState extends State<MapsScreen> with TickerProviderStateMixin {
  final MapController _mapController = MapController();
  final LocationService _locationService = LocationService();

  late AnimationController _filterAnimationController;
  late Animation<double> _filterSlideAnimation;

  List<Report> _allReports = [];
  List<Report> _filteredReports = [];
  Position? _userPosition;
  bool _isLoading = true;
  bool _isFilterExpanded = false;
  double _radiusKm = 10.0;
  String _selectedCategory = 'All';
  ReportStatus? _selectedStatus;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _initializeMap();
  }

  void _initializeAnimations() {
    _filterAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _filterSlideAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _filterAnimationController,
        curve: Curves.easeInOut,
      ),
    );
  }

  Future<void> _initializeMap() async {
    try {
      // Get user location
      _userPosition = await _locationService.getCurrentLocation();

      // Load reports
      await _loadReports();

      // Move map to user location (with null check)
      if (_userPosition != null && mounted) {
        try {
          _mapController.move(
            LatLng(_userPosition!.latitude, _userPosition!.longitude),
            13.0,
          );
        } catch (e) {
          print('Error moving map: $e');
        }
      }

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error initializing map: $e');
      await _loadReports();
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadReports() async {
    try {
      final reportsStream = SupabaseService.getReports();
      final reports = await reportsStream.first;
      if (mounted) {
        setState(() {
          _allReports = reports;
          _filterReports();
        });
      }
    } catch (e) {
      print('Error loading reports: $e');
    }
  }

  void _filterReports() {
    _filteredReports = _allReports.where((report) {
      // Filter by location radius
      if (_userPosition != null && report.location != null) {
        final distance = _locationService.calculateDistance(
          _userPosition!.latitude,
          _userPosition!.longitude,
          report.location!.latitude,
          report.location!.longitude,
        );
        if (distance > _radiusKm) return false;
      }

      // Filter by category
      if (_selectedCategory != 'All' && report.category != _selectedCategory) {
        return false;
      }

      // Filter by status
      if (_selectedStatus != null && report.status != _selectedStatus) {
        return false;
      }

      return true;
    }).toList();
  }

  void _toggleFilters() {
    setState(() {
      _isFilterExpanded = !_isFilterExpanded;
    });

    if (_isFilterExpanded) {
      _filterAnimationController.forward();
    } else {
      _filterAnimationController.reverse();
    }
  }

  Color _getMarkerColor(Report report) {
    switch (report.status) {
      case ReportStatus.submitted:
        return Colors.orange;
      case ReportStatus.underReview:
        return Colors.amber;
      case ReportStatus.inProgress:
        return Colors.blue;
      case ReportStatus.resolved:
        return Colors.green;
      case ReportStatus.rejected:
        return Colors.red;
    }
  }

  IconData _getCategoryIcon(ReportCategory category) {
    switch (category) {
      case ReportCategory.infrastructure:
        return Icons.construction;
      case ReportCategory.utilities:
        return Icons.electrical_services;
      case ReportCategory.water:
        return Icons.water_drop;
      case ReportCategory.sanitation:
        return Icons.cleaning_services;
      case ReportCategory.traffic:
        return Icons.directions_car;
      case ReportCategory.environment:
        return Icons.eco;
      case ReportCategory.security:
        return Icons.security;
      case ReportCategory.publicSpaces:
        return Icons.park;
      case ReportCategory.roadProblems:
        return Icons.terrain;
      case ReportCategory.transport:
        return Icons.train;
      case ReportCategory.other:
        return Icons.location_on;
    }
  }

  void _showReportDetails(Report report) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            ReportDetailScreen(report: report, reportId: report.id),
      ),
    );
  }

  @override
  void dispose() {
    _filterAnimationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Reports Map'),
        backgroundColor: const Color(0xFF1976D2),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(
              _isFilterExpanded ? Icons.filter_list_off : Icons.filter_list,
            ),
            onPressed: _toggleFilters,
          ),
          IconButton(
            icon: const Icon(Icons.my_location),
            onPressed: () {
              if (_userPosition != null) {
                _mapController.move(
                  LatLng(_userPosition!.latitude, _userPosition!.longitude),
                  15.0,
                );
              }
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          // Map
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _userPosition != null
                        ? LatLng(
                            _userPosition!.latitude,
                            _userPosition!.longitude,
                          )
                        : const LatLng(28.6139, 77.2090), // Default to Delhi
                    initialZoom: 13.0,
                    minZoom: 5.0,
                    maxZoom: 18.0,
                  ),
                  children: [
                    // Map tiles
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.civicvoice.app',
                    ),

                    // User location marker
                    if (_userPosition != null)
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: LatLng(
                              _userPosition!.latitude,
                              _userPosition!.longitude,
                            ),
                            width: 50,
                            height: 50,
                            child: Container(
                              decoration: BoxDecoration(
                                color: const Color(0xFF1976D2),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 3,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.3),
                                    blurRadius: 5,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.person,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                        ],
                      ),

                    // Report markers
                    MarkerLayer(
                      markers: _filteredReports
                          .where((report) => report.location != null)
                          .map(
                            (report) => Marker(
                              point: LatLng(
                                report.location!.latitude,
                                report.location!.longitude,
                              ),
                              width: 40,
                              height: 40,
                              child: GestureDetector(
                                onTap: () => _showReportDetails(report),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: _getMarkerColor(report),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 2,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.3,
                                        ),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    _getCategoryIcon(report.category),
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),

          // Filter panel
          AnimatedBuilder(
            animation: _filterSlideAnimation,
            builder: (context, child) {
              return Transform.translate(
                offset: Offset(0, -350 * _filterSlideAnimation.value),
                child: Container(
                  height: 350,
                  margin: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Filters',
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 16),

                          // Radius slider
                          Text(
                            'Radius: ${_radiusKm.toStringAsFixed(1)} km',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(fontWeight: FontWeight.w500),
                          ),
                          Slider(
                            value: _radiusKm,
                            min: 1.0,
                            max: 50.0,
                            divisions: 49,
                            activeColor: const Color(0xFF1976D2),
                            onChanged: (value) {
                              setState(() {
                                _radiusKm = value;
                                _filterReports();
                              });
                            },
                          ),

                          // Category filter
                          const SizedBox(height: 8),
                          Text(
                            'Category',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(fontWeight: FontWeight.w500),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            initialValue: _selectedCategory,
                            decoration: const InputDecoration(
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                            ),
                            items:
                                [
                                  'All',
                                  'Infrastructure',
                                  'Utilities',
                                  'Water',
                                  'Sanitation',
                                  'Traffic',
                                  'Environment',
                                  'Security',
                                  'Public Spaces',
                                  'Transport',
                                  'Other',
                                ].map((category) {
                                  return DropdownMenuItem(
                                    value: category,
                                    child: Text(category),
                                  );
                                }).toList(),
                            onChanged: (value) {
                              setState(() {
                                _selectedCategory = value!;
                                _filterReports();
                              });
                            },
                          ),

                          // Status filter
                          const SizedBox(height: 16),
                          Text(
                            'Status',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(fontWeight: FontWeight.w500),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<ReportStatus?>(
                            initialValue: _selectedStatus,
                            decoration: const InputDecoration(
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                            ),
                            items: [
                              const DropdownMenuItem(
                                value: null,
                                child: Text('All Statuses'),
                              ),
                              ...ReportStatus.values.map((status) {
                                return DropdownMenuItem(
                                  value: status,
                                  child: Text(status.name.toUpperCase()),
                                );
                              }),
                            ],
                            onChanged: (value) {
                              setState(() {
                                _selectedStatus = value;
                                _filterReports();
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),

          // Report count badge
          Positioned(
            bottom: 20,
            left: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF1976D2),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                '${_filteredReports.length} reports',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
