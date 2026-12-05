import 'dart:async';

import 'package:flutter/material.dart';

import '../config/ads_config.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'analytics_service.dart';

/// Placement tags recorded in analytics when showing ads.
enum AdPlacement {
  freeHint,
  prizeMultiplyX3,
  shopFreeGift,
  shopFreeKey,
  shopFreeGems,
  doubleCoins,
  luckySpin,
  levelFailedRevive,
  levelCompleteInterstitial,
}

enum AdShowStatus { rewarded, dismissedWithoutReward, notReady }

/// Platform-agnostic ad abstraction so [MockAdService] (debug/test) and
/// [AdMobAdService] (production `google_mobile_ads`) can be swapped cleanly via
/// [AdsConfig.useRealAds].
abstract class AdService {
  static AdService _instance = MockAdService.instance;
  static AdService get instance => _instance;

  static void configure(AdService service) {
    _instance = service;
  }

  DateTime? _lastInterstitialAt;
  int _winsSinceInterstitial = 0;

  bool get isPrivacyOptionsAvailable => false;

  Future<void> initialize({bool testEnvironment = false});

  Future<void> preloadRewarded();

  Future<void> preloadInterstitial();

  /// Shows a rewarded ad. Only grants reward when status == [AdShowStatus.rewarded].
  Future<AdShowStatus> showRewardedAd(
    BuildContext context, {
    required AdPlacement placement,
    bool bypassWhenRemoveAds = false,
  });

  /// Shows an interstitial after completing a level ONLY when:
  /// - [removeAds] is false
  /// - [isTutorial] is false
  /// - level succeeded (caller only invokes on win)
  /// - [levelNumber] >= 8
  /// - Every 3 completed levels
  /// - At least 90s elapsed since the last interstitial
  Future<bool> maybeShowInterstitialAfterWin({
    required int levelNumber,
    required bool removeAds,
    required bool isTutorial,
  }) async {
    if (removeAds || isTutorial) return false;
    if (levelNumber < AdsConfig.minLevelForInterstitial) return false;

    _winsSinceInterstitial++;
    if (_winsSinceInterstitial < AdsConfig.levelsPerInterstitial) return false;

    final now = DateTime.now();
    if (_lastInterstitialAt != null &&
        now.difference(_lastInterstitialAt!) < AdsConfig.interstitialCooldown) {
      return false;
    }

    final shown = await showInterstitialInternal();
    if (shown) {
      _winsSinceInterstitial = 0;
      _lastInterstitialAt = now;
      AnalyticsService.instance.logAdShown(
        adType: 'interstitial',
        placement: AdPlacement.levelCompleteInterstitial.name,
      );
    }
    return shown;
  }

  @visibleForTesting
  void resetInterstitialPacingForTest() {
    _winsSinceInterstitial = 0;
    _lastInterstitialAt = null;
  }

  Future<bool> showInterstitialInternal();

  Future<void> requestConsentIfRequired() async {}

  Future<void> openPrivacyOptionsForm() async {}

  static void showNotReadyToast(BuildContext context, String message) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: AppTextStyles.lilita(fontSize: 14, color: AppColors.white),
          ),
          backgroundColor: AppColors.purplePrimary,
          duration: const Duration(milliseconds: 1600),
        ),
      );
  }
}

/// Safe mock ad implementation used in tests and when [AdsConfig.useRealAds] is
/// `false`. Never calls native SDKs or crashes without external config.
class MockAdService extends AdService {
  MockAdService();

  static final MockAdService instance = MockAdService();

  bool mockRewardReady = true;
  bool mockInterstitialReady = true;
  bool simulateUserCancelRewarded = false;
  Duration simulatedDuration = const Duration(milliseconds: 850);

  @override
  Future<void> initialize({bool testEnvironment = false}) async {}

  @override
  Future<void> preloadRewarded() async {}

  @override
  Future<void> preloadInterstitial() async {}

  @override
  Future<AdShowStatus> showRewardedAd(
    BuildContext context, {
    required AdPlacement placement,
    bool bypassWhenRemoveAds = false,
  }) async {
    if (!mockRewardReady && !bypassWhenRemoveAds) {
      return AdShowStatus.notReady;
    }
    if (!bypassWhenRemoveAds && simulatedDuration > Duration.zero) {
      await Future<void>.delayed(simulatedDuration);
    }
    if (simulateUserCancelRewarded) {
      return AdShowStatus.dismissedWithoutReward;
    }
    AnalyticsService.instance.logAdShown(
      adType: 'rewarded',
      placement: placement.name,
    );
    AnalyticsService.instance.logAdRewarded(placement: placement.name);
    return AdShowStatus.rewarded;
  }

  @override
  Future<bool> showInterstitialInternal() async {
    if (!mockInterstitialReady) return false;
    return true;
  }
}
