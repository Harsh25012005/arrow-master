import 'dart:async';

import 'package:flutter/foundation.dart';

/// Privacy-safe analytics & crash reporting interface with a zero-dependency
/// [NoOpAnalyticsService] fallback so builds run cleanly without Firebase config.
abstract class AnalyticsService {
  const AnalyticsService();

  static AnalyticsService _instance = const NoOpAnalyticsService();
  static AnalyticsService get instance => _instance;

  static void configure(AnalyticsService service) {
    _instance = service;
  }

  Future<void> initialize({required bool collectionEnabled}) async {}

  Future<void> setCollectionEnabled(bool enabled) async {}

  void recordFlutterError(FlutterErrorDetails details) {}

  void recordPlatformError(Object error, StackTrace stack) {}

  void logEvent(String name, [Map<String, Object>? parameters]) {}

  void logTutorialStep({required int step, required String action}) {
    logEvent('tutorial_step', {'step': step, 'action': action});
  }

  void logLevelStart({
    required int level,
    required bool isDaily,
    required String difficulty,
  }) {
    logEvent('level_start', {
      'level': level,
      'is_daily': isDaily ? 1 : 0,
      'difficulty': difficulty,
    });
  }

  void logLevelWin({
    required int level,
    required int stars,
    required int heartsLost,
    required int durationSec,
    required bool isDaily,
  }) {
    logEvent('level_win', {
      'level': level,
      'stars': stars,
      'hearts_lost': heartsLost,
      'time_sec': durationSec,
      'is_daily': isDaily ? 1 : 0,
    });
  }

  void logLevelFail({required int level, required bool isDaily}) {
    logEvent('level_fail', {'level': level, 'is_daily': isDaily ? 1 : 0});
  }

  void logLevelQuit({required int level, required bool isDaily}) {
    logEvent('level_quit', {'level': level, 'is_daily': isDaily ? 1 : 0});
  }

  void logHintUsed({required String source, required int level}) {
    logEvent('hint_used', {'source': source, 'level': level});
  }

  void logReviveUsed({required String method, required int level}) {
    logEvent('revive_used', {'method': method, 'level': level});
  }

  void logPrizeRound({required int coinsWon, required int gemsWon}) {
    logEvent('prize_round', {'coins_won': coinsWon, 'gems_won': gemsWon});
  }

  void logShopPurchase({required String item, required String currency}) {
    logEvent('shop_purchase', {'item': item, 'currency': currency});
  }

  void logAdShown({required String adType, required String placement}) {
    logEvent('ad_shown', {'ad_type': adType, 'placement': placement});
  }

  void logAdRewarded({required String placement}) {
    logEvent('ad_rewarded', {'placement': placement});
  }

  void logAchievementUnlocked(String achievementId) {
    logEvent('achievement_unlocked', {'id': achievementId});
  }

  void logWorldMilestoneClaimed({
    required int worldIndex,
    required int starMilestone,
  }) {
    logEvent('world_milestone_claimed', {
      'world': worldIndex,
      'milestone_stars': starMilestone,
    });
  }
}

/// Safe default when Firebase config files are missing or telemetry is off.
class NoOpAnalyticsService extends AnalyticsService {
  const NoOpAnalyticsService();
}
