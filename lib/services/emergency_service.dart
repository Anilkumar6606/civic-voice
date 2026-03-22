import 'package:flutter/foundation.dart';
import '../utils/constants.dart';
import '../models/report.dart';

class EmergencyService {
  static const double _emergencyConfidenceThreshold = 0.7;
  
  /// Analyzes a report's content to determine if it's an emergency
  static EmergencyAnalysis analyzeReport({
    required String title,
    required String description,
    ReportCategory? category,
  }) {
    final combinedText = '$title $description'.toLowerCase();
    final words = combinedText.split(RegExp(r'\s+'));
    
    // Check for emergency keywords
    final foundKeywords = <String>[];
    double emergencyScore = 0.0;
    
    for (final keyword in AppConstants.emergencyKeywords) {
      if (combinedText.contains(keyword.toLowerCase())) {
        foundKeywords.add(keyword);
        
        // Weight keywords differently based on severity
        double keywordWeight = _getKeywordWeight(keyword);
        emergencyScore += keywordWeight;
      }
    }
    
    // Additional scoring based on category
    if (category != null) {
      emergencyScore += _getCategoryEmergencyWeight(category);
    }
    
    // Normalize score (max possible score consideration)
    emergencyScore = (emergencyScore / 3.0).clamp(0.0, 1.0);
    
    final isEmergency = emergencyScore >= _emergencyConfidenceThreshold;
    final priority = _determinePriority(emergencyScore, foundKeywords);
    
    if (kDebugMode) {
      print('🚨 Emergency Analysis:');
      print('   Text: $combinedText');
      print('   Keywords found: $foundKeywords');
      print('   Emergency Score: ${emergencyScore.toStringAsFixed(2)}');
      print('   Is Emergency: $isEmergency');
      print('   Priority: ${priority.displayName}');
    }
    
    return EmergencyAnalysis(
      isEmergency: isEmergency,
      confidence: emergencyScore,
      detectedKeywords: foundKeywords,
      suggestedPriority: priority,
      recommendations: _generateRecommendations(foundKeywords, emergencyScore),
    );
  }
  
  /// Gets weight for specific emergency keywords
  static double _getKeywordWeight(String keyword) {
    // Critical emergency keywords
    const criticalKeywords = [
      'fire', 'explosion', 'gas leak', 'collapse', 
      'drowning', 'medical emergency', 'bomb'
    ];
    
    // High emergency keywords
    const highKeywords = [
      'burning', 'flood', 'accident', 'toxic', 
      'electric shock', 'chemical spill'
    ];
    
    if (criticalKeywords.any((k) => keyword.toLowerCase().contains(k))) {
      return 1.0;
    } else if (highKeywords.any((k) => keyword.toLowerCase().contains(k))) {
      return 0.7;
    } else {
      return 0.4;
    }
  }
  
  /// Gets emergency weight based on report category
  static double _getCategoryEmergencyWeight(ReportCategory category) {
    switch (category) {
      case ReportCategory.security:
        return 0.3;
      case ReportCategory.infrastructure:
        return 0.2;
      case ReportCategory.utilities:
        return 0.2;
      case ReportCategory.environment:
        return 0.15;
      default:
        return 0.1;
    }
  }
  
  /// Determines priority based on emergency score and keywords
  static Priority _determinePriority(double score, List<String> keywords) {
    if (score >= 0.9) return Priority.emergency;
    if (score >= 0.7) return Priority.urgent;
    if (score >= 0.5) return Priority.high;
    if (score >= 0.3) return Priority.medium;
    return Priority.low;
  }
  
  /// Generates recommendations based on emergency analysis
  static List<String> _generateRecommendations(List<String> keywords, double score) {
    final recommendations = <String>[];
    
    if (score >= 0.7) {
      recommendations.add('🚨 This appears to be an emergency situation');
      recommendations.add('📞 Consider contacting local emergency services immediately');
      recommendations.add('🏃‍♂️ Ensure personal safety first');
    }
    
    // Specific recommendations based on keywords
    if (keywords.any((k) => k.contains('fire') || k.contains('burning'))) {
      recommendations.add('🔥 Fire Emergency: Call fire department immediately');
      recommendations.add('🚨 Evacuate the area if safe to do so');
    }
    
    if (keywords.any((k) => k.contains('gas'))) {
      recommendations.add('⚠️ Gas Leak: Avoid flames, sparks, and electrical switches');
      recommendations.add('🌪️ Ventilate the area if possible');
    }
    
    if (keywords.any((k) => k.contains('flood'))) {
      recommendations.add('🌊 Flooding: Move to higher ground');
      recommendations.add('⚡ Avoid electrical equipment in water');
    }
    
    if (keywords.any((k) => k.contains('medical'))) {
      recommendations.add('🏥 Medical Emergency: Call ambulance services');
      recommendations.add('🩺 Provide first aid if trained');
    }
    
    if (recommendations.isEmpty && score >= 0.5) {
      recommendations.add('⚠️ High priority issue requiring immediate attention');
    }
    
    return recommendations;
  }
  
