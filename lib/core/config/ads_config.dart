import 'package:flutter/foundation.dart';

/// Central configuration for monetization & AdMob integration.
///
/// Set [useRealAds] to `true` after replacing the release unit IDs below and
/// adding your AdMob App ID inside `android/app/src/main/AndroidManifest.xml`.
abstract final class AdsConfig {
  /// Master toggle switching between [MockAdService] and [AdMobAdService].
  static const bool useRealAds = false;

  /// Google official Android TEST App ID (safe in debug & template builds).
  static const String testAndroidAppId =
      'ca-app-pub-3940256099942544~3347511713';

  // Google official Android TEST Ad Unit IDs
  static const String _testRewardedAndroid =
      'ca-app-pub-3940256099942544/5224354917';
  static const String _testInterstitialAndroid =
      'ca-app-pub-3940256099942544/1033173712';

  // TODO: Replace with your real AdMob unit IDs before enabling [useRealAds].
  static const String _prodRewardedAndroid =
      'ca-app-pub-XXXXXXXXXXXXXXXX/YYYYYYYYYY';
  static const String _prodInterstitialAndroid =
      'ca-app-pub-XXXXXXXXXXXXXXXX/ZZZZZZZZZZ';

  static String get androidRewardedUnitId =>
      kDebugMode ? _testRewardedAndroid : _prodRewardedAndroid;

  static String get androidInterstitialUnitId =>
      kDebugMode ? _testInterstitialAndroid : _prodInterstitialAndroid;

  /// Interstitial pacing constraints
  static const int minLevelForInterstitial = 8;
  static const int levelsPerInterstitial = 3;
  static const Duration interstitialCooldown = Duration(seconds: 90);
}
