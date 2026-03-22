import 'package:flutter/material.dart';

class AppConstants {
  // App Configuration
  static const String appName = 'CivicVoice';
  static const String appVersion = '1.0.0';

  // Priority System Points
  static const int highPriorityPoints = 20;
  static const int mediumPriorityPoints = 15;
  static const int lowPriorityPoints = 10;
  static const int rewardThreshold = 100;

  // Emergency System Configuration
  static const List<String> emergencyKeywords = [
    'fire',
    'fires',
    'burning',
    'flame',
    'smoke',
    'gas leak',
    'gas',
    'explosion',
    'blast',
    'bomb',
    'flood',
    'flooding',
    'water overflow',
    'drowning',
    'accident',
    'emergency',
    'urgent',
    'danger',
    'collapse',
    'collapsed',
    'building down',
    'electric shock',
    'electrocution',
    'power line down',
    'chemical spill',
    'toxic',
    'poison',
    'hazardous',
    'medical emergency',
    'heart attack',
    'unconscious',
  ];

  static const String emergencySmsTemplate = """
🚨 CIVIC EMERGENCY ALERT 🚨

Issue: {{issue}}
Location: {{location}}
Reported by: {{reporter}}
Time: {{timestamp}}

IMMEDIATE ACTION REQUIRED!
View details: {{url}}
""";

  // Location
  static const double nearbyRadiusKm = 10.0;

  // UI Constants
  static const double cardBorderRadius = 16.0;
  static const double buttonBorderRadius = 12.0;
  static const double defaultPadding = 16.0;
  static const double smallPadding = 8.0;
  static const double largePadding = 24.0;

  // Animation Durations
  static const Duration fastAnimation = Duration(milliseconds: 200);
  static const Duration normalAnimation = Duration(milliseconds: 300);
  static const Duration slowAnimation = Duration(milliseconds: 500);

  // API Configuration
  static const String openAiApiKey =
      'your-openai-api-key'; // Replace with actual key
  static const String openAiBaseUrl = 'https://api.openai.com/v1';
}

enum ReportStatus { submitted, underReview, inProgress, resolved, rejected }

enum ReportPriority { high, medium, low }

enum ReportCategory {
  infrastructure,
  utilities,
  water,
  sanitation,
  traffic,
  environment,
  security,
  publicSpaces,
  transport,
  roadProblems,
  other,
}

enum Priority { low, medium, high, urgent, emergency }

// Department enum with 8 departments
enum Department {
  waterResources,
  powerEnergy,
  healthSanitation,
  transportTraffic,
  lawOrder,
  environment,
  publicWorks,
  ruralUrbanDevelopment,
}

extension DepartmentExtension on Department {
  String get displayName {
    switch (this) {
      case Department.waterResources:
        return 'Water Supply & Sewerage Department';
      case Department.powerEnergy:
        return 'Electricity Department';
      case Department.healthSanitation:
        return 'Public Health Department';
      case Department.transportTraffic:
        return 'Traffic Department';
      case Department.lawOrder:
        return 'Law & Order (Police) Department';
      case Department.environment:
        return 'Environment & Parks Department';
      case Department.publicWorks:
        return 'Public Works Department (PWD)';
      case Department.ruralUrbanDevelopment:
        return 'Sanitation & Waste Management Department';
    }
  }

  // Department theme colors
  Color get primaryColor {
    switch (this) {
      case Department.waterResources:
        return const Color(0xFF0284C7); // Blue
      case Department.powerEnergy:
        return const Color(0xFFF59E0B); // Amber
      case Department.healthSanitation:
        return const Color(0xFF10B981); // Green
      case Department.transportTraffic:
        return const Color(0xFFEF4444); // Red
      case Department.lawOrder:
        return const Color(0xFF7C3AED); // Purple
      case Department.environment:
        return const Color(0xFF059669); // Emerald
      case Department.publicWorks:
        return const Color(0xFF6366F1); // Indigo
      case Department.ruralUrbanDevelopment:
        return const Color(0xFFD97706); // Orange
    }
  }

