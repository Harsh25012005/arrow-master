import 'package:arrow_master/core/services/audio_service.dart';
import 'package:arrow_master/core/services/backup_service.dart';
import 'package:arrow_master/core/services/extras_store.dart';
import 'package:arrow_master/core/services/storage_service.dart';
import 'package:arrow_master/features/game/controllers/game_controller.dart';
import 'package:arrow_master/features/game/data/event_catalog.dart';
import 'package:arrow_master/features/game/data/level_repository.dart';
import 'package:arrow_master/features/game/game_screen.dart';
import 'package:arrow_master/features/game/models/arrow_puzzle_models.dart';
import 'package:arrow_master/features/game/models/level_display_info.dart';
import 'package:arrow_master/features/shop/shop_catalog.dart';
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

  group('Guided first level', () {
    test(
      'Fresh player: Classic level 1 is a lesson with a glowing arrow',
      () async {
        final c = await _container();
        expect(c.read(storageProvider).showTutorial, isTrue);
        final ctrl = c.read(gameControllerProvider.notifier);
        await ctrl.loadLevel(1, mode: GameMode.normal);
        final gs = _gs(c);
        expect(gs.tutorial, isTrue);
        expect(gs.hintArrowId, isNotNull);
        expect(
          gs.isArrowFree(
            gs.remainingArrows.firstWhere((a) => a.id == gs.hintArrowId),
          ),
          isTrue,
        );

        // Wrong taps cost no heart during the lesson.
        final blocked = gs.findFirstBlockedArrow();
        if (blocked != null) {
          final lives = gs.lives;
          for (var i = 0; i < 5; i++) {
            expect(ctrl.attemptMove(blocked), MoveAttemptResult.blocked);
          }
          expect(_gs(c).lives, lives);
          expect(_gs(c).status, GameStatus.playing);
        }

        while (_gs(c).status == GameStatus.playing) {
          ctrl.attemptMove(_gs(c).findFirstFreeArrow()!);
        }
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(c.read(storageProvider).tutorialCompleted, isTrue);

        // Replaying level 1 afterwards is a normal level.
        await ctrl.loadLevel(1, mode: GameMode.normal, forceFresh: true);
        expect(_gs(c).tutorial, isFalse);
      },
    );

    test('Only Classic level 1 is a lesson', () async {
      final c = await _container();
      final ctrl = c.read(gameControllerProvider.notifier);
      await ctrl.loadLevel(2, mode: GameMode.normal);
      expect(_gs(c).tutorial, isFalse);
      await ctrl.loadLevel(1, mode: GameMode.world, forceFresh: true);
      expect(_gs(c).tutorial, isFalse);
    });

    testWidgets('Coach bubble shows on the first board and can be skipped', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.runAsync(() async {
        await LevelRepository.instance.loadLevel(1, mode: GameMode.normal);
      });
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: GameScreen(levelNumber: 1, mode: GameMode.normal),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const ValueKey('tutorial_coach')), findsOneWidget);
      expect(find.text('HOW TO PLAY  1/3'), findsOneWidget);
      await tester.tap(find.text('SKIP'));
      await tester.pump();
      expect(find.byKey(const ValueKey('tutorial_coach')), findsNothing);
      expect(prefs.getBool('am_tutorial_done'), isTrue);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
    });
  });

  group('Year-round events', () {
    test('Exactly one event is live on every day of the year', () {
      for (final year in [2026, 2027, 2028]) {
        var day = DateTime(year, 1, 1, 12);
        while (day.year == year) {
          final ev = EventCatalog.activeAt(day);
          expect(ev, isNotNull, reason: '$day has no event');
          var live = 0;
          for (var slot = 0; slot < EventCatalog.templates.length; slot++) {
            final t = EventCatalog.templates[slot];
            final startYear = (t.crossesYear && day.month < t.startMonth)
                ? year - 1
                : year;
            final other = EventCatalog.byId('${t.key}_$startYear')!;
            if (other.isActive(day)) live++;
          }
          expect(live, 1, reason: '$day overlaps');
          day = day.add(const Duration(days: 1));
        }
      }
    });

    test('Every event has 10 shapes, a reward theme and valid boards', () {
      final themeIds = {for (final t in ShopCatalog.arrowThemes) t.id};
      for (var slot = 0; slot < EventCatalog.templates.length; slot++) {
        final t = EventCatalog.templates[slot];
        final items = EventCatalog.itemsForSlot(slot);
        expect(items.length, 10, reason: t.key);
        expect(themeIds, contains(t.rewardThemeId), reason: t.key);
        for (var n = 1; n <= 10; n++) {
          final id = EventCatalog.levelId(slot, n);
          expect(EventCatalog.decode(id), (slot: slot, n: n));
          final level = LevelRepository.instance.generateLevelSync(
            id,
            mode: GameMode.event,
          );
          final a = LevelRepository.instance.analyzeLevel(level);
          expect(level.keyArrowId, isNull, reason: '${t.key} $n key');
          expect(a.solvable, isTrue, reason: '${t.key} $n solvable');
          expect(a.coveredDotCount, a.activeDotCount, reason: '${t.key} $n');
          expect(
            LevelDisplayInfo.event(id).primaryLabel,
            items[n - 1].name.toUpperCase(),
          );
        }
      }
    });

    test('Old Winter level numbers (1..10) still map to Winter', () {
      final w = EventCatalog.winterSlot;
      expect(EventCatalog.decode(3), (slot: w, n: 3));
      expect(EventCatalog.normalize(3), EventCatalog.levelId(w, 3));
      // Winter boards are unchanged by the new numbering.
      final oldStyle = LevelRepository.seedFor(3, mode: GameMode.event);
      final newStyle = LevelRepository.seedFor(
        EventCatalog.levelId(w, 3),
        mode: GameMode.event,
      );
      expect(newStyle, oldStyle);
    });

    test('Event progress only counts for the live event', () async {
      final now = DateTime.now();
      final live = EventCatalog.activeAt(now)!;
      final otherSlot = (live.slot + 1) % EventCatalog.templates.length;
      final c = await _container();
      final ctrl = c.read(gameControllerProvider.notifier);
      await ctrl.loadLevel(
        EventCatalog.levelId(otherSlot, 1),
        mode: GameMode.event,
      );
      while (_gs(c).status == GameStatus.playing) {
        ctrl.attemptMove(_gs(c).findFirstFreeArrow()!);
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(c.read(extrasProvider).clearedInEvent(live.id), isEmpty);
    });
  });

  group('Backup & restore (move to a new phone)', () {
    test('A backup code restores all progress on another phone', () async {
      final old = await _container({
        'am_coins': 1234,
        'am_gems': 56,
        'am_unlocked_level': 41,
        'am_stars_packed': '3321',
        'am_owned_themes': <String>['classic_navy', 'gold'],
        'am_music_volume': 0.3,
        'am_tutorial_done': true,
        'am_lvl_cache_v8': '{"huge":"cache"}',
      });
      await old.read(extrasProvider.notifier).addBooster(BoosterKind.path, 4);
      final code = BackupService.export(old.read(sharedPreferencesProvider));
      expect(code.startsWith('AMB1.'), isTrue);
      expect(code.contains('huge'), isFalse);
      expect(BackupService.validate(code), RestoreResult.ok);

      // New phone with some other progress.
      final fresh = await _container({'am_coins': 7, 'am_keys': 9});
      final prefs = fresh.read(sharedPreferencesProvider);
      // Codes survive being wrapped across lines when pasted.
      final wrapped = '${code.substring(0, 40)}\n  ${code.substring(40)}';
      expect(await BackupService.restore(prefs, wrapped), RestoreResult.ok);
      fresh.invalidate(storageProvider);
      fresh.invalidate(extrasProvider);
      final p = fresh.read(storageProvider);
      expect(p.coins, 1234);
      expect(p.gems, 56);
      expect(p.keys, 0, reason: 'old phone had no keys');
      expect(p.unlockedLevel, 41);
      expect(p.starsForLevel(1), 3);
      expect(p.ownedThemes, containsAll(<String>['classic_navy', 'gold']));
      expect(prefs.getDouble('am_music_volume'), 0.3);
      expect(fresh.read(extrasProvider).boosterCount(BoosterKind.path), 4);
    });

    test('Bad or damaged codes never change anything', () async {
      final c = await _container({'am_coins': 500});
      final prefs = c.read(sharedPreferencesProvider);
      final good = BackupService.export(prefs);
      final damaged =
          '${good.substring(0, good.length - 12)}x${good.substring(good.length - 11)}';
      for (final (raw, expected) in [
        ('', RestoreResult.invalidCode),
        ('hello', RestoreResult.invalidCode),
        ('AMB1.abc', RestoreResult.invalidCode),
        (damaged, RestoreResult.damagedCode),
        (good.substring(0, good.length - 1), RestoreResult.damagedCode),
      ]) {
        expect(await BackupService.restore(prefs, raw), expected, reason: raw);
        expect(prefs.getInt('am_coins'), 500);
      }
    });
  });
}
