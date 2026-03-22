import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';

class LocationService {
  // Check if location services are enabled
  Future<bool> isLocationServiceEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  // Check location permission status
  Future<LocationPermission> checkLocationPermission() async {
    return await Geolocator.checkPermission();
  }

  // Request location permission
  Future<LocationPermission> requestLocationPermission() async {
    LocationPermission permission = await Geolocator.checkPermission();
    
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    
    return permission;
  }

  // Get current position with full address
  Future<LocationWithAddress> getCurrentLocationWithAddress() async {
    final position = await getCurrentPosition();
    final address = await getAddressFromCoordinates(position.latitude, position.longitude);
    
    return LocationWithAddress(
      latitude: position.latitude,
      longitude: position.longitude,
      address: address,
      position: position,
    );
  }

  // Get formatted address from coordinates
  Future<String> getAddressFromCoordinates(double latitude, double longitude) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(latitude, longitude);
      
      if (placemarks.isNotEmpty) {
        Placemark place = placemarks[0];
        
        // Format a complete address
        List<String> addressParts = [];
        
        if (place.name != null && place.name!.isNotEmpty) {
          addressParts.add(place.name!);
        }
        if (place.street != null && place.street!.isNotEmpty) {
          addressParts.add(place.street!);
        }
        if (place.subLocality != null && place.subLocality!.isNotEmpty) {
          addressParts.add(place.subLocality!);
        }
        if (place.locality != null && place.locality!.isNotEmpty) {
          addressParts.add(place.locality!);
        }
        if (place.subAdministrativeArea != null && place.subAdministrativeArea!.isNotEmpty) {
          addressParts.add(place.subAdministrativeArea!);
        }
        if (place.administrativeArea != null && place.administrativeArea!.isNotEmpty) {
          addressParts.add(place.administrativeArea!);
        }
        if (place.postalCode != null && place.postalCode!.isNotEmpty) {
          addressParts.add(place.postalCode!);
        }
        if (place.country != null && place.country!.isNotEmpty) {
          addressParts.add(place.country!);
        }
        
        String finalAddress = addressParts.join(', ');
        return finalAddress.isNotEmpty ? finalAddress : 'Unknown location';
      } else {
        return 'Unknown location';
      }
    } catch (e) {
      print('Error getting address: $e');
      return 'Lat: ${latitude.toStringAsFixed(6)}, Long: ${longitude.toStringAsFixed(6)}';
    }
  }

  // Get current position
  Future<Position> getCurrentPosition() async {
    // Check if location services are enabled
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw 'Location services are disabled. Please enable location services.';
    }

    // Check and request permission
    LocationPermission permission = await checkLocationPermission();
    
    if (permission == LocationPermission.denied) {
      permission = await requestLocationPermission();
      if (permission == LocationPermission.denied) {
        throw 'Location permissions are denied';
      }
    }
    
    if (permission == LocationPermission.deniedForever) {
      throw 'Location permissions are permanently denied, we cannot request permissions.';
    }

    // Get current position
    try {
      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );
    } catch (e) {
      throw 'Failed to get current location: $e';
    }
  }

  // Get current position (alias for getCurrentPosition)
  Future<Position?> getCurrentLocation() async {
    try {
      return await getCurrentPosition();
    } catch (e) {
      print('Error getting current location: $e');
      return null;
    }
  }

  // Get address from position
  Future<String> getAddressFromPosition(Position position) async {
    return await getAddressFromCoordinates(position.latitude, position.longitude);
  }

  // Calculate distance between two points
  double calculateDistance(
    double startLatitude,
    double startLongitude,
    double endLatitude,
    double endLongitude,
  ) {
    return Geolocator.distanceBetween(
      startLatitude,
      startLongitude,
      endLatitude,
      endLongitude,
    ) / 1000; // Convert to kilometers
  }

  // Check if location is within radius
  bool isWithinRadius(
    double centerLatitude,
    double centerLongitude,
    double targetLatitude,
    double targetLongitude,
    double radiusKm,
  ) {
    final distance = calculateDistance(
      centerLatitude,
      centerLongitude,
      targetLatitude,
      targetLongitude,
    );
    return distance <= radiusKm;
  }

  // Open device location settings
  Future<void> openLocationSettings() async {
    await Geolocator.openLocationSettings();
  }

  // Open app settings for permissions
  Future<void> openAppSettings() async {
    await Geolocator.openAppSettings();
  }

  // Get reports within radius of current location
  List<Map<String, dynamic>> filterReportsByRadius(
    List<Map<String, dynamic>> reports,
    double currentLat,
    double currentLon,
    double radiusKm,
  ) {
    return reports.where((report) {
      final reportLat = report['latitude'] as double?;
      final reportLon = report['longitude'] as double?;
      
      if (reportLat == null || reportLon == null) {
        return false; // Skip reports without location data
      }
      
      return isWithinRadius(currentLat, currentLon, reportLat, reportLon, radiusKm);
    }).toList();
  }

  // Get user's current location and request permission if needed
  Future<Position?> initializeLocationWithPermission() async {
    try {
      // Check if location services are enabled
      bool serviceEnabled = await isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw 'Location services are disabled. Please enable location services in your device settings.';
      }

      // Request location permission
      LocationPermission permission = await requestLocationPermission();
      
      if (permission == LocationPermission.denied) {
        throw 'Location permission denied. Please allow location access to see nearby reports.';
      }
      
      if (permission == LocationPermission.deniedForever) {
        throw 'Location permission permanently denied. Please enable location access in app settings.';
      }

      // Get current location
      return await getCurrentPosition();
    } catch (e) {
      print('Error initializing location: $e');
      rethrow;
    }
  }
}

/// Class to hold location data with human-readable address
class LocationWithAddress {
  final double latitude;
  final double longitude;
  final String address;
  final Position position;

  LocationWithAddress({
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.position,
  });

  @override
  String toString() {
    return 'LocationWithAddress{address: $address, lat: $latitude, lng: $longitude}';
  }

  Map<String, dynamic> toJson() {
    return {
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'timestamp': position.timestamp.millisecondsSinceEpoch,
      'accuracy': position.accuracy,
    };
  }
}