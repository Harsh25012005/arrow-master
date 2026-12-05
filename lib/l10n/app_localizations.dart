import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Arrow Master'**
  String get appTitle;

  /// No description provided for @navWorlds.
  ///
  /// In en, this message translates to:
  /// **'WORLDS'**
  String get navWorlds;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'HOME'**
  String get navHome;

  /// No description provided for @navShop.
  ///
  /// In en, this message translates to:
  /// **'SHOP'**
  String get navShop;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'PROFILE'**
  String get navProfile;

  /// No description provided for @homePrize.
  ///
  /// In en, this message translates to:
  /// **'PRIZE'**
  String get homePrize;

  /// No description provided for @homeDaily.
  ///
  /// In en, this message translates to:
  /// **'DAILY'**
  String get homeDaily;

  /// No description provided for @homeAchievements.
  ///
  /// In en, this message translates to:
  /// **'ACHIEVEMENTS'**
  String get homeAchievements;

  /// No description provided for @homeContinue.
  ///
  /// In en, this message translates to:
  /// **'CONTINUE'**
  String get homeContinue;

  /// No description provided for @homeResume.
  ///
  /// In en, this message translates to:
  /// **'RESUME'**
  String get homeResume;

  /// No description provided for @homeDailyChallenge.
  ///
  /// In en, this message translates to:
  /// **'DAILY CHALLENGE'**
  String get homeDailyChallenge;

  /// No description provided for @homeDailyPuzzle.
  ///
  /// In en, this message translates to:
  /// **'DAILY PUZZLE'**
  String get homeDailyPuzzle;

  /// No description provided for @homeLevelLabel.
  ///
  /// In en, this message translates to:
  /// **'LEVEL {level}'**
  String homeLevelLabel(String level);

  /// No description provided for @worldsTitle.
  ///
  /// In en, this message translates to:
  /// **'WORLDS'**
  String get worldsTitle;

  /// No description provided for @worldsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'PICK A WORLD TO PLAY'**
  String get worldsSubtitle;

  /// No description provided for @dailyRewardsTitle.
  ///
  /// In en, this message translates to:
  /// **'DAILY REWARDS'**
  String get dailyRewardsTitle;

  /// No description provided for @dailyRewardsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'CHECK IN & COLLECT'**
  String get dailyRewardsSubtitle;

  /// No description provided for @dailyRewardsClaim.
  ///
  /// In en, this message translates to:
  /// **'CLAIM'**
  String get dailyRewardsClaim;

  /// No description provided for @dailyRewardsClaimedToday.
  ///
  /// In en, this message translates to:
  /// **'CLAIMED TODAY'**
  String get dailyRewardsClaimedToday;

  /// No description provided for @prizeMachineTitle.
  ///
  /// In en, this message translates to:
  /// **'PRIZE MACHINE'**
  String get prizeMachineTitle;

  /// No description provided for @prizeMachineUnlock.
  ///
  /// In en, this message translates to:
  /// **'Collect {count} golden keys in levels to unlock!'**
  String prizeMachineUnlock(int count);

  /// No description provided for @shopTitle.
  ///
  /// In en, this message translates to:
  /// **'SHOP'**
  String get shopTitle;

  /// No description provided for @shopTabCoins.
  ///
  /// In en, this message translates to:
  /// **'COINS'**
  String get shopTabCoins;

  /// No description provided for @shopTabGems.
  ///
  /// In en, this message translates to:
  /// **'GEMS'**
  String get shopTabGems;

  /// No description provided for @shopTabKeys.
  ///
  /// In en, this message translates to:
  /// **'KEYS'**
  String get shopTabKeys;

  /// No description provided for @shopTabThemes.
  ///
  /// In en, this message translates to:
  /// **'THEMES'**
  String get shopTabThemes;

  /// No description provided for @shopTabExtras.
  ///
  /// In en, this message translates to:
  /// **'EXTRAS'**
  String get shopTabExtras;

  /// No description provided for @shopRestorePurchases.
  ///
  /// In en, this message translates to:
  /// **'RESTORE PURCHASES'**
  String get shopRestorePurchases;

  /// No description provided for @shopRestoring.
  ///
  /// In en, this message translates to:
  /// **'RESTORING...'**
  String get shopRestoring;

  /// No description provided for @shopOwned.
  ///
  /// In en, this message translates to:
  /// **'OWNED'**
  String get shopOwned;

  /// No description provided for @shopStarterBundle.
  ///
  /// In en, this message translates to:
  /// **'STARTER BUNDLE'**
  String get shopStarterBundle;

  /// No description provided for @shopRemoveAds.
  ///
  /// In en, this message translates to:
  /// **'REMOVE ADS'**
  String get shopRemoveAds;

  /// No description provided for @shopHintPack.
  ///
  /// In en, this message translates to:
  /// **'HINT PACK (+{count})'**
  String shopHintPack(int count);

  /// No description provided for @shopFreeGift.
  ///
  /// In en, this message translates to:
  /// **'FREE GIFT (+{count})'**
  String shopFreeGift(int count);

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'PROFILE'**
  String get profileTitle;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'SETTINGS'**
  String get settingsTitle;

  /// No description provided for @settingsMusic.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get settingsMusic;

  /// No description provided for @settingsSoundEffects.
  ///
  /// In en, this message translates to:
  /// **'Sound effects'**
  String get settingsSoundEffects;

  /// No description provided for @settingsVibration.
  ///
  /// In en, this message translates to:
  /// **'Vibration'**
  String get settingsVibration;

  /// No description provided for @settingsDifficulty.
  ///
  /// In en, this message translates to:
  /// **'Difficulty'**
  String get settingsDifficulty;

  /// No description provided for @settingsDifficultyEasy.
  ///
  /// In en, this message translates to:
  /// **'Easy'**
  String get settingsDifficultyEasy;

  /// No description provided for @settingsDifficultyNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get settingsDifficultyNormal;

  /// No description provided for @settingsDifficultyHard.
  ///
  /// In en, this message translates to:
  /// **'Hard'**
  String get settingsDifficultyHard;

  /// No description provided for @settingsShowDotGrid.
  ///
  /// In en, this message translates to:
  /// **'Show dot grid'**
  String get settingsShowDotGrid;

  /// No description provided for @settingsShowHintHighlight.
  ///
  /// In en, this message translates to:
  /// **'Show hint highlight'**
  String get settingsShowHintHighlight;

  /// No description provided for @settingsColorblindMode.
  ///
  /// In en, this message translates to:
  /// **'Colorblind-safe indicators'**
  String get settingsColorblindMode;

  /// No description provided for @settingsReduceMotion.
  ///
  /// In en, this message translates to:
  /// **'Reduce motion'**
  String get settingsReduceMotion;

  /// No description provided for @settingsResetZoom.
  ///
  /// In en, this message translates to:
  /// **'Reset zoom on new level'**
  String get settingsResetZoom;

  /// No description provided for @settingsReminders.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get settingsReminders;

  /// No description provided for @settingsAnalyticsOptIn.
  ///
  /// In en, this message translates to:
  /// **'Share anonymous usage data'**
  String get settingsAnalyticsOptIn;

  /// No description provided for @settingsResetProgress.
  ///
  /// In en, this message translates to:
  /// **'Reset progress'**
  String get settingsResetProgress;

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'ABOUT'**
  String get settingsAbout;

  /// No description provided for @settingsRateApp.
  ///
  /// In en, this message translates to:
  /// **'Rate app'**
  String get settingsRateApp;

  /// No description provided for @settingsPrivacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get settingsPrivacyPolicy;

  /// No description provided for @settingsPrivacyOptions.
  ///
  /// In en, this message translates to:
  /// **'Privacy settings'**
  String get settingsPrivacyOptions;

  /// No description provided for @settingsDone.
  ///
  /// In en, this message translates to:
  /// **'DONE'**
  String get settingsDone;

  /// No description provided for @dialogOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get dialogOk;

  /// No description provided for @dialogOkay.
  ///
  /// In en, this message translates to:
  /// **'OKAY'**
  String get dialogOkay;

  /// No description provided for @dialogCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get dialogCancel;

  /// No description provided for @dialogClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get dialogClose;

  /// No description provided for @dialogTryAgain.
  ///
  /// In en, this message translates to:
  /// **'TRY AGAIN'**
  String get dialogTryAgain;

  /// No description provided for @dialogRetry.
  ///
  /// In en, this message translates to:
  /// **'RETRY'**
  String get dialogRetry;

  /// No description provided for @dialogReviveAd.
  ///
  /// In en, this message translates to:
  /// **'REVIVE'**
  String get dialogReviveAd;

  /// No description provided for @dialogReviveGems.
  ///
  /// In en, this message translates to:
  /// **'REVIVE ({cost})'**
  String dialogReviveGems(int cost);

  /// No description provided for @dialogGetGems.
  ///
  /// In en, this message translates to:
  /// **'GET GEMS'**
  String get dialogGetGems;

  /// No description provided for @dialogPaused.
  ///
  /// In en, this message translates to:
  /// **'PAUSED'**
  String get dialogPaused;

  /// No description provided for @dialogResume.
  ///
  /// In en, this message translates to:
  /// **'RESUME'**
  String get dialogResume;

  /// No description provided for @dialogRestart.
  ///
  /// In en, this message translates to:
  /// **'RESTART'**
  String get dialogRestart;

  /// No description provided for @dialogLeaveGame.
  ///
  /// In en, this message translates to:
  /// **'LEAVE GAME?'**
  String get dialogLeaveGame;

  /// No description provided for @dialogQuit.
  ///
  /// In en, this message translates to:
  /// **'LEAVE GAME'**
  String get dialogQuit;

  /// No description provided for @dialogKeepPlaying.
  ///
  /// In en, this message translates to:
  /// **'Keep playing'**
  String get dialogKeepPlaying;

  /// No description provided for @dialogLevelComplete.
  ///
  /// In en, this message translates to:
  /// **'LEVEL COMPLETE'**
  String get dialogLevelComplete;

  /// No description provided for @dialogLevelFailed.
  ///
  /// In en, this message translates to:
  /// **'LEVEL FAILED'**
  String get dialogLevelFailed;

  /// No description provided for @dialogLevelFailedBody.
  ///
  /// In en, this message translates to:
  /// **'You ran out of hearts! Watch an ad or spend gems for +1 heart.'**
  String get dialogLevelFailedBody;

  /// No description provided for @dialogRewardClaimed.
  ///
  /// In en, this message translates to:
  /// **'REWARD CLAIMED'**
  String get dialogRewardClaimed;

  /// No description provided for @dialogPrizeClaimed.
  ///
  /// In en, this message translates to:
  /// **'PRIZE CLAIMED!'**
  String get dialogPrizeClaimed;

  /// No description provided for @dialogBackToTray.
  ///
  /// In en, this message translates to:
  /// **'BACK TO TRAY'**
  String get dialogBackToTray;

  /// No description provided for @achievementsTitle.
  ///
  /// In en, this message translates to:
  /// **'ACHIEVEMENTS'**
  String get achievementsTitle;

  /// No description provided for @adNotReadyToast.
  ///
  /// In en, this message translates to:
  /// **'Ad is loading, try again in a moment.'**
  String get adNotReadyToast;

  /// No description provided for @privacyPolicyTitle.
  ///
  /// In en, this message translates to:
  /// **'PRIVACY POLICY'**
  String get privacyPolicyTitle;

  /// No description provided for @privacyPolicyBody.
  ///
  /// In en, this message translates to:
  /// **'Arrow Master stores your progress, coins, gems, keys, and settings on your device.\n\nNo personal account, name, or email is collected. Optional ads (AdMob), Play Store purchases, and anonymous crash/usage metrics respect your privacy choices.\n\nPolicy URL: {url}'**
  String privacyPolicyBody(String url);

  /// No description provided for @notifDailyTitle.
  ///
  /// In en, this message translates to:
  /// **'Arrow Master'**
  String get notifDailyTitle;

  /// No description provided for @notifDailyBody.
  ///
  /// In en, this message translates to:
  /// **'Your Daily Reward chest is ready to claim!'**
  String get notifDailyBody;

  /// No description provided for @notifGiftBody.
  ///
  /// In en, this message translates to:
  /// **'Your Free Shop Gift is ready to open!'**
  String get notifGiftBody;

  /// No description provided for @notifStreakBody.
  ///
  /// In en, this message translates to:
  /// **'Keep your streak alive! Claim today\'s bonus coins.'**
  String get notifStreakBody;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
