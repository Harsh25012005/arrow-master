import 'dart:io';
import 'dart:math' as math;

import 'package:arrow_master/core/services/ad_service.dart';
import 'package:arrow_master/core/services/audio_service.dart';
import 'package:arrow_master/core/services/in_app_purchase_service.dart';
import 'package:arrow_master/core/services/notification_service.dart';
import 'package:arrow_master/core/services/storage_service.dart';
import 'package:arrow_master/core/theme/app_animations.dart';
import 'package:arrow_master/core/theme/app_sizes.dart';
import 'package:arrow_master/core/widgets/chest_widget.dart';
import 'package:arrow_master/core/widgets/coin_fly_overlay.dart';
import 'package:arrow_master/core/widgets/currency_bar.dart';
import 'package:arrow_master/core/widgets/game_artwork.dart';
import 'package:arrow_master/core/widgets/round_icon_button.dart';
import 'package:arrow_master/features/achievements/achievements_models.dart';
import 'package:arrow_master/features/achievements/achievements_screen.dart';
import 'package:arrow_master/features/dialogs/item_completed_dialog.dart';
import 'package:arrow_master/features/dialogs/leave_game_dialog.dart';
import 'package:arrow_master/features/dialogs/level_complete_dialog.dart';
import 'package:arrow_master/features/dialogs/level_failed_dialog.dart';
import 'package:arrow_master/features/dialogs/paused_dialog.dart';
import 'package:arrow_master/features/dialogs/prize_claimed_dialog.dart';
import 'package:arrow_master/features/dialogs/restart_level_dialog.dart';
import 'package:arrow_master/features/dialogs/reward_claimed_dialog.dart';
import 'package:arrow_master/features/dialogs/settings_dialog.dart';
import 'package:arrow_master/features/game/controllers/game_controller.dart';
import 'package:arrow_master/features/game/data/level_repository.dart';
import 'package:arrow_master/features/game/data/world_catalog.dart';
import 'package:arrow_master/features/game/game_screen.dart';
import 'package:arrow_master/features/game/models/arrow_path_geometry.dart';
import 'package:arrow_master/features/game/models/arrow_puzzle_models.dart';
import 'package:arrow_master/features/game/models/level_display_info.dart';
import 'package:arrow_master/features/game/models/saved_game_session.dart';
import 'package:arrow_master/features/challenge/challenge_screen.dart';
import 'package:arrow_master/features/home/home_screen.dart';
import 'package:arrow_master/features/levels/classic_levels_screen.dart';
import 'package:arrow_master/features/profile/profile_screen.dart';
import 'package:arrow_master/features/rewards/daily_rewards/daily_rewards_screen.dart';
import 'package:arrow_master/features/rewards/prize_machine/prize_machine_screen.dart';
import 'package:arrow_master/features/shop/shop_catalog.dart';
import 'package:arrow_master/features/shop/shop_screen.dart';
import 'package:arrow_master/features/splash/splash_screen.dart';
import 'package:arrow_master/features/worlds/worlds_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:arrow_master/l10n/app_localizations.dart';

