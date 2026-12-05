import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../config/ads_config.dart';
import 'ad_service.dart';
import 'analytics_service.dart';

/// Production `google_mobile_ads` implementation with UMP consent support,
/// preloading for Rewarded & Interstitial units, and strict reward verification.
class AdMobAdService extends AdService {
  AdMobAdService._();
  static final AdMobAdService instance = AdMobAdService._();

  RewardedAd? _rewardedAd;
  InterstitialAd? _interstitialAd;
  bool _loadingRewarded = false;
  bool _loadingInterstitial = false;
  int _rewardedRetries = 0;
  int _interstitialRetries = 0;
  bool _privacyOptionsAvailable = false;
  bool _sdkInitialized = false;

  @override
  bool get isPrivacyOptionsAvailable => _privacyOptionsAvailable;

  @override
  Future<void> initialize({bool testEnvironment = false}) async {
    await requestConsentIfRequired();
    await _ensureSdkInitialized();
    unawaited(preloadRewarded());
    unawaited(preloadInterstitial());
  }

  Future<void> _ensureSdkInitialized() async {
    if (_sdkInitialized) return;
    try {
      await MobileAds.instance.initialize();
      _sdkInitialized = true;
    } catch (_) {
      // Safe fallback if native MobileAds SDK is unavailable.
    }
  }

  @override
  Future<void> requestConsentIfRequired() async {
    final completer = Completer<void>();
    try {
      ConsentInformation.instance.requestConsentInfoUpdate(
        ConsentRequestParameters(),
        () async {
          try {
            await ConsentForm.loadAndShowConsentFormIfRequired((_) {});
            final status = await ConsentInformation.instance
                .getPrivacyOptionsRequirementStatus();
            _privacyOptionsAvailable =
                status == PrivacyOptionsRequirementStatus.required;
          } catch (_) {
            // Keep going cleanly even if offline / consent form unavailable.
          } finally {
            if (!completer.isCompleted) completer.complete();
          }
        },
        (_) {
          if (!completer.isCompleted) completer.complete();
        },
      );
    } catch (_) {
      if (!completer.isCompleted) completer.complete();
    }
    return completer.future;
  }

  @override
  Future<void> openPrivacyOptionsForm() async {
    final completer = Completer<void>();
    try {
      await ConsentForm.showPrivacyOptionsForm((_) async {
        try {
          final status = await ConsentInformation.instance
              .getPrivacyOptionsRequirementStatus();
          _privacyOptionsAvailable =
              status == PrivacyOptionsRequirementStatus.required;
        } catch (_) {}
        if (!completer.isCompleted) completer.complete();
      });
    } catch (_) {
      if (!completer.isCompleted) completer.complete();
    }
    return completer.future;
  }

  @override
  Future<void> preloadRewarded() async {
    if (_rewardedAd != null || _loadingRewarded) return;
    _loadingRewarded = true;
    try {
      await _ensureSdkInitialized();
      await RewardedAd.load(
        adUnitId: AdsConfig.androidRewardedUnitId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            _loadingRewarded = false;
            _rewardedRetries = 0;
            _rewardedAd = ad;
          },
          onAdFailedToLoad: (_) {
            _loadingRewarded = false;
            _rewardedAd = null;
            if (_rewardedRetries < 3) {
              _rewardedRetries++;
              Future<void>.delayed(
                Duration(seconds: 10 * _rewardedRetries),
                preloadRewarded,
              );
            }
          },
        ),
      );
    } catch (_) {
      _loadingRewarded = false;
    }
  }

  @override
  Future<void> preloadInterstitial() async {
    if (_interstitialAd != null || _loadingInterstitial) return;
    _loadingInterstitial = true;
    try {
      await _ensureSdkInitialized();
      await InterstitialAd.load(
        adUnitId: AdsConfig.androidInterstitialUnitId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            _loadingInterstitial = false;
            _interstitialRetries = 0;
            _interstitialAd = ad;
          },
          onAdFailedToLoad: (_) {
            _loadingInterstitial = false;
            _interstitialAd = null;
            if (_interstitialRetries < 3) {
              _interstitialRetries++;
              Future<void>.delayed(
                Duration(seconds: 12 * _interstitialRetries),
                preloadInterstitial,
              );
            }
          },
        ),
      );
    } catch (_) {
      _loadingInterstitial = false;
    }
  }

  @override
  Future<AdShowStatus> showRewardedAd(
    BuildContext context, {
    required AdPlacement placement,
    bool bypassWhenRemoveAds = false,
  }) async {
    final ad = _rewardedAd;
    if (ad == null) {
      unawaited(preloadRewarded());
      return AdShowStatus.notReady;
    }

    _rewardedAd = null;
    final completer = Completer<AdShowStatus>();
    var earnedReward = false;

    ad.fullScreenContentCallback = FullScreenContentCallback<RewardedAd>(
      onAdShowedFullScreenContent: (_) {
        AnalyticsService.instance.logAdShown(
          adType: 'rewarded',
          placement: placement.name,
        );
      },
      onAdDismissedFullScreenContent: (adObj) {
        adObj.dispose();
        unawaited(preloadRewarded());
        if (!completer.isCompleted) {
          if (earnedReward) {
            AnalyticsService.instance.logAdRewarded(placement: placement.name);
            completer.complete(AdShowStatus.rewarded);
          } else {
            completer.complete(AdShowStatus.dismissedWithoutReward);
          }
        }
      },
      onAdFailedToShowFullScreenContent: (adObj, _) {
        adObj.dispose();
        unawaited(preloadRewarded());
        if (!completer.isCompleted) {
          completer.complete(AdShowStatus.notReady);
        }
      },
    );

    try {
      await ad.show(
        onUserEarnedReward: (_, _) {
          earnedReward = true;
        },
      );
    } catch (_) {
      ad.dispose();
      unawaited(preloadRewarded());
      if (!completer.isCompleted) {
        completer.complete(AdShowStatus.notReady);
      }
    }

    return completer.future;
  }

  @override
  Future<bool> showInterstitialInternal() async {
    final ad = _interstitialAd;
    if (ad == null) {
      unawaited(preloadInterstitial());
      return false;
    }

    _interstitialAd = null;
    final completer = Completer<bool>();
    ad.fullScreenContentCallback = FullScreenContentCallback<InterstitialAd>(
      onAdDismissedFullScreenContent: (adObj) {
        adObj.dispose();
        unawaited(preloadInterstitial());
        if (!completer.isCompleted) completer.complete(true);
      },
      onAdFailedToShowFullScreenContent: (adObj, _) {
        adObj.dispose();
        unawaited(preloadInterstitial());
        if (!completer.isCompleted) completer.complete(false);
      },
    );

    try {
      await ad.show();
    } catch (_) {
      ad.dispose();
      unawaited(preloadInterstitial());
      if (!completer.isCompleted) completer.complete(false);
    }

    return completer.future;
  }
}
