import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_router.dart';
import 'core/config/ads_config.dart';
import 'core/services/ad_service.dart';
import 'core/services/admob_ad_service.dart';
import 'core/services/analytics_service.dart';
import 'core/services/audio_service.dart';
import 'core/services/firebase_analytics_service.dart';
import 'core/services/haptic_service.dart';
import 'core/services/notification_service.dart';
import 'core/services/purchase_service.dart';
import 'core/services/storage_service.dart';
import 'core/theme/app_colors.dart';
import 'features/game/data/level_repository.dart';
import 'l10n/app_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  final prefs = await SharedPreferences.getInstance();
  await ensurePlayerIdPreloaded(prefs);
  LevelRepository.instance.attachPrefs(prefs);

  final analyticsOptIn = prefs.getBool('am_analytics_opt_in') ?? true;
  AnalyticsService.configure(FirebaseAnalyticsService.instance);
  await AnalyticsService.instance.initialize(collectionEnabled: analyticsOptIn);

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    AnalyticsService.instance.recordFlutterError(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    AnalyticsService.instance.recordPlatformError(error, stack);
    return true;
  };

  if (AdsConfig.useRealAds) {
    AdService.configure(AdMobAdService.instance);
  }
  unawaited(AdService.instance.initialize());
  unawaited(NotificationService.instance.initialize());

  final musicEnabled = prefs.getBool('am_music_enabled') ?? true;
  final sfxEnabled = prefs.getBool('am_sfx_enabled') ?? true;
  final musicVol = prefs.getDouble('am_music_volume') ?? 0.4;
  final sfxVol = prefs.getDouble('am_sfx_volume') ?? 0.7;
  final hapticsEnabled = prefs.getBool('am_haptics_enabled') ?? true;

  HapticService.instance.enabled = hapticsEnabled;
  await AudioService.instance.init(
    musicEnabled: musicEnabled,
    sfxEnabled: sfxEnabled,
    musicVolume: musicVol,
    sfxVolume: sfxVol,
  );

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const ArrowMasterApp(),
    ),
  );
}

class ArrowMasterApp extends ConsumerStatefulWidget {
  const ArrowMasterApp({super.key, this.initialLocation = '/'});

  final String initialLocation;

  @override
  ConsumerState<ArrowMasterApp> createState() => _ArrowMasterAppState();
}

class _ArrowMasterAppState extends ConsumerState<ArrowMasterApp>
    with WidgetsBindingObserver {
  late final _router = createAppRouter(initialLocation: widget.initialLocation);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        PurchaseService.instance
            .initialize(() => ref.read(storageProvider.notifier)),
      );
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      unawaited(ref.read(storageProvider.notifier).flushPending());
    }
    if (state == AppLifecycleState.paused) {
      final p = ref.read(storageProvider);
      final giftReadyAt = p.freeGiftNextAtMs > 0
          ? DateTime.fromMillisecondsSinceEpoch(p.freeGiftNextAtMs)
          : null;
      unawaited(
        NotificationService.instance.scheduleDailyReminder(
          remindersEnabled: p.remindersEnabled,
          canClaimDailyToday: p.canClaimDailyToday,
          freeGiftReadyAtLocal: giftReadyAt,
        ),
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final baseTheme = ThemeData(
      useMaterial3: false,
      scaffoldBackgroundColor: AppColors.background,
      primaryColor: AppColors.purplePrimary,
      splashColor: AppColors.lavenderSurface,
      highlightColor: Colors.transparent,
      textTheme: GoogleFonts.lilitaOneTextTheme(),
    );

    return MaterialApp.router(
      title: 'Arrow Master',
      debugShowCheckedModeBanner: false,
      theme: baseTheme,
      routerConfig: _router,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        final rawScale = mq.textScaler.scale(1.0);
        final clampedScaler = TextScaler.linear(rawScale.clamp(0.85, 1.3));
        return MediaQuery(
          data: mq.copyWith(textScaler: clampedScaler),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
