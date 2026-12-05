import 'dart:math' as math;

import 'package:arrow_master/core/services/audio_service.dart';
import 'package:arrow_master/core/services/extras_store.dart';
import 'package:arrow_master/core/services/storage_service.dart';
import 'package:arrow_master/features/album/album_screen.dart';
import 'package:arrow_master/features/challenge/challenge_screen.dart';
import 'package:arrow_master/features/event/event_screen.dart';
import 'package:arrow_master/features/friend/friend_code.dart';
import 'package:arrow_master/features/game/controllers/game_controller.dart';
import 'package:arrow_master/features/game/data/event_catalog.dart';
import 'package:arrow_master/features/game/data/level_repository.dart';
import 'package:arrow_master/features/game/models/arrow_puzzle_models.dart';
import 'package:arrow_master/features/home/home_screen.dart';
import 'package:arrow_master/features/rush/rush_screen.dart';
import 'package:arrow_master/features/shop/cosmetics_catalog.dart';
import 'package:arrow_master/features/shop/shop_screen.dart';
import 'package:arrow_master/features/spin/spin_screen.dart';
import 'package:arrow_master/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ProviderContainer> _container([Map<String, Object>? prefs]) async {
  SharedPreferences.setMockInitialValues(prefs ?? <String, Object>{});
  final p = await SharedPreferences.getInstance();
  final c = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(p)],
  );
  addTearDown(c.dispose);
  return c;
}

GameState _gs(ProviderContainer c) =>
    c.read(gameControllerProvider).requireValue;

/// Plays the loaded board to the end using only free arrows.
void _solve(ProviderContainer c) {
  final ctrl = c.read(gameControllerProvider.notifier);
  while (_gs(c).status == GameStatus.playing) {
    final free = _gs(c).findFirstFreeArrow()!;
    ctrl.attemptMove(free);
  }
}

