import 'dart:developer' as developer;
import 'dart:math' as Math;
import 'package:hive/hive.dart';
import '../models/report.dart';
import '../models/report_cluster.dart';

class ClusteringService {
  static ClusteringService? _instance;
  static ClusteringService get instance => _instance ??= ClusteringService._();
  ClusteringService._();

  Box<ReportCluster>? _clusterBox;
  bool _isInitialized = false;

  // Clustering parameters
  static const double DEFAULT_LOCATION_RADIUS_KM = 0.5; // 500 meters
  static const double DEFAULT_SIMILARITY_THRESHOLD = 0.7;
  static const int MIN_TEXT_LENGTH = 10;
  static const List<String> STOP_WORDS = [
    'the', 'a', 'an', 'and', 'or', 'but', 'in', 'on', 'at', 'to', 'for', 'of', 
    'with', 'by', 'is', 'are', 'was', 'were', 'be', 'been', 'have', 'has', 'had',
    'this', 'that', 'these', 'those'
  ];

  /// Initialize the clustering service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      developer.log('🔄 Initializing clustering service...');
      
      // Register adapter if not already registered
      if (!Hive.isAdapterRegistered(4)) {
        Hive.registerAdapter(ReportClusterAdapter());
      }

      // Open clusters box
      _clusterBox = await Hive.openBox<ReportCluster>('report_clusters');
      