  Color get accentColor {
    switch (this) {
      case Department.waterResources:
        return const Color(0xFF0EA5E9); // Light Blue
      case Department.powerEnergy:
        return const Color(0xFFFCD34D); // Light Amber
      case Department.healthSanitation:
        return const Color(0xFF34D399); // Light Green
      case Department.transportTraffic:
        return const Color(0xFFF87171); // Light Red
      case Department.lawOrder:
        return const Color(0xFFA78BFA); // Light Purple
      case Department.environment:
        return const Color(0xFF34D399); // Light Emerald
      case Department.publicWorks:
        return const Color(0xFF818CF8); // Light Indigo
      case Department.ruralUrbanDevelopment:
        return const Color(0xFFFB923C); // Light Orange
    }
  }

  Color get backgroundColor {
    switch (this) {
      case Department.waterResources:
        return const Color(0xFF0284C7).withOpacity(0.1);
      case Department.powerEnergy:
        return const Color(0xFFF59E0B).withOpacity(0.1);
      case Department.healthSanitation:
        return const Color(0xFF10B981).withOpacity(0.1);
      case Department.transportTraffic:
        return const Color(0xFFEF4444).withOpacity(0.1);
      case Department.lawOrder:
        return const Color(0xFF7C3AED).withOpacity(0.1);
      case Department.environment:
        return const Color(0xFF059669).withOpacity(0.1);
      case Department.publicWorks:
        return const Color(0xFF6366F1).withOpacity(0.1);
      case Department.ruralUrbanDevelopment:
        return const Color(0xFFD97706).withOpacity(0.1);
    }
  }

  String get icon {
    switch (this) {
      case Department.waterResources:
        return '💧';
      case Department.powerEnergy:
        return '⚡';
      case Department.healthSanitation:
        return '🏥';
      case Department.transportTraffic:
        return '🚦';
      case Department.lawOrder:
        return '🚔';
      case Department.environment:
        return '🌳';
      case Department.publicWorks:
        return '🏗️';
      case Department.ruralUrbanDevelopment:
        return '🗑️';
    }
  }

  // Convert string to Department
  static Department? fromString(String? value) {
    if (value == null) return null;
    final normalizedInput = value.toLowerCase().replaceAll(
      RegExp(r'[^a-z0-9]'),
      '',
    );

    const aliasMap = <String, Department>{
      'water': Department.waterResources,
      'waterdepartment': Department.waterResources,
      'watersupply': Department.waterResources,
      'sewerage': Department.waterResources,
      'electricity': Department.powerEnergy,
      'electricitydepartment': Department.powerEnergy,
      'power': Department.powerEnergy,
      'energy': Department.powerEnergy,
      'health': Department.healthSanitation,
      'publichealth': Department.healthSanitation,
      'sanitation': Department.ruralUrbanDevelopment,
      'waste': Department.ruralUrbanDevelopment,
      'wastemanagement': Department.ruralUrbanDevelopment,
      'traffic': Department.transportTraffic,
      'transport': Department.transportTraffic,
      'transportation': Department.transportTraffic,
      'laworder': Department.lawOrder,
      'police': Department.lawOrder,
      'environment': Department.environment,
      'parks': Department.environment,
      'publicworks': Department.publicWorks,
      'pwd': Department.publicWorks,
      'infrastructure': Department.publicWorks,
      'ruralurban': Department.ruralUrbanDevelopment,
      'ruralurbandevelopment': Department.ruralUrbanDevelopment,
    };

    final directAlias = aliasMap[normalizedInput];
    if (directAlias != null) {
      return directAlias;
    }

    for (final entry in aliasMap.entries) {
      if (normalizedInput.contains(entry.key)) {
        return entry.value;
      }
    }

    for (var dept in Department.values) {
      final normalizedDepartment = dept.displayName.toLowerCase().replaceAll(
        RegExp(r'[^a-z0-9]'),
        '',
      );
      if (normalizedInput.contains(normalizedDepartment) ||
          normalizedDepartment.contains(normalizedInput)) {
        return dept;
      }
    }
    return null;
  }
}

extension ReportStatusExtension on ReportStatus {
  String get displayName {
    switch (this) {
      case ReportStatus.submitted:
        return 'Submitted';
      case ReportStatus.underReview:
        return 'Under Review';
      case ReportStatus.inProgress:
        return 'Work Started';
      case ReportStatus.resolved:
        return 'Resolved';
      case ReportStatus.rejected:
        return 'Rejected';
    }
  }