Future<void> _settle() =>
    Future<void>.delayed(const Duration(milliseconds: 60));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  setUp(() async {
    await AudioService.instance.init(
      musicEnabled: false,
      sfxEnabled: false,
      registerObserver: false,
    );
  });

  group('Boosters', () {
    test('Shield absorbs exactly one wrong tap and is consumed', () async {
      final c = await _container();
      final extras = c.read(extrasProvider.notifier);
      final ctrl = c.read(gameControllerProvider.notifier);
      await ctrl.loadLevel(20, mode: GameMode.normal);
      expect(await ctrl.activateShield(), isFalse, reason: 'none owned');
      await extras.addBooster(BoosterKind.shield, 1);
      expect(await ctrl.activateShield(), isTrue);
      expect(c.read(extrasProvider).boosterCount(BoosterKind.shield), 0);
      final lives = _gs(c).lives;
      final blocked = _gs(c).findFirstBlockedArrow()!;
      ctrl.attemptMove(blocked);
      expect(_gs(c).lives, lives);
      expect(_gs(c).shieldActive, isFalse);
      ctrl.attemptMove(blocked);
      expect(_gs(c).lives, lives - 1);
    });

    test(
      'Remove Arrow clears a blocked arrow; Show Path lists safe moves',
      () async {
        final c = await _container();
        final extras = c.read(extrasProvider.notifier);
        final ctrl = c.read(gameControllerProvider.notifier);
        await ctrl.loadLevel(20, mode: GameMode.normal);
        final blocked = _gs(c).findFirstBlockedArrow()!;
        expect(await ctrl.useRemoveBooster(blocked), isFalse);
        await extras.addBooster(BoosterKind.remove, 1);
        final before = _gs(c).remainingArrows.length;
        expect(await ctrl.useRemoveBooster(blocked), isTrue);
        expect(_gs(c).remainingArrows.length, before - 1);
        expect(_gs(c).remainingArrows.any((a) => a.id == blocked.id), isFalse);
        expect(_gs(c).usedAnyHint, isTrue);

        await extras.addBooster(BoosterKind.path, 1);
        expect(await ctrl.useShowPath(), isTrue);
        final ids = _gs(c).pathHintIds;
        expect(ids.length, inInclusiveRange(1, 3));
        // Following the path in order must always be legal.
        for (final id in ids) {
          final arrow = _gs(c).remainingArrows.firstWhere((a) => a.id == id);
          expect(ctrl.attemptMove(arrow), MoveAttemptResult.escaped);
        }
        expect(_gs(c).pathHintIds, isEmpty);
      },
    );
  });

  group('Mastery crowns', () {
    test(
      'All 4 stages flawless & without help = crown + coins (once)',
      () async {
        final c = await _container({'am_unlocked_level': 5});
        final ctrl = c.read(gameControllerProvider.notifier);
        final coins0 = c.read(storageProvider).coins;
        for (var lv = 1; lv <= 4; lv++) {
          await ctrl.loadLevel(lv, mode: GameMode.world, forceFresh: true);
          _solve(c);
          await _settle();
          expect(c.read(extrasProvider).isMastered(lv), isTrue);
          expect(ctrl.lastWinCrowned, lv == 4);
        }
        expect(c.read(extrasProvider).crownedItemKeys, contains('1_0'));
        final coins = c.read(storageProvider).coins - coins0;
        expect(coins, greaterThanOrEqualTo(GameController.crownCoinReward));

        // Replaying never pays the crown again.
        await ctrl.loadLevel(4, mode: GameMode.world, forceFresh: true);
        _solve(c);
        await _settle();
        expect(ctrl.lastWinCrowned, isFalse);
      },
    );

    test('A hint blocks mastery for that level', () async {
      final c = await _container();
      await c.read(storageProvider.notifier).addCoins(100);
      final ctrl = c.read(gameControllerProvider.notifier);
      await ctrl.loadLevel(1, mode: GameMode.world, forceFresh: true);
      await ctrl.useHint();
      _solve(c);
      await _settle();
      expect(c.read(extrasProvider).isMastered(1), isFalse);
    });
  });

  group('Winter event', () {
    test('All 10 event boards are valid, solvable and gap-free', () {
      for (var n = 1; n <= winterItems.length; n++) {
        final level = LevelRepository.instance.generateLevelSync(
          n,
          mode: GameMode.event,
        );
        final a = LevelRepository.instance.analyzeLevel(level);
        expect(level.mode, GameMode.event, reason: 'event $n mode');
        expect(level.keyArrowId, isNull, reason: 'event $n has no key');
        expect(a.solvable, isTrue, reason: 'event $n solvable');
        expect(a.hasOverlapsOrOutOfBounds, isFalse, reason: 'event $n');
        expect(a.coveredDotCount, a.activeDotCount, reason: 'event $n gaps');
        expect(level.coinReward, 40);
      }
    });

    test(
      'Event wins record progress only; all 10 unlock Frosty arrows',
      () async {
        final ev = EventCatalog.activeAt(DateTime.now());
        if (ev == null) {
          markTestSkipped('No event active today');
          return;
        }
        final c = await _container();
        final ctrl = c.read(gameControllerProvider.notifier);
        for (var n = 1; n <= ev.levelCount; n++) {
          await ctrl.loadLevel(
            ev.levelId(n),
            mode: GameMode.event,
            forceFresh: true,
          );
          _solve(c);
          await _settle();
          expect(ctrl.lastWinCompletedEvent, n == ev.levelCount);
        }
        final p = c.read(storageProvider);
        expect(c.read(extrasProvider).clearedInEvent(ev.id).length, 10);
        expect(p.ownedThemes, contains(ev.rewardThemeId));
        // Event wins never touch Shapes/Classic progress.
        expect(p.starsForLevel(1), 0);
        expect(p.starsForLevel(1, mode: GameMode.normal), 0);
        expect(p.unlockedLevel, 1);
        expect(
          p.coins,
          greaterThanOrEqualTo(
            10 * 20 + GameController.eventCompleteCoinReward,
          ),
        );
      },
    );

    test('Winter window: Dec 1 to Jan 15, neighbours on either side', () {
      expect(
        EventCatalog.activeAt(DateTime(2026, 11, 30, 23))?.id,
        'camping_2026',
      );
      expect(EventCatalog.activeAt(DateTime(2026, 12, 1))?.id, 'winter_2026');
      expect(
        EventCatalog.activeAt(DateTime(2027, 1, 15, 22))?.id,
        'winter_2026',
      );
      expect(
        EventCatalog.activeAt(DateTime(2027, 1, 16, 0, 1))?.id,
        'cafe_2027',
      );
    });
  });

  group('Friend challenge codes', () {
    test('Encode/parse round-trip and rejects bad codes', () {
      const classic = FriendChallengeCode(
        mode: GameMode.normal,
        level: 42,
        difficulty: GameDifficulty.normal,
        seconds: 83,
      );
      expect(classic.encode(), 'AM-C42N-083');
      final p = FriendChallengeCode.parse(' am-c42n-083 ')!;
      expect(p.mode, GameMode.normal);
      expect(p.level, 42);
      expect(p.seconds, 83);

      final daily = FriendChallengeCode(
        mode: GameMode.daily,
        level: 0,
        difficulty: GameDifficulty.hard,
        seconds: 90,
        dailyDate: DateTime(2026, 12, 1),
      );
      expect(daily.encode(), 'AM-D20261201H-090');
      expect(
        FriendChallengeCode.parse('AM-D20261201H-090')!.dailyDate,
        DateTime(2026, 12, 1),
      );

      for (final bad in [
        '',
        'AM-C0N-010',
        'AM-C1041N-010',
        'AM-X12N-010',
        'AM-C12Q-010',
        'AM-C12N-000',
        'AM-D20261332N-010',
        'AM-D29991201N-010',
      ]) {
        expect(FriendChallengeCode.parse(bad), isNull, reason: bad);
      }
    });

    test(
      'Friend run plays the same board and never touches progress',
      () async {
        final c = await _container();
        final ctrl = c.read(gameControllerProvider.notifier);
        // Player has a saved Classic board in progress.
        await ctrl.loadLevel(3, mode: GameMode.normal);
        ctrl.attemptMove(_gs(c).findFirstFreeArrow()!);
        await _settle();
        final saved = c.read(storageProvider).savedBoard;
        expect(saved, isNotNull);

        await ctrl.loadLevel(
          30,
          mode: GameMode.normal,
          difficultyOverride: GameDifficulty.hard,
          friendChallenge: true,
        );
        final friendBoard = _gs(c);
        final same = LevelRepository.instance.generateLevelSync(
          30,
          mode: GameMode.normal,
          difficulty: GameDifficulty.hard,
        );
        expect(friendBoard.level.arrows.length, same.arrows.length);
        _solve(c);
        await _settle();
        final p = c.read(storageProvider);
        expect(p.starsForLevel(30, mode: GameMode.normal), 0);
        expect(p.savedBoard?.levelNumber, saved!.levelNumber);
        expect(ctrl.lastCompletedElapsedSec, greaterThanOrEqualTo(1));
      },
    );
  });

  group('Spin, album, calendar, rush, cosmetics', () {
    test('Spin weights pick every slice and land under the pointer', () {
      final rnd = math.Random(3);
      final seen = <int>{};
      for (var i = 0; i < 2000; i++) {
        seen.add(SpinScreen.pickIndex(rnd));
      }
      expect(seen.length, SpinScreen.prizes.length);
      const seg = 2 * math.pi / 8;
      for (var index = 0; index < 8; index++) {
        final target = (2 * math.pi - (index + 0.5) * seg) % (2 * math.pi);
        // Slice centre after rotation must sit at the top (-pi/2).
        final centre = -math.pi / 2 + (index + 0.5) * seg + target;
        final norm = (centre + math.pi / 2) % (2 * math.pi);
        expect(math.min(norm, 2 * math.pi - norm), lessThan(1e-9));
      }
    });

    test('Free spin once a day, 3 ad spins a day', () async {
      final c = await _container();
      final ex = c.read(extrasProvider.notifier);
      expect(c.read(extrasProvider).freeSpinAvailable, isTrue);
      await ex.markFreeSpinUsed();
      expect(c.read(extrasProvider).freeSpinAvailable, isFalse);
      for (var i = 0; i < 3; i++) {
        await ex.markAdSpinUsed();
      }
      expect(c.read(extrasProvider).adSpinsLeftToday, 0);
    });

    test('Rush board sizes stay small and best score only goes up', () async {
      final rnd = math.Random(1);
      for (var i = 0; i < 40; i++) {
        expect(RushScreen.levelForBoard(i, rnd), inInclusiveRange(4, 60));
      }
      final c = await _container();
      final ex = c.read(extrasProvider.notifier);
      expect(await ex.submitRushScore(5), isTrue);
      expect(await ex.submitRushScore(3), isFalse);
      expect(c.read(extrasProvider).rushBest, 5);
    });

    test('Extras state survives a save/load round trip', () async {
      final c = await _container();
      final ex = c.read(extrasProvider.notifier);
      await ex.addBooster(BoosterKind.path, 2);
      await ex.unlockTrail('rainbow');
      await ex.equipTrail('rainbow');
      await ex.unlockBoard('mint');
      await ex.equipBoard('mint');
      await ex.markAlbumPageClaimed(3);
      await ex.markCalendarClaim('2026-12:7');
      await ex.recordEventWin('winter_2026', 2);
      final json = c.read(extrasProvider).toJson();
      final back = ExtrasState.fromJson(json);
      expect(back.boosterCount(BoosterKind.path), 2);
      expect(back.equippedTrail, 'rainbow');
      expect(back.equippedBoard, 'mint');
      expect(back.albumPagesClaimed, contains(3));
      expect(back.calendarClaims, contains('2026-12:7'));
      expect(back.clearedInEvent('winter_2026'), {2});
      // Equipping something not owned is ignored.
      await ex.equipTrail('comet');
      expect(c.read(extrasProvider).equippedTrail, 'rainbow');
      // Catalog sanity.
      expect(CosmeticsCatalog.trails.first.id, 'none');
      expect(CosmeticsCatalog.boards.first.id, 'plain');
    });
  });

  group('New screens render', () {
    Future<void> pump(
      WidgetTester tester,
      Widget screen, {
      Map<String, Object>? prefs,
      Size size = const Size(390, 844),
    }) async {
      SharedPreferences.setMockInitialValues(prefs ?? <String, Object>{});
      final p = await SharedPreferences.getInstance();
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(p)],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: screen,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets('Home shows SPIN and RUSH tiles (no Zen, no Rush number)', (
      tester,
    ) async {
      for (final s in const [Size(390, 844), Size(320, 568)]) {
        await pump(tester, const HomeScreen(), size: s);
        expect(find.text('SPIN'), findsWidgets);
        expect(find.text('RUSH'), findsWidgets);
        expect(find.textContaining('ZEN'), findsNothing);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('Challenge shows monthly chests and friend code box', (
      tester,
    ) async {
      await pump(
        tester,
        ChallengeScreen(now: DateTime(2026, 12, 10, 9)),
        prefs: {
          'am_daily_challenge_history': <String>[
            for (var d = 1; d <= 7; d++)
              '2026-12-${d.toString().padLeft(2, '0')}',
          ],
        },
      );
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -700),
      );
      await tester.pump();
      expect(find.text('MONTHLY CHESTS'), findsOneWidget);
      expect(find.text('CLAIM!'), findsOneWidget); // 7-day chest ready
      expect(find.text('7/14'), findsOneWidget);
      expect(find.text('FRIEND CHALLENGE'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('friend_code_field')),
        'nope',
      );
      await tester.tap(find.text('PLAY').last);
      await tester.pump();
      expect(find.textContaining("doesn't look right"), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('Album, Spin, Rush, Event and Shop Style render', (
      tester,
    ) async {
      await pump(tester, const AlbumScreen());
      expect(find.text('ALBUM'), findsWidgets);
      expect(find.textContaining('/ 260 stickers'), findsOneWidget);

      await pump(tester, const SpinScreen());
      expect(find.text('FREE SPIN'), findsOneWidget);

      await pump(tester, const RushScreen());
      expect(find.text('START'), findsOneWidget);
      expect(find.text('60 SECONDS'), findsOneWidget);

      await pump(tester, EventScreen(now: DateTime(2026, 12, 6)));
      for (var n = 1; n <= 10; n++) {
        expect(find.byKey(ValueKey('event_shape_$n')), findsOneWidget);
      }

      await pump(tester, const ShopScreen(initialTab: ShopTab.style));
      expect(find.text('ARROW TRAILS'), findsOneWidget);
      expect(find.byKey(const ValueKey('trail_rainbow')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}
