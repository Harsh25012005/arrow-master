// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Arrow Master';

  @override
  String get navWorlds => 'WORLDS';

  @override
  String get navHome => 'HOME';

  @override
  String get navShop => 'SHOP';

  @override
  String get navProfile => 'PROFILE';

  @override
  String get homePrize => 'PRIZE';

  @override
  String get homeDaily => 'DAILY';

  @override
  String get homeAchievements => 'ACHIEVEMENTS';

  @override
  String get homeContinue => 'CONTINUE';

  @override
  String get homeResume => 'RESUME';

  @override
  String get homeDailyChallenge => 'DAILY CHALLENGE';

  @override
  String get homeDailyPuzzle => 'DAILY PUZZLE';

  @override
  String homeLevelLabel(String level) {
    return 'LEVEL $level';
  }

  @override
  String get worldsTitle => 'WORLDS';

  @override
  String get worldsSubtitle => 'PICK A WORLD TO PLAY';

  @override
  String get dailyRewardsTitle => 'DAILY REWARDS';

  @override
  String get dailyRewardsSubtitle => 'CHECK IN & COLLECT';

  @override
  String get dailyRewardsClaim => 'CLAIM';

  @override
  String get dailyRewardsClaimedToday => 'CLAIMED TODAY';

  @override
  String get prizeMachineTitle => 'PRIZE MACHINE';

  @override
  String prizeMachineUnlock(int count) {
    return 'Collect $count golden keys in levels to unlock!';
  }

  @override
  String get shopTitle => 'SHOP';

  @override
  String get shopTabCoins => 'COINS';

  @override
  String get shopTabGems => 'GEMS';

  @override
  String get shopTabKeys => 'KEYS';

  @override
  String get shopTabThemes => 'THEMES';

  @override
  String get shopTabExtras => 'EXTRAS';

  @override
  String get shopRestorePurchases => 'RESTORE PURCHASES';

  @override
  String get shopRestoring => 'RESTORING...';

  @override
  String get shopOwned => 'OWNED';

  @override
  String get shopStarterBundle => 'STARTER BUNDLE';

  @override
  String get shopRemoveAds => 'REMOVE ADS';

  @override
  String shopHintPack(int count) {
    return 'HINT PACK (+$count)';
  }

  @override
  String shopFreeGift(int count) {
    return 'FREE GIFT (+$count)';
  }

  @override
  String get profileTitle => 'PROFILE';

  @override
  String get settingsTitle => 'SETTINGS';

  @override
  String get settingsMusic => 'Music';

  @override
  String get settingsSoundEffects => 'Sound effects';

  @override
  String get settingsVibration => 'Vibration';

  @override
  String get settingsDifficulty => 'Difficulty';

  @override
  String get settingsDifficultyEasy => 'Easy';

  @override
  String get settingsDifficultyNormal => 'Normal';

  @override
  String get settingsDifficultyHard => 'Hard';

  @override
  String get settingsShowDotGrid => 'Show dot grid';

  @override
  String get settingsShowHintHighlight => 'Show hint highlight';

  @override
  String get settingsColorblindMode => 'Colorblind-safe indicators';

  @override
  String get settingsReduceMotion => 'Reduce motion';

  @override
  String get settingsResetZoom => 'Reset zoom on new level';

  @override
  String get settingsReminders => 'Reminders';

  @override
  String get settingsAnalyticsOptIn => 'Share anonymous usage data';

  @override
  String get settingsResetProgress => 'Reset progress';

  @override
  String get settingsAbout => 'ABOUT';

  @override
  String get settingsRateApp => 'Rate app';

  @override
  String get settingsPrivacyPolicy => 'Privacy policy';

  @override
  String get settingsPrivacyOptions => 'Privacy settings';

  @override
  String get settingsDone => 'DONE';

  @override
  String get dialogOk => 'OK';

  @override
  String get dialogOkay => 'OKAY';

  @override
  String get dialogCancel => 'Cancel';

  @override
  String get dialogClose => 'Close';

  @override
  String get dialogTryAgain => 'TRY AGAIN';

  @override
  String get dialogRetry => 'RETRY';

  @override
  String get dialogReviveAd => 'REVIVE';

  @override
  String dialogReviveGems(int cost) {
    return 'REVIVE ($cost)';
  }

  @override
  String get dialogGetGems => 'GET GEMS';

  @override
  String get dialogPaused => 'PAUSED';

  @override
  String get dialogResume => 'RESUME';

  @override
  String get dialogRestart => 'RESTART';

  @override
  String get dialogLeaveGame => 'LEAVE GAME?';

  @override
  String get dialogQuit => 'LEAVE GAME';

  @override
  String get dialogKeepPlaying => 'Keep playing';

  @override
  String get dialogLevelComplete => 'LEVEL COMPLETE';

  @override
  String get dialogLevelFailed => 'LEVEL FAILED';

  @override
  String get dialogLevelFailedBody =>
      'You ran out of hearts! Watch an ad or spend gems for +1 heart.';

  @override
  String get dialogRewardClaimed => 'REWARD CLAIMED';

  @override
  String get dialogPrizeClaimed => 'PRIZE CLAIMED!';

  @override
  String get dialogBackToTray => 'BACK TO TRAY';

  @override
  String get achievementsTitle => 'ACHIEVEMENTS';

  @override
  String get adNotReadyToast => 'Ad is loading, try again in a moment.';

  @override
  String get privacyPolicyTitle => 'PRIVACY POLICY';

  @override
  String privacyPolicyBody(String url) {
    return 'Arrow Master stores your progress, coins, gems, keys, and settings on your device.\n\nNo personal account, name, or email is collected. Optional ads (AdMob), Play Store purchases, and anonymous crash/usage metrics respect your privacy choices.\n\nPolicy URL: $url';
  }

  @override
  String get notifDailyTitle => 'Arrow Master';

  @override
  String get notifDailyBody => 'Your Daily Reward chest is ready to claim!';

  @override
  String get notifGiftBody => 'Your Free Shop Gift is ready to open!';

  @override
  String get notifStreakBody =>
      'Keep your streak alive! Claim today\'s bonus coins.';
}