  Color get color {
    switch (this) {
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
}

extension ReportPriorityExtension on ReportPriority {
  String get displayName {
    switch (this) {
      case ReportPriority.high:
        return 'High Priority';
      case ReportPriority.medium:
        return 'Medium Priority';
      case ReportPriority.low:
        return 'Low Priority';
    }
  }

  Color get color {
    switch (this) {
      case ReportPriority.high:
        return Colors.red;
      case ReportPriority.medium:
        return Colors.orange;
      case ReportPriority.low:
        return Colors.green;
    }
  }

  int get points {
    switch (this) {
      case ReportPriority.high:
        return AppConstants.highPriorityPoints;
      case ReportPriority.medium:
        return AppConstants.mediumPriorityPoints;
      case ReportPriority.low:
        return AppConstants.lowPriorityPoints;
    }
  }
}

extension ReportCategoryExtension on ReportCategory {
  String get displayName {
    switch (this) {
      case ReportCategory.infrastructure:
        return 'Infrastructure';
      case ReportCategory.utilities:
        return 'Utilities';
      case ReportCategory.sanitation:
        return 'Sanitation & Waste';
      case ReportCategory.water:
        return 'Water Supply';
      case ReportCategory.traffic:
        return 'Traffic & Roads';
      case ReportCategory.environment:
        return 'Environment';
      case ReportCategory.security:
        return 'Public Safety';
      case ReportCategory.publicSpaces:
        return 'Public Spaces';
      case ReportCategory.transport:
        return 'Public Transport';
      case ReportCategory.roadProblems:
        return 'Road Problems';
      case ReportCategory.other:
        return 'Other';
    }
  }

  IconData get icon {
    switch (this) {
      case ReportCategory.infrastructure:
        return Icons.engineering;
      case ReportCategory.utilities:
        return Icons.lightbulb;
      case ReportCategory.sanitation:
        return Icons.delete;
      case ReportCategory.water:
        return Icons.water_drop;
      case ReportCategory.traffic:
        return Icons.route;
      case ReportCategory.environment:
        return Icons.eco;
      case ReportCategory.security:
        return Icons.security;
      case ReportCategory.publicSpaces:
        return Icons.park;
      case ReportCategory.transport:
        return Icons.directions_bus;
      case ReportCategory.roadProblems:
        return Icons.terrain;
      case ReportCategory.other:
        return Icons.category;
    }
  }
}

extension PriorityExtension on Priority {
  String get displayName {
    switch (this) {
      case Priority.low:
        return 'Low';
      case Priority.medium:
        return 'Medium';
      case Priority.high:
        return 'High';
      case Priority.urgent:
        return 'Urgent';
      case Priority.emergency:
        return '🚨 EMERGENCY';
    }
  }

  Color get color {
    switch (this) {
      case Priority.low:
        return Colors.green;
      case Priority.medium:
        return Colors.orange;
      case Priority.high:
        return Colors.red;
      case Priority.urgent:
        return Colors.purple;
      case Priority.emergency:
        return const Color(0xFFFF0000); // Bright red for emergency
    }
  }

  IconData get icon {
    switch (this) {
      case Priority.low:
        return Icons.arrow_downward;
      case Priority.medium:
        return Icons.remove;
      case Priority.high:
        return Icons.arrow_upward;
      case Priority.urgent:
        return Icons.priority_high;
      case Priority.emergency:
        return Icons.emergency;
    }
  }

  int get points {
    switch (this) {
      case Priority.low:
        return AppConstants.lowPriorityPoints;
      case Priority.medium:
        return AppConstants.mediumPriorityPoints;
      case Priority.high:
        return AppConstants.highPriorityPoints;
      case Priority.urgent:
        return 30;
      case Priority.emergency:
        return 50; // Highest points for emergency reports
    }
  }

  bool get isEmergency => this == Priority.emergency;
}

// Helper classes for backward compatibility
class ReportCategoryHelper {
  static String getDisplayName(ReportCategory category) => category.displayName;
  static IconData getIcon(ReportCategory category) => category.icon;
}

class PriorityHelper {
  static String getDisplayName(Priority priority) => priority.displayName;
  static Color getColor(Priority priority) => priority.color;
  static IconData getIcon(Priority priority) => priority.icon;
  static int getPoints(Priority priority) => priority.points;
}