      _isInitialized = true;
      developer.log('✅ Clustering service initialized successfully');
      developer.log('📊 Existing clusters in storage: ${_clusterBox!.length}');
      
    } catch (e, stackTrace) {
      developer.log('❌ Failed to initialize clustering service: $e');
      developer.log('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Process a new report and find or create clusters
  Future<ReportCluster?> processNewReport(Report report) async {
    if (!_isInitialized) await initialize();
    
    try {
      developer.log('🔍 Processing new report for clustering: ${report.title}');
      
      // Find similar clusters
      final similarClusters = await findSimilarClusters(report);
      
      if (similarClusters.isNotEmpty) {
        // Add to most similar cluster
        final bestCluster = similarClusters.first;
        await addReportToCluster(bestCluster, report);
        developer.log('✅ Added report to existing cluster: ${bestCluster.clusterTitle} (${bestCluster.reportCount} reports)');
        return bestCluster;
      } else {
        // Create new cluster
        final newCluster = await createNewCluster(report);
        developer.log('🆕 Created new cluster: ${newCluster.clusterTitle}');
        return newCluster;
      }
    } catch (e, stackTrace) {
      developer.log('❌ Error processing report for clustering: $e');
      developer.log('Stack trace: $stackTrace');
      return null;
    }
  }

  /// Find clusters similar to a given report
  Future<List<ReportCluster>> findSimilarClusters(Report report) async {
    if (!_isInitialized) await initialize();

    final allClusters = _clusterBox!.values.where((cluster) => 
      cluster.isActive && cluster.category == report.category.toString()
    ).toList();

    final similarClusters = <ClusterSimilarity>[];

    for (final cluster in allClusters) {
      final similarity = await calculateSimilarity(report, cluster);
      
      if (similarity.score >= DEFAULT_SIMILARITY_THRESHOLD) {
        similarClusters.add(similarity);
      }
    }

    // Sort by similarity score (highest first)
    similarClusters.sort((a, b) => b.score.compareTo(a.score));
    
    return similarClusters.map((cs) => cs.cluster).toList();
  }

  /// Calculate similarity between a report and a cluster
  Future<ClusterSimilarity> calculateSimilarity(Report report, ReportCluster cluster) async {
    double totalScore = 0.0;
    int factors = 0;

    // 1. Location similarity (weight: 40%)
    final locationScore = report.location != null ? calculateLocationSimilarity(
      report.location!.latitude, report.location!.longitude,
      cluster.centerLatitude, cluster.centerLongitude
    ) : 0.0;
    totalScore += locationScore * 0.4;
    factors++;

    // 2. Category match (weight: 20%)
    final categoryScore = report.category.toString() == cluster.category ? 1.0 : 0.0;
    totalScore += categoryScore * 0.2;
    factors++;

    // 3. Text similarity (weight: 25%)
    final textScore = calculateTextSimilarity(
      report.title + ' ' + report.description,
      cluster.clusterTitle + ' ' + cluster.clusterDescription
    );
    totalScore += textScore * 0.25;
    factors++;

    // 4. Priority and status consideration (weight: 10%)
    final priorityScore = calculatePriorityStatusSimilarity(
      report.priority.toString(), report.status.toString(),
      cluster.priority, cluster.status
    );
    totalScore += priorityScore * 0.1;
    factors++;

    // 5. Temporal proximity (weight: 5%)
    final timeScore = calculateTemporalSimilarity(report.createdAt, cluster.createdAt);
    totalScore += timeScore * 0.05;
    factors++;

    final finalScore = factors > 0 ? totalScore : 0.0;

    return ClusterSimilarity(
      cluster: cluster,
      score: finalScore,
      locationScore: locationScore,
      textScore: textScore,
      categoryScore: categoryScore,
    );
  }

  /// Calculate location-based similarity
  double calculateLocationSimilarity(double lat1, double lon1, double lat2, double lon2) {
    final distance = calculateDistance(lat1, lon1, lat2, lon2);
    
    if (distance <= DEFAULT_LOCATION_RADIUS_KM) {
      // Linear decay within radius
      return 1.0 - (distance / DEFAULT_LOCATION_RADIUS_KM);
    }
    
    return 0.0;
  }

  /// Calculate text similarity using simple keyword matching
  double calculateTextSimilarity(String text1, String text2) {
    final keywords1 = extractKeywords(text1);
    final keywords2 = extractKeywords(text2);
    
    if (keywords1.isEmpty || keywords2.isEmpty) return 0.0;
    
    final commonKeywords = keywords1.intersection(keywords2);
    final totalKeywords = keywords1.union(keywords2);
    
    return totalKeywords.isNotEmpty ? commonKeywords.length / totalKeywords.length : 0.0;
  }

  /// Calculate priority and status similarity
  double calculatePriorityStatusSimilarity(String priority1, String status1, String priority2, String status2) {
    double score = 0.0;
    
    // Priority similarity (higher weight)
    if (priority1 == priority2) score += 0.7;
    
    // Status similarity
    if (status1 == status2) score += 0.3;
    
    return score;
  }

  /// Calculate temporal similarity
  double calculateTemporalSimilarity(DateTime time1, DateTime time2) {
    final difference = time1.difference(time2).abs();
    final daysDiff = difference.inDays;
    
    if (daysDiff <= 1) return 1.0;
    if (daysDiff <= 7) return 0.7;
    if (daysDiff <= 30) return 0.3;
    
    return 0.1;
  }

  /// Extract keywords from text
  Set<String> extractKeywords(String text) {
    final words = text.toLowerCase()
        .replaceAll(RegExp(r'[^\w\s]'), ' ')
        .split(RegExp(r'\s+'))
        .where((word) => word.length >= 3 && !STOP_WORDS.contains(word))
        .toSet();
    
    return words;
  }

  /// Create a new cluster from a report
  Future<ReportCluster> createNewCluster(Report report) async {
    final cluster = ReportCluster.fromPrimaryReport(
      reportId: report.id,
      category: report.category.toString(),
      latitude: report.location?.latitude ?? 0.0,
      longitude: report.location?.longitude ?? 0.0,
      title: report.title,
      description: report.description,
      status: report.status.toString(),
      priority: report.priority.toString(),
      imageUrl: report.imageUrls.isNotEmpty ? report.imageUrls.first : null,
      keywords: extractKeywords(report.title + ' ' + report.description).toList(),
    );

    await _clusterBox!.put(cluster.id, cluster);
    return cluster;
  }

  /// Add a report to an existing cluster
  Future<void> addReportToCluster(ReportCluster cluster, Report report) async {
    cluster.addReport(
      report.id,
      imageUrl: report.imageUrls.isNotEmpty ? report.imageUrls.first : null,
    );

    // Update cluster metadata
    cluster.clusterMetadata ??= {};
    cluster.clusterMetadata!['last_report_added'] = report.id;
    cluster.clusterMetadata!['last_updated'] = DateTime.now().toIso8601String();

    // Update keywords
    final newKeywords = extractKeywords(report.title + ' ' + report.description);
    cluster.keywords ??= [];
    for (final keyword in newKeywords) {
      if (!cluster.keywords!.contains(keyword)) {
        cluster.keywords!.add(keyword);
      }
    }

    await _clusterBox!.put(cluster.id, cluster);
  }

  /// Get all active clusters
  Future<List<ReportCluster>> getAllClusters() async {
    if (!_isInitialized) await initialize();
    
    return _clusterBox!.values.where((cluster) => cluster.isActive).toList()
      ..sort((a, b) => b.reportCount.compareTo(a.reportCount));
  }

  /// Get clusters by category
  Future<List<ReportCluster>> getClustersByCategory(String category) async {
    if (!_isInitialized) await initialize();
    
    return _clusterBox!.values
        .where((cluster) => cluster.isActive && cluster.category == category)
        .toList()
      ..sort((a, b) => b.reportCount.compareTo(a.reportCount));
  }

  /// Get cluster by ID
  Future<ReportCluster?> getClusterById(String clusterId) async {
    if (!_isInitialized) await initialize();
    
    return _clusterBox!.get(clusterId);
  }

  /// Merge two clusters
  Future<ReportCluster?> mergeClusters(ReportCluster cluster1, ReportCluster cluster2) async {
    if (!_isInitialized) await initialize();

    try {
      // Determine which cluster to keep (higher report count)
      final primaryCluster = cluster1.reportCount >= cluster2.reportCount ? cluster1 : cluster2;
      final secondaryCluster = cluster1.reportCount >= cluster2.reportCount ? cluster2 : cluster1;

      // Merge report IDs
      for (final reportId in secondaryCluster.reportIds) {
        primaryCluster.addReport(reportId);
      }

      // Merge image URLs
      if (secondaryCluster.imageUrls != null) {
        primaryCluster.imageUrls ??= [];
        for (final imageUrl in secondaryCluster.imageUrls!) {
          if (!primaryCluster.imageUrls!.contains(imageUrl)) {
            primaryCluster.imageUrls!.add(imageUrl);
          }
        }
      }

      // Merge keywords
      if (secondaryCluster.keywords != null) {
        primaryCluster.keywords ??= [];
        for (final keyword in secondaryCluster.keywords!) {
          if (!primaryCluster.keywords!.contains(keyword)) {
            primaryCluster.keywords!.add(keyword);
          }
        }
      }

      // Update cluster center (recalculate based on all reports)
      // This would require report coordinates - simplified for now
      primaryCluster.updatedAt = DateTime.now();

      // Deactivate secondary cluster
      secondaryCluster.isActive = false;

      // Save changes
      await _clusterBox!.put(primaryCluster.id, primaryCluster);
      await _clusterBox!.put(secondaryCluster.id, secondaryCluster);

      developer.log('✅ Merged clusters: ${primaryCluster.clusterTitle} (${primaryCluster.reportCount} reports)');
      return primaryCluster;

    } catch (e) {
      developer.log('❌ Error merging clusters: $e');
      return null;
    }
  }

  /// Calculate distance between two points in kilometers
  double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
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

  /// Clean up inactive clusters
  Future<void> cleanupInactiveClusters() async {
    if (!_isInitialized) await initialize();

    final inactiveClusters = _clusterBox!.values
        .where((cluster) => !cluster.isActive || cluster.reportCount == 0)
        .toList();

    for (final cluster in inactiveClusters) {
      await _clusterBox!.delete(cluster.id);
    }

    developer.log('🧹 Cleaned up ${inactiveClusters.length} inactive clusters');
  }

  /// Get clustering statistics
  Map<String, dynamic> getClusteringStats() {
    if (!_isInitialized) return {};

    final clusters = _clusterBox!.values.where((c) => c.isActive).toList();
    final totalReports = clusters.fold<int>(0, (sum, cluster) => sum + cluster.reportCount);
    
    return {
      'total_clusters': clusters.length,
      'total_reports': totalReports,
      'average_reports_per_cluster': clusters.isNotEmpty ? totalReports / clusters.length : 0,
      'largest_cluster_size': clusters.isNotEmpty ? clusters.map((c) => c.reportCount).reduce(Math.max) : 0,
      'categories': clusters.map((c) => c.category).toSet().toList(),
    };
  }
}

/// Helper class for cluster similarity scoring
class ClusterSimilarity {
  final ReportCluster cluster;
  final double score;
  final double locationScore;
  final double textScore;
  final double categoryScore;

  ClusterSimilarity({
    required this.cluster,
    required this.score,
    required this.locationScore,
    required this.textScore,
    required this.categoryScore,
  });

  @override
  String toString() {
    return 'ClusterSimilarity{cluster: ${cluster.clusterTitle}, score: ${score.toStringAsFixed(3)}}';
  }
}