  /// Creates emergency alert content for notifications
  static Map<String, String> createEmergencyAlert({
    required Report report,
    required String reporterName,
  }) {
    final alertTitle = '🚨 EMERGENCY ALERT';
    final alertBody = 'Emergency reported: ${report.title}\nLocation: ${report.address}';
    
    final smsContent = AppConstants.emergencySmsTemplate
        .replaceAll('{{issue}}', report.title)
        .replaceAll('{{location}}', report.address)
        .replaceAll('{{reporter}}', reporterName)
        .replaceAll('{{timestamp}}', DateTime.now().toString())
        .replaceAll('{{url}}', 'https://civicvoice.app/reports/${report.id}');
    
    return {
      'title': alertTitle,
      'body': alertBody,
      'sms': smsContent,
    };
  }
}

/// Result of emergency analysis
class EmergencyAnalysis {
  final bool isEmergency;
  final double confidence;
  final List<String> detectedKeywords;
  final Priority suggestedPriority;
  final List<String> recommendations;
  
  const EmergencyAnalysis({
    required this.isEmergency,
    required this.confidence,
    required this.detectedKeywords,
    required this.suggestedPriority,
    required this.recommendations,
  });
  
  Map<String, dynamic> toMap() {
    return {
      'isEmergency': isEmergency,
      'confidence': confidence,
      'detectedKeywords': detectedKeywords,
      'suggestedPriority': suggestedPriority.toString(),
      'recommendations': recommendations,
    };
  }
  
  factory EmergencyAnalysis.fromMap(Map<String, dynamic> map) {
    return EmergencyAnalysis(
      isEmergency: map['isEmergency'] ?? false,
      confidence: (map['confidence'] ?? 0.0).toDouble(),
      detectedKeywords: List<String>.from(map['detectedKeywords'] ?? []),
      suggestedPriority: Priority.values.firstWhere(
        (p) => p.toString() == map['suggestedPriority'],
        orElse: () => Priority.medium,
      ),
      recommendations: List<String>.from(map['recommendations'] ?? []),
    );
  }
  
  @override
  String toString() {
    return 'EmergencyAnalysis(isEmergency: $isEmergency, confidence: ${confidence.toStringAsFixed(2)}, keywords: $detectedKeywords)';
  }
}

/// Emergency log entry for tracking response times
class EmergencyLog {
  final String id;
  final String reportId;
  final String userId;
  final DateTime detectedAt;
  final DateTime? acknowledgedAt;
  final DateTime? resolvedAt;
  final EmergencyAnalysis analysis;
  final List<String> notificationsSent;
  final String? assignedResponder;
  
  EmergencyLog({
    required this.id,
    required this.reportId,
    required this.userId,
    required this.detectedAt,
    this.acknowledgedAt,
    this.resolvedAt,
    required this.analysis,
    this.notificationsSent = const [],
    this.assignedResponder,
  });
  
  Duration? get responseTime {
    if (acknowledgedAt != null) {
      return acknowledgedAt!.difference(detectedAt);
    }
    return null;
  }
  
  Duration? get resolutionTime {
    if (resolvedAt != null) {
      return resolvedAt!.difference(detectedAt);
    }
    return null;
  }
  
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'report_id': reportId,
      'user_id': userId,
      'detected_at': detectedAt.toIso8601String(),
      'acknowledged_at': acknowledgedAt?.toIso8601String(),
      'resolved_at': resolvedAt?.toIso8601String(),
      'analysis': analysis.toMap(),
      'notifications_sent': notificationsSent,
      'assigned_responder': assignedResponder,
    };
  }
  
  factory EmergencyLog.fromMap(Map<String, dynamic> map) {
    return EmergencyLog(
      id: map['id'],
      reportId: map['report_id'],
      userId: map['user_id'],
      detectedAt: DateTime.parse(map['detected_at']),
      acknowledgedAt: map['acknowledged_at'] != null 
          ? DateTime.parse(map['acknowledged_at']) 
          : null,
      resolvedAt: map['resolved_at'] != null 
          ? DateTime.parse(map['resolved_at']) 
          : null,
      analysis: EmergencyAnalysis.fromMap(map['analysis']),
      notificationsSent: List<String>.from(map['notifications_sent'] ?? []),
      assignedResponder: map['assigned_responder'],
    );
  }
}