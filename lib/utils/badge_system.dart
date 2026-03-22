import 'package:flutter/material.dart';

/// Badge tier definition
class BadgeTier {
  final String name;
  final String emoji;
  final int minPoints;
  final int maxPoints;
  final Color color;
  final int stars;

  const BadgeTier({
    required this.name,
    required this.emoji,
    required this.minPoints,
    required this.maxPoints,
    required this.color,
    required this.stars,
  });

  String get starText => '⭐' * stars;
}

/// Society Reward Badge System
class BadgeSystem {
  static const List<BadgeTier> tiers = [
    BadgeTier(
      name: 'Bronze Reporter',
      emoji: '🥉',
      minPoints: 0,
      maxPoints: 200,
      color: Color(0xFFCD7F32),
      stars: 1,
    ),
    BadgeTier(
      name: 'Silver Citizen',
      emoji: '🥈',
      minPoints: 201,
      maxPoints: 500,
      color: Color(0xFFC0C0C0),
      stars: 2,
    ),
    BadgeTier(
      name: 'Gold Contributor',
      emoji: '🥇',
      minPoints: 501,
      maxPoints: 1000,
      color: Color(0xFFFFD700),
      stars: 3,
    ),
    BadgeTier(
      name: 'Platinum Leader',
      emoji: '💎',
      minPoints: 1001,
      maxPoints: 1999,
      color: Color(0xFFE5E4E2),
      stars: 4,
    ),
    BadgeTier(
      name: 'Diamond Hero',
      emoji: '🔷',
      minPoints: 2000,
      maxPoints: 999999,
      color: Color(0xFF00E5FF),
      stars: 5,
    ),
  ];

  /// Get badge for given points
  static BadgeTier getBadgeForPoints(int points) {
    if (points <= 0) return tiers[0];

    for (final tier in tiers) {
      if (points >= tier.minPoints && points <= tier.maxPoints) {
        return tier;
      }
    }

    return tiers.last;
  }

  /// Get next badge tier
  static BadgeTier? getNextBadge(int currentPoints) {
    final currentBadge = getBadgeForPoints(currentPoints);
    final currentIndex = tiers.indexOf(currentBadge);

    if (currentIndex < tiers.length - 1) {
      return tiers[currentIndex + 1];
    }

    return null; // Already at max tier
  }

  /// Get progress to next badge (0.0 to 1.0)
  static double getProgressToNextBadge(int currentPoints) {
    final currentBadge = getBadgeForPoints(currentPoints);
    final nextBadge = getNextBadge(currentPoints);

    if (nextBadge == null) {
      return 1.0; // Already at max
    }

    final pointsInCurrentTier = currentPoints - currentBadge.minPoints;
    final totalPointsNeeded =
        currentBadge.maxPoints - currentBadge.minPoints + 1;

    return pointsInCurrentTier / totalPointsNeeded;
  }

  /// Get points needed for next badge
  static int getPointsToNextBadge(int currentPoints) {
    final nextBadge = getNextBadge(currentPoints);

    if (nextBadge == null) {
      return 0; // Already at max
    }

    return nextBadge.minPoints - currentPoints;
  }

  /// Build badge widget
  static Widget buildBadgeWidget({
    required int points,
    double size = 40,
    bool showLabel = true,
  }) {
    final badge = getBadgeForPoints(points);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: badge.color.withOpacity(0.2),
            shape: BoxShape.circle,
            border: Border.all(color: badge.color, width: 2),
          ),
          child: Center(
            child: Text(badge.emoji, style: TextStyle(fontSize: size * 0.5)),
          ),
        ),
        if (showLabel) ...[
          const SizedBox(height: 4),
          Text(
            badge.name,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: badge.color,
            ),
          ),
        ],
      ],
    );
  }
}