bool _verifyLevelSolvable(ArrowLevel level, {double maxFreeRatio = 1.0}) {
  final analysis = LevelRepository.instance.analyzeLevel(level);
  if (analysis.hasOverlapsOrOutOfBounds) return false;
  if (!analysis.maskConnectedAndReachable) return false;
  if (analysis.minSegmentLength < 2) return false;
  if (analysis.coveredDotCount != analysis.activeDotCount) return false;
  if (!analysis.solvable) return false;
  if (level.levelNumber > 3 && analysis.initialFreeRatio > maxFreeRatio) {
    return false;
  }
  return true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await AudioService.instance.init(
      musicEnabled: false,
      sfxEnabled: false,
      registerObserver: false,
    );
  });

  group('Categories, zero-gap levels & daily challenge generator', () {
    test(
      'CategoryCatalog defines 26 Categories x 10 Items x 4 Levels = 1,040 and Level 99 is Stage 3',
      () {
        expect(CategoryCatalog.totalCategories, 26);
        expect(CategoryCatalog.itemsPerCategory, 10);
        expect(CategoryCatalog.levelsPerItem, 4);
        expect(CategoryCatalog.levelsPerCategory, 40);
        expect(CategoryCatalog.totalLevels, 1040);
        expect(CategoryCatalog.allCategories.length, 26);
        expect(CategoryCatalog.allItems.length, 260);
        expect(CategoryCatalog.allCategories.first.startLevel, 1);
        expect(CategoryCatalog.allCategories.last.endLevel, 1040);

        final c3 = CategoryCatalog.categoryForLevel(99);
        expect(c3.index, 3);
        expect(c3.startLevel, 81);
        expect(c3.endLevel, 120);
        expect(CategoryCatalog.itemStageForLevel(99), 3);
      },
    );

    test(
      'Intro levels 1..5 are zero-gap dense polylines and solvable',
      () async {
        for (var lv = 1; lv <= 5; lv++) {
          final level = await LevelRepository.instance.loadLevel(lv);
          expect(level.levelNumber, lv);
          if (lv <= 3) {
            expect(level.cols, 6);
            expect(level.rows, 8);
          }
          expect(level.arrows, isNotEmpty);
          if (lv == 3) {
            expect(level.keyArrowId, isNotNull);
          } else {
            expect(level.keyArrowId, isNull);
          }
          expect(
            _verifyLevelSolvable(level),
            isTrue,
            reason: 'Level $lv failed zero-gap/density/solvability check',
          );
        }
      },
    );

    test(
      'Sample categories, harder free-ratio caps, Level 99, and /game/daily generate with 0 gaps',
      () {
        for (final lv in const [4, 10, 20, 25, 99, 250, 500, 755, 900, 1040]) {
          final level = LevelRepository.instance.generateLevelSync(lv);
          final isBoss = lv % 10 == 0;
          final isRelaxing = lv > 8 && (lv % 8 == 5) && !isBoss;
          final maxFree = isRelaxing
              ? 0.50
              : (lv <= 20
                    ? 0.45
                    : (lv <= 100 ? 0.30 : (lv <= 400 ? 0.20 : 0.12)));
          expect(
            _verifyLevelSolvable(level, maxFreeRatio: maxFree),
            isTrue,
            reason: 'Level $lv failed zero-gap/solvability/harder-curve check',
          );
        }

        // Daily Challenge uses its own rotating Item silhouette, separate from Level 99
        final lv99 = LevelRepository.instance.generateLevelSync(99);
        final daily = LevelRepository.instance.generateLevelSync(
          1,
          isDaily: true,
          overrideDailySeed: 20261204,
        );
        expect(_verifyLevelSolvable(daily, maxFreeRatio: 0.30), isTrue);
        expect(daily.keyArrowId, isNull);
        expect(daily.arrows.length, isNot(equals(lv99.arrows.length)));
      },
    );
  });

  group('Animation speed, gentle ease-in, & snake path geometry', () {
    test(
      'Escape speed constant, min/max duration clamps, and ~30% gentle ease-in curve',
      () {
        expect(AppDurations.arrowEscapeCellsPerSecond, 10.0);
        expect(AppDurations.arrowPulse, const Duration(milliseconds: 120));
        expect(AppDurations.arrowEscapeMin, const Duration(milliseconds: 500));
        expect(AppDurations.arrowEscapeMax, const Duration(milliseconds: 1000));
        expect(
          AppDurations.arrowBlockedLunge,
          const Duration(milliseconds: 200),
        );
        expect(
          AppDurations.arrowBlockedSpringBack,
          const Duration(milliseconds: 250),
        );

        // Verify gentle ease-in starts near 30% of its end speed and accelerates smoothly
        final vStart = AppCurves.arrowOut.transform(0.01) / 0.01;
        final vEnd = (1.0 - AppCurves.arrowOut.transform(0.99)) / 0.01;
        final startToEndRatio = vStart / vEnd;
        expect(startToEndRatio, inInclusiveRange(0.27, 0.33));
      },
    );

    test(
      'Snake path geometry computes accurate tangent angle around a 90-degree bend',
      () {
        final pts = <Offset>[
          const Offset(0, 0),
          const Offset(100, 0),
          const Offset(100, 100),
        ];
        final track = ArrowPathGeometry.buildExtendedExitPath(
          pts: pts,
          direction: ArrowDirection.down,
          cornerRadius: 20,
          exitExtension: 200,
        );
        final totalLen = ArrowPathGeometry.pathLength(track);
        expect(totalLen, greaterThan(350));

        final before = ArrowPathGeometry.sampleWindowAndHead(
          extendedTrack: track,
          travelOffset: 0,
          bodyLength: 40,
        );
        expect(before.headAngle, closeTo(0.0, 0.05));

        final midBend = ArrowPathGeometry.sampleWindowAndHead(
          extendedTrack: track,
          travelOffset: 56,
          bodyLength: 40,
        );
        expect(midBend.headAngle, greaterThan(0.15));
        expect(midBend.headAngle, lessThan(math.pi / 2 - 0.15));

        final after = ArrowPathGeometry.sampleWindowAndHead(
          extendedTrack: track,
          travelOffset: 160,
          bodyLength: 40,
        );
        expect(after.headAngle, closeTo(math.pi / 2, 0.05));
      },
    );
  });

  group('GameController mechanics', () {
    test(
      'escape move, undo, hint cost, heart loss, fail & win states',
      () async {
        final prefs = await SharedPreferences.getInstance();
        final container = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        addTearDown(container.dispose);

        await container
            .read(storageProvider.notifier)
            .setTutorialCompleted(true);
        final ctrl = container.read(gameControllerProvider.notifier);
        await ctrl.loadLevel(2);

        var gameState = container.read(gameControllerProvider).requireValue;
        final initialCount = gameState.remainingArrows.length;
        final freeArrow = gameState.findFirstFreeArrow()!;
        final blockedArrow = gameState.remainingArrows.firstWhere(
          (a) => !gameState.isArrowFree(a),
        );

        expect(container.read(storageProvider).coins, 0);
        expect(container.read(storageProvider).gems, 0);

        final noCoinsHint = await ctrl.useHint();
        expect(noCoinsHint.success, isFalse);

        await container.read(storageProvider.notifier).addCoins(100);
        final coinsBeforeHint = container.read(storageProvider).coins;
        final hintRes = await ctrl.useHint();
        expect(hintRes.success, isTrue);
        expect(
          container.read(storageProvider).coins,
          coinsBeforeHint - GameController.hintCostCoins,
        );

        expect(ctrl.attemptMove(freeArrow), MoveAttemptResult.escaped);
        gameState = container.read(gameControllerProvider).requireValue;
        expect(gameState.remainingArrows.length, initialCount - 1);
        expect(gameState.score, greaterThan(0));

        expect(ctrl.undoMove(), isTrue);
        gameState = container.read(gameControllerProvider).requireValue;
        expect(gameState.remainingArrows.length, initialCount);
        expect(gameState.score, 0);

        expect(ctrl.attemptMove(blockedArrow), MoveAttemptResult.blocked);
        expect(ctrl.attemptMove(blockedArrow), MoveAttemptResult.blocked);
        expect(ctrl.attemptMove(blockedArrow), MoveAttemptResult.blocked);
        gameState = container.read(gameControllerProvider).requireValue;
        expect(gameState.lives, 0);
        expect(gameState.status, GameStatus.failed);

        await ctrl.restartLevel();
        expect(ctrl.useFreeAdHint(), isTrue);
        expect(
          container.read(gameControllerProvider).requireValue.hintArrowId,
          isNotNull,
        );
        final blockedToBreak = container
            .read(gameControllerProvider)
            .requireValue
            .remainingArrows
            .firstWhere(
              (a) => !container
                  .read(gameControllerProvider)
                  .requireValue
                  .isArrowFree(a),
            );
        expect(ctrl.attemptMove(blockedToBreak), MoveAttemptResult.blocked);

        while (container.read(gameControllerProvider).requireValue.status ==
            GameStatus.playing) {
          final nextFree = container
              .read(gameControllerProvider)
              .requireValue
              .findFirstFreeArrow()!;
          ctrl.attemptMove(nextFree);
        }
        final wonState = container.read(gameControllerProvider).requireValue;
        expect(wonState.status, GameStatus.won);
        expect(wonState.earnedStars, 2);
        expect(wonState.earnedCoinReward, lessThan(wonState.level.coinReward));
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(
          container.read(storageProvider).unlockedLevel,
          greaterThanOrEqualTo(3),
        );
      },
    );

    test(
      'useHint never reverts a move made while payment is in flight',
      () async {
        final prefs = await SharedPreferences.getInstance();
        final container = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        addTearDown(container.dispose);

        await container
            .read(storageProvider.notifier)
            .setTutorialCompleted(true);
        await container.read(storageProvider.notifier).addCoins(100);
        final ctrl = container.read(gameControllerProvider.notifier);
        await ctrl.loadLevel(2, forceFresh: true);

        final before = container.read(gameControllerProvider).requireValue;
        final initialCount = before.remainingArrows.length;
        final tapped = before.findFirstFreeArrow()!;

        // Start the hint, then tap an arrow before the coin payment resolves.
        final hintFuture = ctrl.useHint();
        expect(ctrl.attemptMove(tapped), MoveAttemptResult.escaped);
        final hintRes = await hintFuture;
        expect(hintRes.success, isTrue);

        final after = container.read(gameControllerProvider).requireValue;
        expect(after.remainingArrows.length, initialCount - 1);
        expect(after.remainingArrows.any((a) => a.id == tapped.id), isFalse);
        expect(after.moveHistory.length, 1);
        expect(after.hintArrowId, isNotNull);
        expect(after.hintArrowId, isNot(tapped.id));
        expect(
          after.remainingArrows.any((a) => a.id == after.hintArrowId),
          isTrue,
        );
      },
    );

    test(
      'useHint refunds coins if the level fails while payment is in flight',
      () async {
        final prefs = await SharedPreferences.getInstance();
        final container = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        addTearDown(container.dispose);

        await container
            .read(storageProvider.notifier)
            .setTutorialCompleted(true);
        await container.read(storageProvider.notifier).addCoins(100);
        final ctrl = container.read(gameControllerProvider.notifier);
        await ctrl.loadLevel(2, forceFresh: true);

        final gs = container.read(gameControllerProvider).requireValue;
        final blocked = gs.findFirstBlockedArrow()!;
        final coinsBefore = container.read(storageProvider).coins;

        final hintFuture = ctrl.useHint();
        for (var i = 0; i < gs.lives; i++) {
          ctrl.attemptMove(blocked);
        }
        final hintRes = await hintFuture;
        expect(hintRes.success, isFalse);
        expect(
          container.read(gameControllerProvider).requireValue.status,
          GameStatus.failed,
        );
        expect(container.read(storageProvider).coins, coinsBefore);
      },
    );

    test(
      'Difficulty hearts (4/3/2), 10th-level 2-heart cap & golden key collection',
      () async {
        final prefs = await SharedPreferences.getInstance();
        final container = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        addTearDown(container.dispose);

        final storage = container.read(storageProvider.notifier);
        final ctrl = container.read(gameControllerProvider.notifier);

        await storage.setDifficulty(GameDifficulty.easy);
        await ctrl.loadLevel(3);
        var st = container.read(gameControllerProvider).requireValue;
        expect(st.lives, 4);
        expect(st.maxLives, 4);
        expect(st.level.keyArrowId, isNotNull);

        final startKeys = container.read(storageProvider).keys;
        while (!container
            .read(gameControllerProvider)
            .requireValue
            .keyCollected) {
          final nextFree = container
              .read(gameControllerProvider)
              .requireValue
              .findFirstFreeArrow()!;
          ctrl.attemptMove(nextFree);
        }
        expect(container.read(storageProvider).keys, startKeys + 1);

        await storage.setDifficulty(GameDifficulty.normal);
        await ctrl.loadLevel(7);
        expect(container.read(gameControllerProvider).requireValue.maxLives, 3);

        await ctrl.loadLevel(10);
        expect(container.read(gameControllerProvider).requireValue.maxLives, 2);

        await storage.setDifficulty(GameDifficulty.hard);
        await ctrl.loadLevel(4);
        expect(container.read(gameControllerProvider).requireValue.maxLives, 2);
      },
    );

    test(
      'Daily Challenge route loads cleanly and marks daily completion',
      () async {
        final prefs = await SharedPreferences.getInstance();
        final container = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        addTearDown(container.dispose);

        final ctrl = container.read(gameControllerProvider.notifier);
        await ctrl.loadDailyChallenge();
        final st = container.read(gameControllerProvider).requireValue;
        expect(st.isDailyChallenge, isTrue);
        expect(st.level.arrows, isNotEmpty);
        expect(st.level.coinReward, 150);
      },
    );
  });

  group('Immediate persistence, compact 1,040 stars & Shop/Profile', () {
    test(
      'Profile name, avatar, 1,040 compact stars, & PrizeRound persist immediately across restart',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        var prefs = await SharedPreferences.getInstance();
        final idBefore = await ensurePlayerIdPreloaded(prefs);
        expect(idBefore.length, 6);

        var container = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        final storage = container.read(storageProvider.notifier);

        // Update profile without waiting for any debounce timer
        await storage.updateProfile(
          name: 'SwiftArrow',
          avatarId: 7,
          avatarBgIndex: 2,
        );
        await storage.completeLevel(
          level: 1040,
          score: 99000,
          coinReward: 120,
          stars: 3,
        );
        await storage.savePrizeRound(
          const PrizeRoundState(
            diamondIndex: 4,
            diamondGems: 20,
            slotCoins: [10, 20, 30, 50, 0, 20, 10, 70, 30],
            openedIndices: {2},
            picksRemaining: 2,
            roundCoinsWon: 30,
            roundGemsWon: 0,
          ),
        );
        container.dispose();

        // Simulate cold restart with fresh ProviderContainer reading same prefs
        prefs = await SharedPreferences.getInstance();
        container = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        addTearDown(container.dispose);

        final restored = container.read(storageProvider);
        expect(restored.playerId, idBefore);
        expect(restored.playerName, 'SwiftArrow');
        expect(restored.avatarId, 7);
        expect(restored.avatarBgIndex, 2);
        expect(restored.starsForLevel(1040), 3);
        expect(restored.completedLevelCount, 1);
        expect(restored.prizeRound, isNotNull);
        expect(restored.prizeRound!.picksRemaining, 2);
        expect(restored.prizeRound!.openedIndices, {2});
      },
    );

    test(
      'Shop themes, keys gating, profile validation, and reset retention',
      () async {
        final prefs = await SharedPreferences.getInstance();
        final container = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        addTearDown(container.dispose);

        final storage = container.read(storageProvider.notifier);
        final initial = container.read(storageProvider);
        expect(initial.keys, 0);
        expect(initial.playerId.length, 6);
        expect(initial.playerName, 'Player${initial.playerId.substring(2)}');

        expect(await storage.consumeKeys(3), isFalse);
        await storage.addKeys(3);
        expect(await storage.consumeKeys(3), isTrue);
        expect(container.read(storageProvider).keys, 0);

        expect(await storage.purchaseTheme('ocean_blue', 500), isFalse);
        await storage.addCoins(600);
        expect(await storage.purchaseTheme('ocean_blue', 500), isTrue);
        var st = container.read(storageProvider);
        expect(st.coins, 100);
        expect(st.ownedThemes.contains('ocean_blue'), isTrue);
        expect(st.equippedTheme, 'ocean_blue');

        await storage.equipTheme('classic_navy');
        expect(container.read(storageProvider).equippedTheme, 'classic_navy');

        expect(PlayerProgressState.validatePlayerName(' '), isNotNull);
        expect(PlayerProgressState.validatePlayerName('A'), isNotNull);
        expect(
          PlayerProgressState.validatePlayerName('123456789012345'),
          isNotNull,
        );
        expect(PlayerProgressState.validatePlayerName('Bad!Name'), isNotNull);
        expect(PlayerProgressState.validatePlayerName('  Ace_99  '), isNull);

        await storage.updateProfile(
          name: '  Ace_99  ',
          avatarId: 5,
          avatarBgIndex: 3,
        );
        await storage.resetProgress();
        st = container.read(storageProvider);
        expect(st.coins, 0);
        expect(st.keys, 0);
        expect(st.equippedTheme, 'classic_navy');
        expect(st.playerName, 'Ace_99');
        expect(st.avatarId, 5);

        await storage.resetProgress(resetProfile: true);
        st = container.read(storageProvider);
        expect(st.playerName, 'Player${st.playerId.substring(2)}');
        expect(st.avatarId, 0);
      },
    );
  });

  group('Daily reward calendar logic', () {
    test(
      'claims once per day, advances consecutive days, resets missed days',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        var prefs = await SharedPreferences.getInstance();
        var container = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        var res = await container
            .read(storageProvider.notifier)
            .claimDailyReward();
        expect(res?.day, 1);
        expect(res?.coins, 50);
        expect(
          await container.read(storageProvider.notifier).claimDailyReward(),
          isNull,
        );
        container.dispose();

        final yesterday = DateTime.now().subtract(const Duration(days: 1));
        SharedPreferences.setMockInitialValues(<String, Object>{
          'am_daily_streak': 1,
          'am_last_claim_date': PlayerProgressState.dateKey(yesterday),
        });
        prefs = await SharedPreferences.getInstance();
        container = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        res = await container.read(storageProvider.notifier).claimDailyReward();
        expect(res?.day, 2);
        expect(res?.coins, 75);
        container.dispose();

        final threeDaysAgo = DateTime.now().subtract(const Duration(days: 3));
        SharedPreferences.setMockInitialValues(<String, Object>{
          'am_daily_streak': 4,
          'am_last_claim_date': PlayerProgressState.dateKey(threeDaysAgo),
        });
        prefs = await SharedPreferences.getInstance();
        container = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        res = await container.read(storageProvider.notifier).claimDailyReward();
        expect(res?.day, 1);
        expect(res?.coins, 50);
        container.dispose();
      },
    );
  });

  group('Screen & Dialog UI smoke + regression tests', () {
    Future<void> pumpScreen(
      WidgetTester tester,
      Widget child, {
      Size size = const Size(390, 844),
    }) async {
      final prefs = await SharedPreferences.getInstance();
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            builder: (context, w) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(size: size, disableAnimations: true),
              child: w ?? const SizedBox.shrink(),
            ),
            home: child,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets(
      'Splash, Home, Achievements, Worlds, DailyRewards, PrizeMachine, Shop, Profile, Game & Daily Game render without overflow on 320x568 & 390x844',
      (tester) async {
        for (final screenSize in const [Size(390, 844), Size(320, 568)]) {
          await pumpScreen(
            tester,
            const SplashScreen(autoNavigate: false),
            size: screenSize,
          );
          expect(
            find.textContaining('LOADING ', findRichText: true),
            findsOneWidget,
          );
          expect(find.text('ARROW'), findsWidgets);
          expect(find.text('MASTER'), findsWidgets);
          expect(find.byType(BrandLogoImage), findsNothing);

          await pumpScreen(tester, const HomeScreen(), size: screenSize);
          expect(find.text('CONTINUE'), findsOneWidget);
          expect(find.text('LEVEL 01'), findsOneWidget);
          expect(find.text('CHALLENGE'), findsWidgets);
          expect(find.text('PRIZE'), findsWidgets);
          expect(find.text('0/3'), findsOneWidget);
          expect(find.text('ACHIEVEMENTS'), findsWidgets);
          expect(find.text('DAILY'), findsWidgets);
          expect(find.text('WORLDS'), findsWidgets);
          expect(find.text('HOME'), findsOneWidget);
          expect(find.text('SHOP'), findsOneWidget);
          expect(find.byType(HomeArrowEmblem), findsOneWidget);
          expect(find.byType(BrandLogoImage), findsNothing);

          await pumpScreen(
            tester,
            const AchievementsScreen(),
            size: screenSize,
          );
          expect(find.text('ACHIEVEMENTS'), findsWidgets);
          expect(find.text('DAILY'), findsWidgets);
          expect(find.text('WEEKLY'), findsWidgets);

          await pumpScreen(tester, const WorldsScreen(), size: screenSize);
          expect(find.text('WORLDS'), findsWidgets);
          expect(find.text('CONTINUE'), findsOneWidget);
          expect(find.text('APPLE'), findsOneWidget);
          expect(find.text('DAILY PUZZLE'), findsNothing);
          await tester.drag(
            find.byType(CustomScrollView),
            const Offset(0, -140),
          );
          await tester.pump();
          expect(find.text('SHAPE CARDS'), findsOneWidget);
          await tester.drag(
            find.byType(CustomScrollView),
            const Offset(0, -240),
          );
          await tester.pump();
          expect(
            find.text(CategoryCatalog.allCategories.first.name),
            findsOneWidget,
          );
          expect(find.textContaining('0 / 10 SHAPES'), findsWidgets);
          expect(find.textContaining('LEVEL'), findsNothing);

          await pumpScreen(
            tester,
            const DailyRewardsScreen(),
            size: screenSize,
          );
          expect(find.text('DAILY REWARDS'), findsOneWidget);
          expect(find.text('DAY 7'), findsOneWidget);

          await pumpScreen(
            tester,
            const PrizeMachineScreen(),
            size: screenSize,
          );
          expect(find.text('PRIZE MACHINE'), findsOneWidget);
          expect(find.text('PLAY LEVELS'), findsOneWidget);

          await pumpScreen(tester, const ShopScreen(), size: screenSize);
          expect(find.text('SHOP'), findsWidgets);
          expect(find.text('KEYS'), findsOneWidget);
          expect(find.text('EXTRAS'), findsOneWidget);
          expect(find.text('THEMES'), findsOneWidget);
          await tester.tap(find.text('THEMES'));
          await tester.pumpAndSettle();
          expect(find.text(ShopCatalog.arrowThemes.first.name), findsOneWidget);

          await pumpScreen(tester, const ProfileScreen(), size: screenSize);
          expect(find.text('PROFILE'), findsWidgets);
          expect(find.text('LEVELS CLEARED'), findsOneWidget);
          await tester.drag(
            find.byType(SingleChildScrollView),
            const Offset(0, -450),
          );
          await tester.pump();
          expect(find.text('EQUIPPED ARROW THEME'), findsOneWidget);

          await tester.runAsync(() async {
            await LevelRepository.instance.loadLevel(1, mode: GameMode.normal);
            await LevelRepository.instance.loadLevel(1, isDaily: true);
          });
          await pumpScreen(
            tester,
            const GameScreen(levelNumber: 1),
            size: screenSize,
          );
          await tester.pump(const Duration(milliseconds: 100));
          expect(find.text('Hint'), findsOneWidget);
          expect(find.text('Undo'), findsNothing);
          expect(find.text('Remove'), findsOneWidget);
          expect(find.text('Shield'), findsOneWidget);
          expect(find.text('Restart'), findsNothing);
          expect(find.text('Path'), findsOneWidget);

          await pumpScreen(
            tester,
            const GameScreen(levelNumber: 1, isDaily: true),
            size: screenSize,
          );
          await tester.pump(const Duration(milliseconds: 100));
          expect(find.text('Hint'), findsOneWidget);
          expect(find.text('Undo'), findsNothing);
          expect(find.text('Remove'), findsOneWidget);
          expect(find.text('Shield'), findsOneWidget);
          expect(find.text('Restart'), findsNothing);
          expect(find.text('Path'), findsOneWidget);
        }
      },
    );

    testWidgets(
      'WorldsScreen opens full-page Category -> 2-column Items -> 4-Stage popup and closes via back',
      (tester) async {
        await pumpScreen(tester, const WorldsScreen());
        await tester.tap(find.text(CategoryCatalog.allCategories.first.name));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.text('0/10 Shapes  •  ★ 0/120'), findsOneWidget);
        // Full page: no floating card X button, a back button instead.
        expect(find.byIcon(Icons.close_rounded), findsNothing);
        expect(find.byType(RoundIconButton), findsWidgets);
        expect(
          find.text(CategoryCatalog.allCategories.first.items.first.name),
          findsOneWidget,
        );

        // Tap first Item card ("Apple") to open bottom 4-Level popup
        await tester.tap(
          find.text(CategoryCatalog.allCategories.first.items.first.name),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.textContaining('0 / 4 Stages Cleared'), findsOneWidget);
        expect(find.text('Next: STAGE 1'), findsOneWidget);
        expect(find.text('STAGE 1'), findsOneWidget);
        expect(find.text('STAGE 4'), findsOneWidget);
        expect(find.textContaining('LEVEL'), findsNothing);

        // Close bottom sheet, then leave the Category page via back
        await tester.tap(find.byIcon(Icons.close_rounded).last);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.byType(RoundIconButton).last);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text('0/10 Shapes  •  ★ 0/120'), findsNothing);
      },
    );

    testWidgets(
      'PrizeMachine consumes 1 key per chest tap (3 picks total, 1 chest revealed at a time)',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{'am_keys': 3});
        final prefs = await SharedPreferences.getInstance();
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
            child: const MaterialApp(home: PrizeMachineScreen()),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.text('3 / 3 keys'), findsOneWidget);
        expect(find.text('OPEN 3 CHESTS!'), findsOneWidget);
        expect(find.byType(CurrencyBar), findsOneWidget);
        expect(find.byType(CoinIcon), findsWidgets);
        expect(find.byType(GemIcon), findsWidgets);
        expect(find.byType(KeyIcon), findsWidgets);
        expect(find.text('PLAY LEVELS'), findsNothing);

        // Tap ONLY Chest #0 and wait past chestShake (280ms)
        await tester.tap(find.byType(ChestWidget).at(0));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 450));

        var chests = tester
            .widgetList<ChestWidget>(find.byType(ChestWidget))
            .toList();
        expect(chests.where((c) => c.revealed).length, 1);
        expect(chests.where((c) => !c.revealed).length, 8);
        expect(find.text('2 / 3 keys'), findsOneWidget);
        expect(find.text('OPEN 2 CHESTS!'), findsOneWidget);

        // Drain fly overlay before Pick 2
        await tester.pump(const Duration(milliseconds: 700));
        await tester.tap(find.byType(ChestWidget).at(4));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 450));

        chests = tester
            .widgetList<ChestWidget>(find.byType(ChestWidget))
            .toList();
        expect(chests.where((c) => c.revealed).length, 2);
        expect(chests.where((c) => !c.revealed).length, 7);
        expect(find.text('1 / 3 keys'), findsOneWidget);

        // Pick 3 reveals remaining dimmed chests and opens PRIZE CLAIMED summary
        await tester.pump(const Duration(milliseconds: 700));
        await tester.tap(find.byType(ChestWidget).at(8));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 600));

        expect(find.textContaining('PRIZE'), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Profile Edit Name dialog opens & closes 5 consecutive times without _dependents.isEmpty error',
      (tester) async {
        await pumpScreen(tester, const ProfileScreen());
        final initialNameWidget = tester.widget<Text>(
          find.textContaining('Player').first,
        );
        var currentName = initialNameWidget.data!;

        for (var i = 0; i < 5; i++) {
          await tester.tap(find.text(currentName));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));

          expect(find.text('EDIT NAME'), findsWidgets);
          final nextName = 'AcePlayer$i';
          await tester.enterText(find.byType(TextField), nextName);
          await tester.pump();

          await tester.tap(find.text('SAVE'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));

          final err = tester.takeException();
          expect(err, isNull, reason: 'Iteration $i threw: $err');
          expect(find.text(nextName), findsOneWidget);
          currentName = nextName;
        }

        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString('am_player_name'), 'AcePlayer4');
      },
    );

    testWidgets('SettingsDialog contains no debug Animation Test button', (
      tester,
    ) async {
      final prefs = await SharedPreferences.getInstance();
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            home: Builder(
              builder: (ctx) => Scaffold(
                body: TextButton(
                  onPressed: () => showSettingsDialog(ctx),
                  child: const Text('open_settings'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open_settings'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('SETTINGS'), findsWidgets);
      expect(find.textContaining('ANIMATION TEST'), findsNothing);
      expect(find.textContaining('DEBUG'), findsNothing);
    });

    testWidgets(
      'Fly overlay inserts into rootOverlay and cleans up + Complete sequence completes',
      (tester) async {
        final prefs = await SharedPreferences.getInstance();
        final coinTargetKey = GlobalKey();
        final srcKey = GlobalKey();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
            child: MaterialApp(
              home: Builder(
                builder: (ctx) => Scaffold(
                  body: Stack(
                    children: [
                      Positioned(
                        right: 16,
                        top: 24,
                        child: CurrencyBar(coinIconKey: coinTargetKey),
                      ),
                      Center(
                        key: srcKey,
                        child: ElevatedButton(
                          onPressed: () {
                            launchCoinFlyAnimation(
                              context: ctx,
                              sourceKey: srcKey,
                              targetKey: coinTargetKey,
                              coinCount: 3,
                            );
                          },
                          child: const Text('fly_now'),
                        ),
                      ),
                      Positioned(
                        bottom: 24,
                        left: 24,
                        child: ElevatedButton(
                          onPressed: () {
                            showLevelCompleteDialog(
                              context: ctx,
                              levelNumber: 4,
                              score: 12500,
                              coinReward: 40,
                              stars: 3,
                              coinTargetKey: coinTargetKey,
                            );
                          },
                          child: const Text('complete_now'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('fly_now'));
        await tester.pump();
        expect(
          find.byKey(const ValueKey<String>('item_fly_overlay')),
          findsOneWidget,
        );

        await tester.pump(const Duration(milliseconds: 900));
        await tester.pump(const Duration(milliseconds: 200));
        expect(
          find.byKey(const ValueKey<String>('item_fly_overlay')),
          findsNothing,
        );

        await tester.tap(find.text('complete_now'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 650));
        expect(find.text('COMPLETE'), findsWidgets);
        expect(
          find.byKey(const ValueKey<String>('item_fly_overlay')),
          findsOneWidget,
        );

        await tester.pump(const Duration(milliseconds: 900));
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('12 500'), findsOneWidget);
        expect(
          find.byKey(const ValueKey<String>('item_fly_overlay')),
          findsNothing,
        );

        await tester.tap(find.text('OK'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('COMPLETE'), findsNothing);
      },
    );

    testWidgets('All RibbonDialogs open and render without errors', (
      tester,
    ) async {
      final prefs = await SharedPreferences.getInstance();
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            builder: (context, w) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(size: const Size(390, 844), disableAnimations: true),
              child: w ?? const SizedBox.shrink(),
            ),
            home: Builder(
              builder: (ctx) => Scaffold(
                body: Column(
                  children: [
                    TextButton(
                      onPressed: () => showLevelFailedDialog(
                        context: ctx,
                        levelNumber: 20,
                        score: 0,
                      ),
                      child: const Text('open_failed'),
                    ),
                    TextButton(
                      onPressed: () => showLevelCompleteDialog(
                        context: ctx,
                        levelNumber: 20,
                        score: 15200,
                        coinReward: 15,
                      ),
                      child: const Text('open_complete'),
                    ),
                    TextButton(
                      onPressed: () => showPausedDialog(ctx),
                      child: const Text('open_paused'),
                    ),
                    TextButton(
                      onPressed: () => showRestartLevelDialog(ctx),
                      child: const Text('open_restart'),
                    ),
                    TextButton(
                      onPressed: () => showLeaveGameDialog(ctx),
                      child: const Text('open_leave'),
                    ),
                    TextButton(
                      onPressed: () => showPrizeClaimedDialog(
                        context: ctx,
                        coins: 70,
                        gems: 15,
                      ),
                      child: const Text('open_prize'),
                    ),
                    TextButton(
                      onPressed: () => showRewardClaimedDialog(
                        context: ctx,
                        day: 1,
                        coins: 50,
                      ),
                      child: const Text('open_reward'),
                    ),
                    TextButton(
                      onPressed: () => showSettingsDialog(ctx),
                      child: const Text('open_settings'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      Future<void> openAndClose(
        String trigger,
        String expected,
        String close,
      ) async {
        await tester.tap(find.text(trigger));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 900));
        expect(find.text(expected), findsWidgets);
        await tester.tap(find.text(close));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        final err = tester.takeException();
        expect(err, isNull, reason: err?.toString());
      }

      await openAndClose('open_failed', 'FAILED !', 'RETRY');
      await openAndClose('open_complete', 'COMPLETE', 'OK');
      await openAndClose('open_paused', 'PAUSED', 'RESUME');
      await openAndClose('open_restart', 'RESTART LEVEL?', 'RESTART');
      await openAndClose('open_leave', 'LEAVE GAME?', 'LEAVE GAME');
      await openAndClose('open_prize', 'PRIZE CLAIMED!', 'BACK TO TRAY');
      await openAndClose('open_reward', 'REWARD CLAIMED', 'DONE');
      await openAndClose('open_settings', 'SETTINGS', 'DONE');
    });
  });

  group('Phase 6A Gameplay & Retention systems', () {
    test(
      'Mid-level save/restore preserves exact board, hearts, score, and clears on win/fail/restart',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        var prefs = await SharedPreferences.getInstance();
        var container = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        var ctrl = container.read(gameControllerProvider.notifier);
        await ctrl.loadLevel(2);

        // Play 3 free moves cleanly
        for (var m = 0; m < 3; m++) {
          final free = container
              .read(gameControllerProvider)
              .requireValue
              .findFirstFreeArrow()!;
          expect(ctrl.attemptMove(free), MoveAttemptResult.escaped);
        }
        final midState = container.read(gameControllerProvider).requireValue;
        final savedBefore = container.read(storageProvider).savedBoard;
        expect(savedBefore, isNotNull);
        expect(savedBefore!.removedArrowIds.length, 3);
        await Future<void>.delayed(const Duration(milliseconds: 30));
        container.dispose();

        // Simulate cold restart with fresh container reading same SharedPreferences
        prefs = await SharedPreferences.getInstance();
        container = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        addTearDown(container.dispose);
        ctrl = container.read(gameControllerProvider.notifier);
        await ctrl.loadLevel(2);

        final restored = container.read(gameControllerProvider).requireValue;
        expect(
          restored.remainingArrows.length,
          midState.remainingArrows.length,
        );
        expect(restored.lives, midState.lives);
        expect(restored.score, midState.score);
        expect(restored.moveHistory.length, 3);

        // Corrupt JSON in SharedPreferences discards safely without crash
        await prefs.setString('am_saved_board', '{"v":999,"corrupt":true}');
        final corruptContainer = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        addTearDown(corruptContainer.dispose);
        expect(corruptContainer.read(storageProvider).savedBoard, isNull);
      },
    );

    test(
      'Normal vs World modes generate distinct boards and deduct hearts without tutorial immunity',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();
        final container = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        addTearDown(container.dispose);

        // Fresh installs get the guided first level (Classic level 1 only).
        expect(container.read(storageProvider).showTutorial, isTrue);

        // Normal level 1 vs World level 1 have distinct seeds & board layouts.
        final normalLv1 = LevelRepository.instance.generateLevelSync(
          1,
          mode: GameMode.normal,
        );
        final worldLv1 = LevelRepository.instance.generateLevelSync(
          1,
          mode: GameMode.world,
        );
        expect(normalLv1.mode, GameMode.normal);
        expect(worldLv1.mode, GameMode.world);
        expect(
          LevelRepository.seedFor(1, mode: GameMode.normal),
          isNot(LevelRepository.seedFor(1, mode: GameMode.world)),
        );
        expect(
          normalLv1.arrows
              .map((a) => '${a.head.x},${a.head.y}:${a.direction.name}')
              .join('|'),
          isNot(
            worldLv1.arrows
                .map((a) => '${a.head.x},${a.head.y}:${a.direction.name}')
                .join('|'),
          ),
        );

        final ctrl = container.read(gameControllerProvider.notifier);
        await ctrl.loadLevel(2, mode: GameMode.normal);

        final blocked = container
            .read(gameControllerProvider)
            .requireValue
            .findFirstBlockedArrow()!;
        final startLives = container
            .read(gameControllerProvider)
            .requireValue
            .lives;

        // Outside Classic level 1 every blocked tap deducts a heart immediately
        expect(ctrl.attemptMove(blocked), MoveAttemptResult.blocked);
        expect(
          container.read(gameControllerProvider).requireValue.lives,
          startLives - 1,
        );

        // Normal completion advances Normal progress without advancing World progress
        final storage = container.read(storageProvider.notifier);
        await storage.completeLevel(
          level: 1,
          mode: GameMode.normal,
          score: 9000,
          coinReward: 15,
          stars: 3,
        );
        expect(container.read(storageProvider).nextNormalLevel, 2);
        expect(container.read(storageProvider).nextCampaignLevel, 1);

        await storage.completeLevel(
          level: 1,
          mode: GameMode.world,
          score: 9000,
          coinReward: 15,
          stars: 3,
        );
        expect(container.read(storageProvider).nextNormalLevel, 2);
        expect(container.read(storageProvider).nextCampaignLevel, 2);
      },
    );

    test(
      'Revive restores 2 hearts on same board, enforces limits (1 ad / 2 gem), and caps stars below 3',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{'am_gems': 50});
        final prefs = await SharedPreferences.getInstance();
        final container = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        addTearDown(container.dispose);

        await container
            .read(storageProvider.notifier)
            .setTutorialCompleted(true);
        final ctrl = container.read(gameControllerProvider.notifier);
        await ctrl.loadLevel(2, forceFresh: true);

        // Clear 1 arrow first to confirm board progress stays after revive
        final free1 = container
            .read(gameControllerProvider)
            .requireValue
            .findFirstFreeArrow()!;
        ctrl.attemptMove(free1);
        final remainingAfterMove = container
            .read(gameControllerProvider)
            .requireValue
            .remainingArrows
            .length;

        final blk = container
            .read(gameControllerProvider)
            .requireValue
            .findFirstBlockedArrow()!;
        ctrl.attemptMove(blk);
        ctrl.attemptMove(blk);
        ctrl.attemptMove(blk);
        expect(
          container.read(gameControllerProvider).requireValue.status,
          GameStatus.failed,
        );

        // Gem revive costs 20 gems, keeps exact board state, restores 2 hearts
        expect(await ctrl.revive(viaAd: false), isTrue);
        var postRevive = container.read(gameControllerProvider).requireValue;
        expect(postRevive.status, GameStatus.playing);
        expect(postRevive.lives, 2);
        expect(postRevive.remainingArrows.length, remainingAfterMove);
        expect(container.read(storageProvider).gems, 30);

        // Finish level cleanly after revive -> NEVER awards 3 stars
        while (container.read(gameControllerProvider).requireValue.status ==
            GameStatus.playing) {
          final nextFree = container
              .read(gameControllerProvider)
              .requireValue
              .findFirstFreeArrow()!;
          ctrl.attemptMove(nextFree);
        }
        final won = container.read(gameControllerProvider).requireValue;
        expect(won.status, GameStatus.won);
        expect(won.earnedStars, lessThan(3));
      },
    );

    test(
      'Category 50% unlock, 40/80/120★ milestones, Category 1..5 themes, & Adaptive assist counters',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();
        final container = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        addTearDown(container.dispose);

        final storage = container.read(storageProvider.notifier);
        // Earn 19 cleared levels in Category 1 -> Category 2 STILL locked (<20/40)
        for (var lv = 1; lv <= 19; lv++) {
          await storage.completeLevel(
            level: lv,
            score: 15000,
            coinReward: 15,
            stars: 3,
          );
        }
        expect(container.read(storageProvider).isCategoryUnlocked(2), isFalse);

        // Complete 20th..30th level (50% of 40 + 90 stars) -> unlocks Cat 2 & Cat 1 Emerald theme
        for (var lv = 20; lv <= 30; lv++) {
          await storage.completeLevel(
            level: lv,
            score: 15000,
            coinReward: 15,
            stars: 3,
          );
        }
        var st = container.read(storageProvider);
        expect(st.starsInCategory(1), 90);
        expect(st.isCategoryUnlocked(2), isTrue);
        expect(st.isLevelUnlocked(41), isTrue);
        expect(st.isLevelUnlocked(45), isTrue); // Item 2 Stage 1 in Cat 2 open!
        expect(
          st.isLevelUnlocked(46),
          isFalse,
        ); // Item 2 Stage 2 locked until 45 cleared!
        expect(st.isWorldMilestoneReady(1, 40), isTrue);
        expect(st.isWorldMilestoneReady(1, 80), isTrue);
        expect(st.isWorldMilestoneReady(1, 120), isFalse);

        // Latest category played routes Home nextCampaignLevel to next unfinished in Cat 2
        await storage.setLastCategoryIndex(2);
        expect(container.read(storageProvider).nextCampaignLevel, 41);

        final c1Theme = ShopCatalog.exclusiveThemeForCategory(1)!;
        expect(st.hasThemeUnlocked(c1Theme), isTrue);

        final r40 = await storage.claimWorldMilestone(1, 40);
        expect(r40, isNotNull);
        expect(r40!.coins, greaterThan(0));
        // Cannot claim duplicate milestone
        expect(await storage.claimWorldMilestone(1, 40), isNull);
        expect(prefs.getString('am_cat_milestones')!.startsWith('1'), isTrue);

        // Adaptive assist: 3 fails tracks streak; 5 fails gives +1 heart & caps stars at 2
        for (var f = 0; f < 5; f++) {
          await storage.recordLevelFailure(level: 31);
        }
        expect(container.read(storageProvider).failStreakFor(31), 5);

        final ctrl = container.read(gameControllerProvider.notifier);
        await ctrl.loadLevel(31);
        final assisted = container.read(gameControllerProvider).requireValue;
        expect(assisted.adaptiveExtraHeart, isTrue);
        expect(assisted.maxLives, 4); // Normal 3 + 1 adaptive heart
        expect(assisted.earnedStars, 2); // Capped at 2 even with 0 hearts lost

        // Winning clears fail streak
        while (container.read(gameControllerProvider).requireValue.status ==
            GameStatus.playing) {
          final nextFree = container
              .read(gameControllerProvider)
              .requireValue
              .findFirstFreeArrow()!;
          ctrl.attemptMove(nextFree);
        }
        await Future<void>.delayed(const Duration(milliseconds: 30));
        expect(container.read(storageProvider).failStreakFor(31), 0);
      },
    );

    test(
      'Daily & Weekly Achievements reset cleanly by date/Monday & unlock bonus chests',
      () {
        final day1 = DailyAchievementsState.resolveForDate(null, '2026-12-04');
        final day2 = DailyAchievementsState.resolveForDate(
          day1.toJson(),
          '2026-12-05',
        );
        expect(day1.slots.length, 3);
        expect(day2.dateKey, '2026-12-05');
        expect(day2.slots.every((s) => s.progress == 0 && !s.claimed), isTrue);

        const wk1Key = '2026-11-30';
        const wk2Key = '2026-12-07';

        final wk1 = WeeklyAchievementsState.resolveForWeek(null, wk1Key);
        final wk2 = WeeklyAchievementsState.resolveForWeek(
          wk1.toJson(),
          wk2Key,
        );
        expect(wk1.slots.length, 5);
        expect(WeeklyAchievementsState.bonusChestGems, 25);
        expect(wk2.weekKey, wk2Key);
        expect(wk2.slots.every((s) => s.progress == 0 && !s.claimed), isTrue);
      },
    );

    testWidgets(
      'AchievementsScreen tabs & LevelFailedDialog show REVIVE/RETRY/Home',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{'am_gems': 10});
        final prefs = await SharedPreferences.getInstance();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
            child: MaterialApp(home: const AchievementsScreen()),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('ACHIEVEMENTS'), findsWidgets);
        expect(find.text('DAILY'), findsWidgets);
        expect(find.text('WEEKLY'), findsWidgets);
        await tester.tap(find.text('WEEKLY').first);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        await tester.drag(
          find.byType(SingleChildScrollView).last,
          const Offset(0, -400),
        );
        await tester.pump();
        expect(find.textContaining('MILESTONE'), findsWidgets);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
            child: MaterialApp(
              home: Builder(
                builder: (ctx) => Scaffold(
                  body: TextButton(
                    onPressed: () => showLevelFailedDialog(
                      context: ctx,
                      levelNumber: 2,
                      score: 200,
                      playerGems: 10,
                    ),
                    child: const Text('open_fail'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('open_fail'));
        await tester.pumpAndSettle();
        expect(find.text('REVIVE'), findsOneWidget);
        // Gems can't be bought any more, so no "GET GEMS" shortcut appears.
        expect(find.text('GET GEMS'), findsNothing);
        expect(find.text('RETRY'), findsOneWidget);
        expect(find.text('HOME'), findsOneWidget);
        await tester.tap(find.text('RETRY'));
        await tester.pumpAndSettle();
      },
    );
  });

  group('Phase 6B platform, ads, IAP, notifications, i10n, share & backup', () {
    test(
      'Interstitial pacing enforces Lv8+, every 3 wins, 90s cooldown, & removeAds',
      () async {
        final adSvc = MockAdService.instance;
        adSvc.resetInterstitialPacingForTest();
        adSvc.mockInterstitialReady = true;

        // Never during tutorial or below level 8
        expect(
          await adSvc.maybeShowInterstitialAfterWin(
            levelNumber: 2,
            removeAds: false,
            isTutorial: true,
          ),
          isFalse,
        );
        expect(
          await adSvc.maybeShowInterstitialAfterWin(
            levelNumber: 7,
            removeAds: false,
            isTutorial: false,
          ),
          isFalse,
        );

        // Wins 1 & 2 at Lv8+ do not trigger; win 3 triggers!
        expect(
          await adSvc.maybeShowInterstitialAfterWin(
            levelNumber: 8,
            removeAds: false,
            isTutorial: false,
          ),
          isFalse,
        );
        expect(
          await adSvc.maybeShowInterstitialAfterWin(
            levelNumber: 9,
            removeAds: false,
            isTutorial: false,
          ),
          isFalse,
        );
        expect(
          await adSvc.maybeShowInterstitialAfterWin(
            levelNumber: 10,
            removeAds: false,
            isTutorial: false,
          ),
          isTrue,
        );

        // Within 90s cooldown, even 3 more wins won't fire again
        for (var i = 0; i < 3; i++) {
          expect(
            await adSvc.maybeShowInterstitialAfterWin(
              levelNumber: 11 + i,
              removeAds: false,
              isTutorial: false,
            ),
            isFalse,
          );
        }

        // Never when removeAds is true
        adSvc.resetInterstitialPacingForTest();
        for (var i = 0; i < 4; i++) {
          expect(
            await adSvc.maybeShowInterstitialAfterWin(
              levelNumber: 20 + i,
              removeAds: true,
              isTutorial: false,
            ),
            isFalse,
          );
        }
      },
    );

    testWidgets('Rewarded ads grant reward ONLY on rewarded status', (
      tester,
    ) async {
      final adSvc = MockAdService.instance;
      adSvc.simulatedDuration = Duration.zero;
      BuildContext? capturedCtx;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (ctx) {
              capturedCtx = ctx;
              return const Scaffold(body: SizedBox.shrink());
            },
          ),
        ),
      );

      adSvc.mockRewardReady = false;
      expect(
        await adSvc.showRewardedAd(
          capturedCtx!,
          placement: AdPlacement.freeHint,
        ),
        AdShowStatus.notReady,
      );

      adSvc.mockRewardReady = true;
      adSvc.simulateUserCancelRewarded = true;
      expect(
        await adSvc.showRewardedAd(
          capturedCtx!,
          placement: AdPlacement.freeHint,
        ),
        AdShowStatus.dismissedWithoutReward,
      );

      adSvc.simulateUserCancelRewarded = false;
      expect(
        await adSvc.showRewardedAd(
          capturedCtx!,
          placement: AdPlacement.freeHint,
        ),
        AdShowStatus.rewarded,
      );
    });

    test(
      'InAppPurchaseService blocks pending/canceled/error and duplicate transactions',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();
        final container = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        addTearDown(container.dispose);

        final storage = container.read(storageProvider.notifier);
        final iap = InAppPurchaseService.instance;

        PurchaseDetails makeDetails(
          String productId,
          PurchaseStatus status, {
          String? purchaseId,
        }) => PurchaseDetails(
          purchaseID: purchaseId,
          productID: productId,
          verificationData: PurchaseVerificationData(
            localVerificationData: 'local_$productId',
            serverVerificationData: 'server_$productId',
            source: 'google_play',
          ),
          transactionDate: '1700000000000',
          status: status,
        );

        // Pending / canceled / error must not unlock anything
        expect(
          await iap.processPurchaseDetails(
            makeDetails(
              ShopCatalog.removeAdsProductId,
              PurchaseStatus.pending,
              purchaseId: 'GPA.PEND',
            ),
            storageOverride: storage,
          ),
          isFalse,
        );
        expect(
          await iap.processPurchaseDetails(
            makeDetails(
              ShopCatalog.removeAdsProductId,
              PurchaseStatus.canceled,
              purchaseId: 'GPA.CANC',
            ),
            storageOverride: storage,
          ),
          isFalse,
        );
        expect(container.read(storageProvider).removeAds, isFalse);

        // Purchased grants entitlement and records transaction ID
        expect(
          await iap.processPurchaseDetails(
            makeDetails(
              ShopCatalog.removeAdsProductId,
              PurchaseStatus.purchased,
              purchaseId: 'GPA.1001',
            ),
            storageOverride: storage,
          ),
          isTrue,
        );
        expect(container.read(storageProvider).removeAds, isTrue);

        // Replaying the same transaction ID is rejected
        expect(
          await iap.processPurchaseDetails(
            makeDetails(
              ShopCatalog.removeAdsProductId,
              PurchaseStatus.purchased,
              purchaseId: 'GPA.1001',
            ),
            storageOverride: storage,
          ),
          isFalse,
        );

        // Restoring Starter Bundle credits exactly once, never twice
        expect(
          await iap.processPurchaseDetails(
            makeDetails(
              ShopCatalog.starterBundleProductId,
              PurchaseStatus.restored,
              purchaseId: 'GPA.SB1',
            ),
            storageOverride: storage,
          ),
          isTrue,
        );
        final coinsAfterRestore = container.read(storageProvider).coins;
        expect(coinsAfterRestore, ShopCatalog.starterBundleCoins);
        expect(container.read(storageProvider).starterBundleOwned, isTrue);

        expect(
          await iap.processPurchaseDetails(
            makeDetails(
              ShopCatalog.starterBundleProductId,
              PurchaseStatus.restored,
              purchaseId: 'GPA.SB2',
            ),
            storageOverride: storage,
          ),
          isTrue,
        );
        expect(container.read(storageProvider).coins, coinsAfterRestore);
      },
    );

    test(
      'NotificationSchedulePlan enforces <= 1/day local reminders & cancel rules',
      () {
        expect(
          NotificationSchedulePlan.computeNext(
            nowLocal: DateTime(2026, 12, 4, 14, 0),
            remindersEnabled: false,
            canClaimDailyToday: true,
          ),
          isNull,
        );

        // Unclaimed before 19:00 -> tonight 19:30 (single reminder today)
        final streakPlan = NotificationSchedulePlan.computeNext(
          nowLocal: DateTime(2026, 12, 4, 14, 0),
          remindersEnabled: true,
          canClaimDailyToday: true,
        )!;
        expect(streakPlan.kind, ReminderKind.streakSave);
        expect(streakPlan.scheduledLocal, DateTime(2026, 12, 4, 19, 30));

        // Already claimed today -> tomorrow 10:00 AM local (never extra same-day)
        final tomorrowPlan = NotificationSchedulePlan.computeNext(
          nowLocal: DateTime(2026, 12, 4, 14, 0),
          remindersEnabled: true,
          canClaimDailyToday: false,
          freeGiftReadyAtLocal: DateTime(2026, 12, 4, 18, 0),
        )!;
        expect(tomorrowPlan.dayKey, '2026-12-05');
        expect(tomorrowPlan.scheduledLocal, DateTime(2026, 12, 5, 10, 0));
      },
    );

    test('English-only localizations & Android backup rules exist', () {
      expect(AppLocalizations.supportedLocales.length, 1);
      expect(AppLocalizations.supportedLocales.first.languageCode, 'en');
      expect(File('assets/images/logo.png').existsSync(), isTrue);

      final manifest = File(
        'android/app/src/main/AndroidManifest.xml',
      ).readAsStringSync();
      final backupRules = File(
        'android/app/src/main/res/xml/backup_rules.xml',
      ).readAsStringSync();
      final extractRules = File(
        'android/app/src/main/res/xml/data_extraction_rules.xml',
      ).readAsStringSync();
      expect(manifest, contains('android:allowBackup="true"'));
      expect(manifest, contains('@xml/backup_rules'));
      expect(manifest, contains('@xml/data_extraction_rules'));
      expect(manifest, contains('POST_NOTIFICATIONS'));
      expect(backupRules, contains('FlutterSharedPreferences.xml'));
      expect(extractRules, contains('FlutterSharedPreferences.xml'));
    });
  });

  group('Phase 7A UI cleanup, Home/Profile/Achievements & key-once fix', () {
    testWidgets(
      'Home tile positions, Profile full-page layout, Settings cleanup & no Share button',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          'am_player_name': 'TesterPro',
          'am_coins': 12500,
          'am_gems': 120,
          'am_keys': 3,
        });
        final prefs = await SharedPreferences.getInstance();
        final seedContainer = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        await seedContainer
            .read(storageProvider.notifier)
            .completeLevel(level: 1, score: 12500, coinReward: 250, stars: 3);
        seedContainer.dispose();

        // Home: PRIZE on left, DAILY + ACHIEVEMENTS stacked on right, no QUESTS
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
            child: const MaterialApp(home: HomeScreen()),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('QUESTS'), findsNothing);
        expect(find.text('PRIZE'), findsWidgets);
        expect(find.text('DAILY'), findsWidgets);
        expect(find.text('ACHIEVEMENTS'), findsWidgets);
        expect(find.byType(TrophyMedalArtwork), findsOneWidget);
        expect(find.byType(HomeArrowEmblem), findsOneWidget);
        expect(find.byType(BrandLogoImage), findsNothing);

        expect(find.text('CHALLENGE'), findsWidgets);
        final challengeBox = tester.getRect(find.text('CHALLENGE').first);
        final prizeBox = tester.getRect(find.byType(ChestArtwork).first);
        expect(challengeBox.left < 80, isTrue);
        expect(challengeBox.top < prizeBox.top, isTrue);
        final dailyBox = tester.getRect(
          find.byType(DailyCalendarArtwork).first,
        );
        final achBox = tester.getRect(find.byType(TrophyMedalArtwork).first);
        expect(prizeBox.left < 80, isTrue);
        expect(dailyBox.right > 310, isTrue);
        expect(achBox.right > 310, isTrue);
        expect(achBox.top > dailyBox.top, isTrue);

        // Profile: full-page layout, no SHARE button, rich 3D game stat artworks
        await tester.pumpWidget(
          ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
            child: const MaterialApp(home: ProfileScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('TesterPro'), findsOneWidget);
        expect(find.text('LEVELS CLEARED'), findsOneWidget);
        expect(find.text('LEVELS CLEARED  1 / 1040'), findsOneWidget);
        expect(find.text('SHARE'), findsNothing);
        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, -240),
        );
        await tester.pumpAndSettle();
        expect(find.text('TOTAL STARS'), findsOneWidget);
        expect(find.text('DAILY STREAK'), findsOneWidget);
        expect(find.text('COINS EARNED'), findsOneWidget);
        expect(find.text('KEYS COLLECTED'), findsOneWidget);
        expect(find.text('BEST SCORE'), findsOneWidget);
        expect(find.text('12,500'), findsOneWidget);
        expect(find.byType(StatBadgeIcon, skipOffstage: false), findsNothing);
        expect(
          find.byType(LevelFlagArtwork, skipOffstage: false),
          findsNWidgets(2),
        );
        expect(
          find.byType(StreakFlameArtwork, skipOffstage: false),
          findsOneWidget,
        );
        expect(
          find.byType(TrophyMedalArtwork, skipOffstage: false),
          findsOneWidget,
        );
        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, -320),
        );
        await tester.pumpAndSettle();
        expect(find.text('EQUIPPED ARROW THEME'), findsOneWidget);
        expect(find.text('CHANGE'), findsWidgets);
        expect(find.text('SETTINGS'), findsWidgets);

        // LevelCompleteDialog has no SHARE button
        await tester.pumpWidget(
          ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
            child: MaterialApp(
              home: Builder(
                builder: (ctx) => Scaffold(
                  body: TextButton(
                    onPressed: () => showLevelCompleteDialog(
                      context: ctx,
                      levelNumber: 10,
                      score: 9000,
                      coinReward: 75,
                      stars: 3,
                    ),
                    child: const Text('open_win'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open_win'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('COMPLETE'), findsWidgets);
        expect(find.text('SHARE'), findsNothing);
        await tester.tap(find.text('OK').first);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        // SettingsDialog has neither How to play nor extra language selectors
        await tester.pumpWidget(
          ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
            child: MaterialApp(
              home: Builder(
                builder: (ctx) => Scaffold(
                  body: TextButton(
                    onPressed: () => showSettingsDialog(ctx),
                    child: const Text('open_settings'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open_settings'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text('SETTINGS'), findsWidgets);
        expect(find.text('How to play'), findsNothing);
        expect(find.text('Language'), findsNothing);
        expect(find.text('हिन्दी'), findsNothing);
        await tester.tap(find.text('DONE').first);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
      },
    );

    test(
      'Golden key collected once per level: quits stay unclaimed, fail/retry/replay never re-spawn or re-grant',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();
        final container = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        addTearDown(container.dispose);

        await container
            .read(storageProvider.notifier)
            .setTutorialCompleted(true);

        // Find first two keyed levels in levels 1..20 (tutorial Lv1..2 may or may not have keys)
        final keyedLevels = <int>[];
        for (int lv = 1; lv <= 20; lv++) {
          final gen = LevelRepository.instance.generateLevelSync(lv);
          if (gen.keyArrowId != null) {
            keyedLevels.add(lv);
            if (keyedLevels.length == 2) break;
          }
        }
        expect(keyedLevels.length, 2);
        final lvA = keyedLevels[0];
        final lvB = keyedLevels[1];

        final ctrl = container.read(gameControllerProvider.notifier);

        // 1) Quit without collecting the key -> key stays available on reload
        await ctrl.loadLevel(lvA, forceFresh: true);
        var stateA = container.read(gameControllerProvider).requireValue;
        final keyIdA = stateA.level.keyArrowId!;
        final keyPieceA = stateA.remainingArrows.firstWhere(
          (a) => a.id == keyIdA,
        );
        final nonKeyFree = stateA.remainingArrows.firstWhere(
          (a) => a.id != keyIdA && stateA.isArrowFree(a),
        );
        ctrl.attemptMove(nonKeyFree);
        expect(container.read(storageProvider).keys, 0);
        expect(
          container.read(storageProvider).isLevelKeyCollected(lvA),
          isFalse,
        );

        await ctrl.loadLevel(lvA, forceFresh: true);
        stateA = container.read(gameControllerProvider).requireValue;
        expect(stateA.level.keyArrowId, keyIdA);

        // 2) Collect key -> clears flag immediately, increments keys once, never re-appears on replay
        // Clear blockers until keyPieceA is free if needed
        while (!container
            .read(gameControllerProvider)
            .requireValue
            .isArrowFree(keyPieceA)) {
          final st = container.read(gameControllerProvider).requireValue;
          final free = st.remainingArrows.firstWhere(
            (a) => a.id != keyIdA && st.isArrowFree(a),
          );
          ctrl.attemptMove(free);
        }
        ctrl.attemptMove(keyPieceA);
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(container.read(storageProvider).keys, 1);
        expect(
          container.read(storageProvider).isLevelKeyCollected(lvA),
          isTrue,
        );
        expect(prefs.getString('am_keys_collected_packed'), isNotNull);

        // Replay same level -> keyArrowId is stripped
        await ctrl.loadLevel(lvA, forceFresh: true);
        expect(
          container.read(gameControllerProvider).requireValue.level.keyArrowId,
          isNull,
        );

        // 3) Collect key on lvB, then FAIL level -> retry must NOT respawn or re-grant key
        await ctrl.loadLevel(lvB, forceFresh: true);
        final stateB0 = container.read(gameControllerProvider).requireValue;
        final keyIdB = stateB0.level.keyArrowId!;
        final keyPieceB = stateB0.remainingArrows.firstWhere(
          (a) => a.id == keyIdB,
        );
        while (!container
            .read(gameControllerProvider)
            .requireValue
            .isArrowFree(keyPieceB)) {
          final st = container.read(gameControllerProvider).requireValue;
          final free = st.remainingArrows.firstWhere(
            (a) => a.id != keyIdB && st.isArrowFree(a),
          );
          ctrl.attemptMove(free);
        }
        ctrl.attemptMove(keyPieceB);
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(container.read(storageProvider).keys, 2);
        expect(
          container.read(storageProvider).isLevelKeyCollected(lvB),
          isTrue,
        );

        // Trigger failure via blocked taps
        var stateB = container.read(gameControllerProvider).requireValue;
        final blockedB = stateB.findFirstBlockedArrow();
        if (blockedB != null) {
          while (container.read(gameControllerProvider).requireValue.status ==
              GameStatus.playing) {
            ctrl.attemptMove(blockedB);
          }
          expect(
            container.read(gameControllerProvider).requireValue.status,
            GameStatus.failed,
          );
        }

        // Reload lvB after failing -> key must remain collected & null on board
        await ctrl.loadLevel(lvB, forceFresh: true);
        expect(
          container.read(gameControllerProvider).requireValue.level.keyArrowId,
          isNull,
        );
        expect(container.read(storageProvider).keys, 2);

        // 4) Daily puzzle never has a key
        await ctrl.loadLevel(1, isDaily: true, forceFresh: true);
        expect(
          container.read(gameControllerProvider).requireValue.level.keyArrowId,
          isNull,
        );
      },
    );

    testWidgets(
      'Phase 7B: ItemCompletedDialog full-color reveal renders cleanly & closes',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (ctx) => Scaffold(
                body: TextButton(
                  onPressed: () => showItemCompletedDialog(
                    context: ctx,
                    item: CategoryCatalog.allItems.first,
                  ),
                  child: const Text('open_item_done'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open_item_done'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.text('ITEM COMPLETED'), findsWidgets);
        expect(find.text('APPLE'), findsOneWidget);
        expect(find.text('Full Color Unlocked!'), findsOneWidget);
        await tester.tap(find.text('AWESOME'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
      },
    );
  });

  group('Phase 8 redesign, LevelDisplayInfo, Coming Soon & Prize 9-chest fixes', () {
    test(
      'LevelDisplayInfo formats all 1..1040 campaign levels and daily identically & survives resume',
      () async {
        for (var lv = 1; lv <= 1040; lv++) {
          final info = LevelDisplayInfo.fromCampaignLevel(lv);
          expect(info.globalNumber, lv);
          expect(info.tierInItem, inInclusiveRange(1, 4));
          expect(info.isDaily, isFalse);
          final expectedItem = CategoryCatalog.itemForLevel(lv);
          final expectedTier = CategoryCatalog.itemStageForLevel(lv);
          final expectedCat = CategoryCatalog.categoryForLevel(lv);
          // Shape levels never show a level number.
          expect(info.primaryLabel, expectedItem.name.toUpperCase());
          expect(info.primaryLabel.contains('LEVEL'), isFalse);
          expect(info.stageLabel, 'STAGE $expectedTier');
          expect(
            info.secondaryLabel,
            '${expectedCat.name} • Stage $expectedTier/4',
          );
          // Classic levels keep their number.
          expect(
            LevelDisplayInfo.fromNormalLevel(lv).primaryLabel,
            'LEVEL ${lv.toString().padLeft(2, '0')}',
          );
        }

        final dailyInfo = LevelDisplayInfo.daily();
        expect(dailyInfo.isDaily, isTrue);
        expect(dailyInfo.primaryLabel, 'DAILY PUZZLE');

        // Simulate saving Level 41 in progress and resuming after app restart
        SharedPreferences.setMockInitialValues(<String, Object>{
          'am_unlocked_level': 45,
        });
        var prefs = await SharedPreferences.getInstance();
        final c1 = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        await c1
            .read(storageProvider.notifier)
            .saveBoardSession(
              const SavedGameSession(
                levelNumber: 41,
                isDaily: false,
                dailyDateKey: '',
                seed: 12345,
                cols: 9,
                rows: 11,
                difficultyName: 'normal',
                removedArrowIds: <String>['a0'],
                moveScoreDeltas: <int>[120],
                lives: 3,
                maxLives: 3,
                score: 120,
                keyCollected: false,
                usedAnyHint: false,
              ),
            );
        c1.dispose();

        // New ProviderContainer simulates process restart
        prefs = await SharedPreferences.getInstance();
        final c2 = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        addTearDown(c2.dispose);
        final restored = c2.read(storageProvider).savedBoard;
        expect(restored, isNotNull);
        expect(restored!.levelNumber, 41);
        expect(
          LevelDisplayInfo.resolve(
            levelNumber: restored.levelNumber,
            isDaily: restored.isDaily,
          ).primaryLabel,
          CategoryCatalog.itemForLevel(41).name.toUpperCase(),
        );
      },
    );

    testWidgets(
      'Home pill shows Normal level & World GameScreen shows World item label',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          'am_normal_unlocked_level': 41,
          'am_unlocked_level': 45,
          'am_last_category_index': 2,
        });
        final prefs = await SharedPreferences.getInstance();
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
            child: const MaterialApp(home: HomeScreen()),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('LEVEL 41'), findsOneWidget);

        await tester.runAsync(() async {
          await LevelRepository.instance.loadLevel(41, mode: GameMode.normal);
          await LevelRepository.instance.loadLevel(41, mode: GameMode.world);
        });
        await tester.pumpWidget(
          ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
            child: const MaterialApp(
              home: GameScreen(levelNumber: 41, mode: GameMode.normal),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text('LEVEL 41'), findsOneWidget);
        expect(find.text('Classic Board'), findsOneWidget);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
            child: const MaterialApp(
              home: GameScreen(levelNumber: 41, mode: GameMode.world),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        final info41 = LevelDisplayInfo.fromCampaignLevel(41);
        expect(find.text('LEVEL 41'), findsNothing);
        expect(find.text(info41.primaryLabel), findsOneWidget);
        expect(find.text(info41.secondaryLabel), findsOneWidget);
        // Dispose cleanly & drain prefetch timers
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 2));
      },
    );

    testWidgets(
      'Shop has no real-money items: only Themes, Style, Keys & Extras',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          'am_coins': 500,
          'am_gems': 50,
          'am_keys': 0,
        });
        final prefs = await SharedPreferences.getInstance();
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
            child: const MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: ShopScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(ShopTab.values, <ShopTab>[
          ShopTab.themes,
          ShopTab.style,
          ShopTab.keys,
          ShopTab.extras,
        ]);
        expect(find.text('COMING SOON'), findsNothing);
        expect(find.text('SOON'), findsNothing);
        expect(find.text('GEMS'), findsNothing);
        expect(find.textContaining('Rs '), findsNothing);

        await tester.tap(find.text('EXTRAS'));
        await tester.pumpAndSettle();
        expect(find.text('COMING SOON'), findsNothing);
        expect(find.textContaining('REMOVE ADS'), findsNothing);
        expect(find.textContaining('STARTER'), findsNothing);
        expect(find.textContaining('Rs '), findsNothing);
        // Hint pack is the last "100 COINS" button (Show Path booster also costs 100).
        await tester.ensureVisible(find.text('100 COINS').last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('100 COINS').last);
        await tester.pumpAndSettle();
        expect(prefs.getInt('am_coins'), 400);
        expect(prefs.getInt('am_bonus_hints'), 5);

        await tester.tap(find.text('KEYS'));
        await tester.pumpAndSettle();
        expect(find.textContaining('GEMS'), findsWidgets);
      },
    );

    testWidgets(
      'PrizeMachine: every chest slot 0..8 opens when tapped & 3rd pick flips BEFORE summary dialog',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        for (var slot = 0; slot < 9; slot++) {
          SharedPreferences.setMockInitialValues(<String, Object>{
            'am_keys': 3,
          });
          final prefs = await SharedPreferences.getInstance();

          await tester.pumpWidget(
            ProviderScope(
              overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
              child: const MaterialApp(home: PrizeMachineScreen()),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));

          await tester.tap(find.byType(ChestWidget).at(slot));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 450));

          final chests = tester
              .widgetList<ChestWidget>(find.byType(ChestWidget))
              .toList();
          expect(
            chests[slot].revealed,
            isTrue,
            reason: 'Chest slot $slot did not reveal when tapped',
          );
          expect(
            chests.where((c) => c.revealed).length,
            1,
            reason: 'Exactly 1 chest should open on slot $slot tap',
          );
          // Drain fly overlay
          await tester.pump(const Duration(milliseconds: 800));
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(milliseconds: 200));
        }

        // Now play full 3-pick sequence ending with bottom-right slot 8:
        // 3rd chest must reveal BEFORE preview flip and BEFORE PRIZE CLAIMED! popup.
        SharedPreferences.setMockInitialValues(<String, Object>{'am_keys': 3});
        final prefs = await SharedPreferences.getInstance();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
            child: const MaterialApp(home: PrizeMachineScreen()),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        for (final pick in const [0, 4]) {
          await tester.tap(find.byType(ChestWidget).at(pick));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 450));
          await tester.pump(const Duration(milliseconds: 700));
        }

        // Tap bottom-right chest (slot 8) for Pick 3
        await tester.tap(find.byType(ChestWidget).at(8));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        // Right after 3rd chest finishes shaking, slot 8 itself MUST be revealed
        // while remaining 6 are still closed and PRIZE CLAIMED! is NOT yet shown.
        var chests = tester
            .widgetList<ChestWidget>(find.byType(ChestWidget))
            .toList();
        expect(chests[8].revealed, isTrue);
        expect(chests[8].isPreview, isFalse);
        expect(chests.where((c) => c.revealed).length, 3);
        expect(find.text('PRIZE CLAIMED!'), findsNothing);

        // Advance past remaining preview flip -> remaining 6 preview chests open
        await tester.pump(const Duration(milliseconds: 560));
        chests = tester
            .widgetList<ChestWidget>(find.byType(ChestWidget))
            .toList();
        expect(chests.where((c) => c.revealed).length, 9);

        // Advance past summary delay -> PRIZE CLAIMED! appears
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.text('PRIZE CLAIMED!'), findsWidgets);
      },
    );

    testWidgets(
      'AppSizes proportions & zero overflow across 320..480 widths + 1.6x textScale',
      (tester) async {
        for (final width in const [320.0, 360.0, 390.0, 412.0, 480.0]) {
          final screenSize = Size(width, width == 320.0 ? 568.0 : 844.0);
          for (final scaleFactor in const [1.0, 1.6]) {
            if (scaleFactor > 1.0 && width != 390.0) continue;
            tester.view.physicalSize = screenSize;
            tester.view.devicePixelRatio = 1.0;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);

            SharedPreferences.setMockInitialValues(<String, Object>{
              'am_tutorial_done': true,
            });
            final prefs = await SharedPreferences.getInstance();

            for (final screen in <Widget>[
              const SplashScreen(autoNavigate: false),
              const HomeScreen(),
              const ShopScreen(),
              const ProfileScreen(),
              const WorldsScreen(),
              const GameScreen(levelNumber: 1),
            ]) {
              await tester.pumpWidget(
                ProviderScope(
                  overrides: [
                    sharedPreferencesProvider.overrideWithValue(prefs),
                  ],
                  child: MaterialApp(
                    localizationsDelegates:
                        AppLocalizations.localizationsDelegates,
                    supportedLocales: AppLocalizations.supportedLocales,
                    builder: (ctx, child) => MediaQuery(
                      data: MediaQuery.of(
                        ctx,
                      ).copyWith(textScaler: TextScaler.linear(scaleFactor)),
                      child: child!,
                    ),
                    home: screen,
                  ),
                ),
              );
              await tester.pump();
              await tester.pump(const Duration(milliseconds: 350));
              if (width == 390.0 &&
                  scaleFactor == 1.0 &&
                  screen is HomeScreen) {
                expect(
                  AppSizes.roundButton(tester.element(find.byType(HomeScreen))),
                  40.0,
                );
                expect(
                  AppSizes.bottomNavTileHeight(
                    tester.element(find.byType(HomeScreen)),
                  ),
                  52.0,
                );
                expect(
                  AppSizes.bottomNavIcon(
                    tester.element(find.byType(HomeScreen)),
                  ),
                  24.0,
                );
                expect(
                  AppSizes.currencyIcon(
                    tester.element(find.byType(HomeScreen)),
                  ),
                  17.0,
                );
                expect(
                  AppSizes.homeTileSize(
                    tester.element(find.byType(HomeScreen)),
                  ),
                  56.0,
                );
              }
              expect(
                tester.takeException(),
                isNull,
                reason:
                    '${screen.runtimeType} threw at $screenSize x$scaleFactor',
              );
              await tester.pumpWidget(const SizedBox.shrink());
              await tester.pump(const Duration(seconds: 2));
            }
          }
        }
      },
    );
  });

  group('Three play modes: Classic list, Shapes, Daily Challenge', () {
    testWidgets(
      'Classic level list shows stars, locks and resumes nothing by default',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          'am_normal_unlocked_level': 3,
          'am_normal_stars_packed': '32',
        });
        final prefs = await SharedPreferences.getInstance();
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
            child: const MaterialApp(home: ClassicLevelsScreen()),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('LEVELS'), findsWidgets);
        expect(find.text('CLASSIC GRID'), findsOneWidget);
        expect(find.text('LEVEL 03'), findsOneWidget);
        expect(find.text('2 / 1040 cleared'), findsOneWidget);
        expect(find.text('PLAY'), findsOneWidget);
        expect(find.byKey(const ValueKey('classic_level_1')), findsOneWidget);
        expect(find.byKey(const ValueKey('classic_level_4')), findsOneWidget);

        // Level 4 is locked: tapping shows a hint instead of opening the game.
        await tester.tap(find.byKey(const ValueKey('classic_level_4')));
        await tester.pump();
        expect(find.text('Clear LEVEL 03 to unlock LEVEL 04!'), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 2));
      },
    );

    testWidgets(
      'Home pill shows Classic level even when a Shape board is saved',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          'am_normal_unlocked_level': 7,
        });
        final prefs = await SharedPreferences.getInstance();
        final c = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        await c
            .read(storageProvider.notifier)
            .saveBoardSession(
              const SavedGameSession(
                levelNumber: 41,
                isDaily: false,
                mode: GameMode.world,
                dailyDateKey: '',
                seed: 1,
                cols: 9,
                rows: 11,
                difficultyName: 'normal',
                removedArrowIds: <String>[],
                moveScoreDeltas: <int>[],
                lives: 3,
                maxLives: 3,
                score: 0,
                keyCollected: false,
                usedAnyHint: false,
              ),
            );
        c.dispose();

        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
            child: const MaterialApp(home: HomeScreen()),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('LEVEL 07'), findsOneWidget);
        expect(find.text('CONTINUE'), findsOneWidget);
        expect(find.byIcon(Icons.grid_view_rounded), findsOneWidget);
        expect(find.text('CHALLENGE'), findsWidgets);
      },
    );
  });

  group('Challenge calendar, ad rewards, harder goals & art', () {
    testWidgets(
      'Challenge calendar marks solved, today, missed and future days',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          'am_daily_challenge_history': <String>['2026-12-02', '2026-12-05'],
          // Today solved before the history existed (older saves).
          'am_last_challenge_date': '2026-12-06',
        });
        final prefs = await SharedPreferences.getInstance();
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
            child: MaterialApp(
              home: ChallengeScreen(now: DateTime(2026, 12, 6, 10)),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('CHALLENGE'), findsWidgets);
        expect(find.text("TODAY'S PUZZLE"), findsOneWidget);
        expect(find.text('DECEMBER 2026'), findsWidgets);
        expect(find.text('DONE'), findsOneWidget);
        // Dec 5 + Dec 6 solved -> 2 day streak; 3 of 6 days solved.
        expect(find.text('DAYS STREAK'), findsOneWidget);
        expect(find.text('3 / 6'), findsOneWidget);
        for (var d = 1; d <= 31; d++) {
          expect(find.byKey(ValueKey('challenge_day_$d')), findsOneWidget);
        }

        // Future day: locked hint, no navigation.
        await tester.tap(find.byKey(const ValueKey('challenge_day_20')));
        await tester.pump();
        expect(find.text('This puzzle unlocks on day 20!'), findsOneWidget);
        // Already solved day: hint.
        await tester.tap(find.byKey(const ValueKey('challenge_day_2')));
        await tester.pump();
        expect(find.text('Day 2 is already solved!'), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    test(
      'Past calendar day puzzle records history without marking today done',
      () async {
        final prefs = await SharedPreferences.getInstance();
        final container = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        addTearDown(container.dispose);
        final storage = container.read(storageProvider.notifier);

        final today = DateTime.now();
        final yesterday = DateTime(today.year, today.month, today.day - 1);
        final yKey = PlayerProgressState.dateKey(yesterday);
        await storage.completeLevel(
          level: 0,
          score: 100,
          coinReward: GameController.pastDailyCoinReward,
          isDailyChallenge: true,
          dailyDateKey: yKey,
        );
        var p = container.read(storageProvider);
        expect(p.isDailyChallengeDone(yKey), isTrue);
        expect(p.dailyChallengeCompletedToday, isFalse);
        expect(
          prefs.getStringList('am_daily_challenge_history'),
          contains(yKey),
        );

        await storage.completeLevel(
          level: 0,
          score: 100,
          coinReward: 150,
          isDailyChallenge: true,
        );
        p = container.read(storageProvider);
        expect(p.dailyChallengeCompletedToday, isTrue);
        expect(p.isDailyChallengeDone(PlayerProgressState.dateKey()), isTrue);

        // The controller loads a past day with the smaller reward and saves its date.
        final ctrl = container.read(gameControllerProvider.notifier);
        await ctrl.loadDailyChallenge(date: yesterday);
        final gs = container.read(gameControllerProvider).requireValue;
        expect(gs.isDailyChallenge, isTrue);
        expect(gs.level.coinReward, GameController.pastDailyCoinReward);
        expect(ctrl.currentDailyDateKey, yKey);
        // Future dates clamp to today.
        await ctrl.loadDailyChallenge(date: today.add(const Duration(days: 3)));
        expect(ctrl.currentDailyDateKey, PlayerProgressState.dateKey());
      },
    );

    testWidgets(
      'Shop Extras offers watch-ad coins, key and gems with cooldowns',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          'am_coins': 0,
          'am_gems': 0,
          'am_keys': 0,
        });
        final prefs = await SharedPreferences.getInstance();
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
            child: const MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: ShopScreen(initialTab: ShopTab.extras),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('WATCH AD, GET REWARDS'), findsOneWidget);
        expect(find.text('+${ShopCatalog.adKeyAmount} KEY'), findsOneWidget);
        expect(find.text('+${ShopCatalog.adGemsAmount} GEMS'), findsOneWidget);
        expect(find.text('FREE'), findsNWidgets(3));
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    test(
      'Ad key & gem rewards grant once, then wait for their cooldown',
      () async {
        final prefs = await SharedPreferences.getInstance();
        final container = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        addTearDown(container.dispose);
        final storage = container.read(storageProvider.notifier);

        await storage.claimAdKey(1, const Duration(hours: 6));
        await storage.claimAdGems(5, const Duration(hours: 4));
        var p = container.read(storageProvider);
        expect(p.keys, 1);
        expect(p.gems, 5);
        expect(p.canClaimAdKey(), isFalse);
        expect(p.canClaimAdGems(), isFalse);
        expect(p.adKeyRemaining().inHours, inInclusiveRange(5, 6));

        // Claiming again during cooldown grants nothing.
        await storage.claimAdKey(1, const Duration(hours: 6));
        await storage.claimAdGems(5, const Duration(hours: 4));
        p = container.read(storageProvider);
        expect(p.keys, 1);
        expect(p.gems, 5);
        expect(
          p.canClaimAdKey(DateTime.now().add(const Duration(hours: 7))),
          isTrue,
        );
      },
    );

    test(
      'Daily & weekly goals are medium difficulty and stored goals upgrade',
      () {
        final daily = {
          for (final s in DailyAchievementsState.dailyPool) s.kind: s.target,
        };
        expect(daily[DailyAchievementKind.clearLevels], 6);
        expect(daily[DailyAchievementKind.earnStars], 15);
        expect(daily[DailyAchievementKind.noHintWins], 5);
        final weekly = {
          for (final s in WeeklyAchievementsState.weeklyPool) s.kind: s.target,
        };
        expect(weekly[WeeklyAchievementKind.clearLevels], 50);
        expect(weekly[WeeklyAchievementKind.earnStars], 100);
        expect(weekly[WeeklyAchievementKind.flawlessWins], 15);

        // A goal saved earlier with the old easy target keeps its progress but
        // switches to the new target.
        const todayKey = '2026-12-06';
        final old = DailyAchievementsState.forDate(todayKey).toJson();
        final slots = (old['s'] as List).cast<Map<String, dynamic>>();
        for (final slot in slots) {
          slot['t'] = 1;
          slot['p'] = 1;
        }
        final upgraded = DailyAchievementsState.resolveForDate(old, todayKey);
        for (final slot in upgraded.slots) {
          final def = DailyAchievementsState.dailyPool.firstWhere(
            (d) => d.kind == slot.kind,
          );
          expect(slot.target, def.target);
          expect(slot.progress, 1);
        }
      },
    );

    test('Arrowhead triangle has rounded corners (no sharp points)', () {
      final head = ArrowPathGeometry.buildTriangleHead(
        headCenter: const Offset(50, 50),
        angleRadians: 0,
        cellSize: 40,
      );
      final b = head.getBounds();
      // A sharp tip would reach x = 50 + 40 * 0.24 = 59.6; rounding pulls it in.
      expect(b.right, lessThan(59.6));
      expect(b.right, greaterThan(57.0));
      expect(head.contains(const Offset(50, 50)), isTrue);
    });
  });
}
