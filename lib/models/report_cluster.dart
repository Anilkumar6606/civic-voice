import 'dart:math' as Math;
import 'package:hive/hive.dart';

part 'report_cluster.g.dart';

@HiveType(typeId: 8)
class ReportCluster extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String clusterId;

  @HiveField(2)
  String primaryReportId;

  @HiveField(3)
  List<String> reportIds;

  @HiveField(4)
  String category;

  @HiveField(5)
  double centerLatitude;

  @HiveField(6)
  double centerLongitude;

  @HiveField(7)
  String clusterTitle;

  @HiveField(8)
  String clusterDescription;

  @HiveField(9)
  int reportCount;

  @HiveField(10)
  DateTime createdAt;

  @HiveField(11)
  DateTime updatedAt;

  @HiveField(12)
  String status;

  @HiveField(13)
  String priority;

  @HiveField(14)
  double similarityScore;

  @HiveField(15)
  Map<String, dynamic>? clusterMetadata;

  @HiveField(16)
  List<String>? imageUrls;

  @HiveField(17)
  String? representativeImageUrl;

  @HiveField(18)
  double radiusKm;

  @HiveField(19)
  List<String>? keywords;

  @HiveField(20)
  bool isActive;

  ReportCluster({
    required this.id,
    required this.clusterId,
    required this.primaryReportId,
    required this.reportIds,
    required this.category,
    required this.centerLatitude,
    required this.centerLongitude,
    required this.clusterTitle,
    required this.clusterDescription,
    required this.reportCount,
    required this.createdAt,
    required this.updatedAt,
    required this.status,
    required this.priority,
    required this.similarityScore,
    this.clusterMetadata,
    this.imageUrls,
    this.representativeImageUrl,
    this.radiusKm = 0.5, // Default 500m radius
    this.keywords,
    this.isActive = true,
  });

  // Convert to JSON for API calls
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'cluster_id': clusterId,
      'primary_report_id': primaryReportId,
      'report_ids': reportIds,
      'category': category,
      'center_latitude': centerLatitude,
      'center_longitude': centerLongitude,
      'cluster_title': clusterTitle,
      'cluster_description': clusterDescription,
      'report_count': reportCount,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'status': status,
      'priority': priority,
      'similarity_score': similarityScore,
      'cluster_metadata': clusterMetadata,
      'image_urls': imageUrls,
      'representative_image_url': representativeImageUrl,
      'radius_km': radiusKm,
      'keywords': keywords,
      'is_active': isActive,
    };
  }

  // Create from JSON
  factory ReportCluster.fromJson(Map<String, dynamic> json) {
    return ReportCluster(
      id: json['id'] ?? '',
      clusterId: json['cluster_id'] ?? '',
      primaryReportId: json['primary_report_id'] ?? '',
      reportIds: List<String>.from(json['report_ids'] ?? []),
      category: json['category'] ?? '',
      centerLatitude: (json['center_latitude'] ?? 0.0).toDouble(),
      centerLongitude: (json['center_longitude'] ?? 0.0).toDouble(),
      clusterTitle: json['cluster_title'] ?? '',
      clusterDescription: json['cluster_description'] ?? '',
      reportCount: json['report_count'] ?? 0,
      createdAt: DateTime.parse(json['created_at'] ?? DateTime.now().toIso8601String()),
      updatedAt: DateTime.parse(json['updated_at'] ?? DateTime.now().toIso8601String()),
      status: json['status'] ?? 'pending',
      priority: json['priority'] ?? 'medium',
      similarityScore: (json['similarity_score'] ?? 0.0).toDouble(),
      clusterMetadata: json['cluster_metadata'] != null 
        ? Map<String, dynamic>.from(json['cluster_metadata']) 
        : null,
      imageUrls: json['image_urls'] != null 
        ? List<String>.from(json['image_urls']) 
        : null,
      representativeImageUrl: json['representative_image_url'],
      radiusKm: (json['radius_km'] ?? 0.5).toDouble(),
      keywords: json['keywords'] != null 
        ? List<String>.from(json['keywords']) 
        : null,
      isActive: json['is_active'] ?? true,
    );
  }

  // Create from primary report
  factory ReportCluster.fromPrimaryReport({
    required String reportId,
    required String category,
    required double latitude,
    required double longitude,
    required String title,
    required String description,
    required String status,
    required String priority,
    String? imageUrl,
    List<String>? keywords,
  }) {
    final now = DateTime.now();
    final clusterId = 'cluster_${now.millisecondsSinceEpoch}';
    
    return ReportCluster(
      id: clusterId,
      clusterId: clusterId,
      primaryReportId: reportId,
      reportIds: [reportId],
      category: category,
      centerLatitude: latitude,
      centerLongitude: longitude,
      clusterTitle: title,
      clusterDescription: description,
      reportCount: 1,
      createdAt: now,
      updatedAt: now,
      status: status,
      priority: priority,
      similarityScore: 1.0,
      imageUrls: imageUrl != null ? [imageUrl] : null,
      representativeImageUrl: imageUrl,
      keywords: keywords,
    );
  }

  // Add report to cluster
  void addReport(String reportId, {String? imageUrl}) {
    if (!reportIds.contains(reportId)) {
      reportIds.add(reportId);
      reportCount = reportIds.length;
      updatedAt = DateTime.now();
      
      if (imageUrl != null) {
        imageUrls ??= [];
        if (!imageUrls!.contains(imageUrl)) {
          imageUrls!.add(imageUrl);
        }
        representativeImageUrl ??= imageUrl;
      }
    }
  }

  // Remove report from cluster
  void removeReport(String reportId) {
    reportIds.remove(reportId);
    reportCount = reportIds.length;
    updatedAt = DateTime.now();
    
    if (reportCount == 0) {
      isActive = false;
    }
  }

  // Update cluster center based on all reports
  void updateCenter(List<Map<String, double>> coordinates) {
    if (coordinates.isEmpty) return;
    
    double sumLat = 0;
    double sumLng = 0;
    
    for (final coord in coordinates) {
      sumLat += coord['latitude'] ?? 0;
      sumLng += coord['longitude'] ?? 0;
    }
    
    centerLatitude = sumLat / coordinates.length;
    centerLongitude = sumLng / coordinates.length;
    updatedAt = DateTime.now();
  }

  // Get cluster summary
  String getClusterSummary() {
    return '$clusterTitle (${reportCount} reports)';
  }

  // Check if cluster should be merged with another
  bool shouldMergeWith(ReportCluster other, {double maxDistance = 1.0}) {
    if (category != other.category) return false;
    if (!isActive || !other.isActive) return false;
    
    final distance = _calculateDistance(
      centerLatitude, centerLongitude,
      other.centerLatitude, other.centerLongitude,
    );
    
    return distance <= maxDistance;
  }

  // Calculate distance between two points in kilometers
  double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const double earthRadius = 6371; // Earth's radius in kilometers
    
    final double dLat = _degreesToRadians(lat2 - lat1);
    final double dLon = _degreesToRadians(lon2 - lon1);
    
    final double a = Math.sin(dLat / 2) * Math.sin(dLat / 2) +
        Math.cos(_degreesToRadians(lat1)) * Math.cos(_degreesToRadians(lat2)) *
        Math.sin(dLon / 2) * Math.sin(dLon / 2);
    
    final double c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
    
    return earthRadius * c;
  }

  double _degreesToRadians(double degrees) {
    return degrees * (Math.pi / 180);
  }

  @override
  String toString() {
    return 'ReportCluster{id: $id, title: $clusterTitle, count: $reportCount, active: $isActive}';
  }
}