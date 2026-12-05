import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/analytics_service.dart';
import '../../../core/services/audio_service.dart';
import '../../../core/services/extras_store.dart';
import '../../../core/services/haptic_service.dart';
import '../../../core/services/storage_service.dart';
import '../data/event_catalog.dart';
import '../data/level_repository.dart';
import '../data/world_catalog.dart';
import '../models/arrow_puzzle_models.dart';
import '../models/saved_game_session.dart';

enum MoveAttemptResult { escaped, blocked, ignored }

/// Riverpod Notifier managing active Arrow Master puzzle state:
/// remaining arrows, move history (Undo), hearts/revives, score, hints,
/// mid-level save/resume, tutorial protection, adaptive assist, and win/fail.
class GameController extends Notifier<AsyncValue<GameState>> {
  static const int hintCostCoins = 25;
  static const int reviveGemCost = 20;
  static const int maxAdRevivesPerAttempt = 1;
  static const int maxGemRevivesPerAttempt = 2;
  static const int maxLives = 3;

  /// Coins for solving a past (catch-up) Daily Puzzle from the calendar.
  static const int pastDailyCoinReward = 50;

  /// Coins paid the first time all 4 stages of a shape are mastered.
  static const int crownCoinReward = 50;

  /// Coins paid for clearing every shape of a seasonal event.
  static const int eventCompleteCoinReward = 200;

  int _currentLevelNumber = 1;
  bool _currentIsDaily = false;
  GameMode _currentMode = GameMode.normal;

  /// Calendar day of the Daily Puzzle being played (date only, local time).
  DateTime _currentDailyDay = _dayOnly(DateTime.now());
  int _activeRawSeed = 0;
  DateTime _levelStartedAt = DateTime.now();

  /// Friend-challenge runs never read or write the player's own progress,
  /// saved board or golden keys.
  bool _friendChallenge = false;
  GameDifficulty? _difficultyOverride;

  bool get isFriendChallenge => _friendChallenge;

  /// Set when the last win earned a shape's mastery crown for the first time.
  bool lastWinCrowned = false;

  /// Set when the last win cleared the final shape of a seasonal event.
  bool lastWinCompletedEvent = false;

  /// Populated when a level finishes winning so listeners know whether this
  /// was an assisted / revived run without racing state clears.
  int lastCompletedElapsedSec = 0;

  static int startingLivesFor({
    required int levelNumber,
    required GameDifficulty difficulty,
    bool isDaily = false,
  }) {
    final base = difficulty.startingHearts; // Easy=4, Normal=3, Hard=2
    if (!isDaily && levelNumber % 10 == 0) {
      return base < 2 ? base : 2;
    }
    return base;
  }

  @override
  AsyncValue<GameState> build() => const AsyncValue.loading();

  static DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// `yyyy-MM-dd` key of the Daily Puzzle currently loaded.
  String get currentDailyDateKey =>
      PlayerProgressState.dateKey(_currentDailyDay);

  Future<void> _persistSession(GameState gs) async {
    if (_friendChallenge || gs.status != GameStatus.playing) return;
    final dailyKey = currentDailyDateKey;
    final elapsed = DateTime.now()
        .difference(_levelStartedAt)
        .inSeconds
        .clamp(0, 86400);
    final removedIds = gs.moveHistory
        .map((m) => m.arrow.id)
        .toList(growable: false);
    final deltas = gs.moveHistory
        .map((m) => m.scoreDelta)
        .toList(growable: false);

    final session = SavedGameSession(
      levelNumber: gs.level.levelNumber,
      isDaily: gs.isDailyChallenge,
      mode: gs.mode,
      dailyDateKey: gs.isDailyChallenge ? dailyKey : null,
      seed: _activeRawSeed,
      cols: gs.level.cols,
      rows: gs.level.rows,
      difficultyName: ref.read(storageProvider).difficulty.name,
      removedArrowIds: removedIds,
      moveScoreDeltas: deltas,
      lives: gs.lives,
      maxLives: gs.maxLives,
      score: gs.score,
      keyCollected: gs.keyCollected,
      usedAnyHint: gs.usedAnyHint,
      adRevivesUsed: gs.adRevivesUsed,
      gemRevivesUsed: gs.gemRevivesUsed,
      totalHeartsLost: gs.totalHeartsLost,
      hasRevived: gs.hasRevived,
      adaptiveExtraHeart: gs.adaptiveExtraHeart,
      adaptiveHelpShown: gs.adaptiveHelpShown,
      elapsedSeconds: elapsed,
    );
    await ref.read(storageProvider.notifier).saveBoardSession(session);
  }

  Future<void> flushSessionIfPlaying() async {
    final current = state.asData?.value;
    if (current != null && current.status == GameStatus.playing) {
      await _persistSession(current);
    }
  }

  Future<void> loadLevel(
    int levelNumber, {
    GameMode? mode,
    bool isDaily = false,
    bool forceFresh = false,
    DateTime? dailyDate,
    GameDifficulty? difficultyOverride,
    bool friendChallenge = false,
  }) async {
    final effectiveMode = isDaily ? GameMode.daily : (mode ?? GameMode.world);
    _friendChallenge = friendChallenge;
    _difficultyOverride = difficultyOverride;
    _currentLevelNumber = levelNumber;
    _currentIsDaily = effectiveMode == GameMode.daily;
    _currentMode = effectiveMode;
    if (_currentIsDaily) {
      final todayDay = _dayOnly(DateTime.now());
      final requested = _dayOnly(dailyDate ?? todayDay);
      // Never allow future days.
      _currentDailyDay = requested.isAfter(todayDay) ? todayDay : requested;
    }
    final isPastDaily =
        _currentIsDaily && _currentDailyDay.isBefore(_dayOnly(DateTime.now()));
    state = const AsyncValue.loading();
    try {
      final storage = ref.read(storageProvider.notifier);
      final settings = ref.read(storageProvider);
      final today = currentDailyDateKey;
      final saved = (forceFresh || friendChallenge)
          ? null
          : settings.savedBoard;
      final tutorial =
          !friendChallenge &&
          effectiveMode == GameMode.normal &&
          levelNumber == 1 &&
          !settings.tutorialCompleted;
      final keyAlreadyCollected =
          friendChallenge ||
          _currentIsDaily ||
          settings.isLevelKeyCollected(levelNumber, mode: effectiveMode);

      final canRestoreSaved =
          saved != null &&
          saved.matchesTarget(
            targetLevel: levelNumber,
            targetMode: effectiveMode,
            todayDateKey: today,
          );

      // Clear stale or mismatched saved board whenever starting a different level.
      if (saved != null && !canRestoreSaved) {
        unawaited(storage.saveBoardSession(null));
      }

      if (canRestoreSaved) {
        final savedDiff = GameDifficulty.fromStorage(saved.difficultyName);
        final rawSeed = saved.seed;
        final rawLevel = await LevelRepository.instance.loadLevel(
          levelNumber,
          difficulty: savedDiff,
          mode: effectiveMode,
          isDaily: _currentIsDaily,
          dailySeedOverride: _currentIsDaily ? rawSeed : null,
        );
        final keyless = (keyAlreadyCollected || saved.keyCollected)
            ? rawLevel.withoutKey()
            : rawLevel;
        final level = isPastDaily ? _withPastDailyReward(keyless) : keyless;

        final byId = <String, ArrowPiece>{
          for (final a in level.arrows) a.id: a,
        };
        final validHistory = <GameMoveRecord>[];
        final removedSet = <String>{};
        var corrupt = saved.cols != level.cols || saved.rows != level.rows;

        if (!corrupt) {
          for (var i = 0; i < saved.removedArrowIds.length; i++) {
            final id = saved.removedArrowIds[i];
            final arrow = byId[id];
            if (arrow == null || !removedSet.add(id)) {
              corrupt = true;
              break;
            }
            validHistory.add(
              GameMoveRecord(
                arrow: arrow,
                scoreDelta: saved.moveScoreDeltas[i],
              ),
            );
          }
        }

        if (!corrupt &&
            saved.lives >= 1 &&
            saved.lives <= saved.maxLives &&
            removedSet.length < level.arrows.length) {
          _activeRawSeed = rawSeed;
          _levelStartedAt = DateTime.now().subtract(
            Duration(seconds: saved.elapsedSeconds),
          );
          final remaining = level.arrows
              .where((a) => !removedSet.contains(a.id))
              .toList(growable: false);

          state = AsyncValue.data(
            GameState(
              level: level,
              remainingArrows: remaining,
              moveHistory: validHistory,
              lives: saved.lives,
              maxLives: saved.maxLives,
              score: saved.score,
              status: GameStatus.playing,
              isDailyChallenge: _currentIsDaily,
              mode: effectiveMode,
              usedAnyHint: saved.usedAnyHint,
              keyCollected: keyAlreadyCollected || saved.keyCollected,
              adRevivesUsed: saved.adRevivesUsed,
              gemRevivesUsed: saved.gemRevivesUsed,
              totalHeartsLost: saved.totalHeartsLost,
              hasRevived: saved.hasRevived,
              adaptiveExtraHeart: saved.adaptiveExtraHeart,
              adaptiveHelpShown: saved.adaptiveHelpShown,
              tutorial: tutorial,
            ),
          );
          AnalyticsService.instance.logLevelStart(
            level: level.levelNumber,
            isDaily: _currentIsDaily,
            difficulty: savedDiff.name,
          );
          return;
        } else {
          // Corrupt or outdated save -> discard safely and build a fresh board.
          unawaited(storage.saveBoardSession(null));
        }
      }

      final difficulty = difficultyOverride ?? settings.difficulty;
      final rawSeed = _currentIsDaily
          ? LevelRepository.dailySeed(_currentDailyDay)
          : LevelRepository.seedFor(
              levelNumber,
              mode: effectiveMode,
              difficulty: difficulty,
            );
      _activeRawSeed = rawSeed;
      _levelStartedAt = DateTime.now();

      final rawLevel = await LevelRepository.instance.loadLevel(
        levelNumber,
        difficulty: difficulty,
        mode: effectiveMode,
        isDaily: _currentIsDaily,
        dailySeedOverride: _currentIsDaily ? rawSeed : null,
      );
      final keyless = keyAlreadyCollected ? rawLevel.withoutKey() : rawLevel;
      final level = isPastDaily ? _withPastDailyReward(keyless) : keyless;

      final failStreak = friendChallenge
          ? 0
          : settings.failStreakFor(
              levelNumber,
              isDaily: _currentIsDaily,
              mode: effectiveMode,
            );
      final adaptiveBonus = failStreak >= 5;
      final baseLives = startingLivesFor(
        levelNumber: levelNumber,
        difficulty: difficulty,
        isDaily: _currentIsDaily,
      );
      final startLives = baseLives + (adaptiveBonus ? 1 : 0);

      state = AsyncValue.data(
        GameState(
          level: level,
          remainingArrows: level.arrows,
          moveHistory: const <GameMoveRecord>[],
          lives: startLives,
          maxLives: startLives,
          score: 0,
          status: GameStatus.playing,
          isDailyChallenge: _currentIsDaily,
          mode: effectiveMode,
          keyCollected: keyAlreadyCollected,
          adaptiveExtraHeart: adaptiveBonus,
          tutorial: tutorial,
        ),
      );
      if (tutorial) {
        // Coach step 1: glow the first arrow the player can clear.
        final fresh = state.asData!.value;
        final first = fresh.findFirstFreeArrow();
        if (first != null) {
          state = AsyncValue.data(fresh.copyWith(hintArrowId: first.id));
        }
        AnalyticsService.instance.logTutorialStep(step: 1, action: 'start');
      }
      AnalyticsService.instance.logLevelStart(
        level: level.levelNumber,
        isDaily: _currentIsDaily,
        difficulty: difficulty.name,
      );
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  /// Past calendar days pay a smaller, fixed coin reward.
  static ArrowLevel _withPastDailyReward(ArrowLevel l) => ArrowLevel(
    levelNumber: l.levelNumber,
    cols: l.cols,
    rows: l.rows,
    arrows: l.arrows,
    coinReward: pastDailyCoinReward,
    baseScore: l.baseScore,
    mode: l.mode,
    keyArrowId: l.keyArrowId,
    mask: l.mask,
  );

  Future<void> loadDailyChallenge({DateTime? date}) =>
      loadLevel(0, mode: GameMode.daily, isDaily: true, dailyDate: date);

  Future<void> restartLevel() async {
    if (!_friendChallenge) {
      await ref.read(storageProvider.notifier).saveBoardSession(null);
    }
    await loadLevel(
      _currentLevelNumber,
      mode: _currentMode,
      isDaily: _currentIsDaily,
      forceFresh: true,
      dailyDate: _currentIsDaily ? _currentDailyDay : null,
      difficultyOverride: _difficultyOverride,
      friendChallenge: _friendChallenge,
    );
  }

  Future<void> quitLevel() async {
    final current = state.asData?.value;
    if (current != null) {
      AnalyticsService.instance.logLevelQuit(
        level: current.level.levelNumber,
        isDaily: current.isDailyChallenge,
      );
      await _persistSession(current);
    }
  }

  /// Attempts to launch [arrow] out of the board along its facing direction.
  /// Returns whether the arrow escaped, was blocked (losing a heart), or ignored.
  MoveAttemptResult attemptMove(
    ArrowPiece arrow, {
    ArrowDirection? swipeDirection,
  }) {
    final current = state.asData?.value;
    if (current == null || current.status != GameStatus.playing) {
      return MoveAttemptResult.ignored;
    }
    if (!current.remainingArrows.any((a) => a.id == arrow.id)) {
      return MoveAttemptResult.ignored;
    }

    final directionMatches =
        swipeDirection == null || swipeDirection == arrow.direction;

    if (directionMatches && current.isArrowFree(arrow)) {
      return _escapeArrow(current, arrow);
    }

    // Tutorial or an armed Shield: show the bump but never cost a heart.
    if (current.tutorial || current.shieldActive) {
      HapticService.instance.light();
      AudioService.instance.playSfx('arrow_blocked');
      final softState = current.copyWith(
        blockedArrowId: arrow.id,
        blockedNonce: current.blockedNonce + 1,
        shieldActive: current.tutorial ? current.shieldActive : false,
      );
      state = AsyncValue.data(softState);
      unawaited(_persistSession(softState));
      return MoveAttemptResult.blocked;
    }

    // Blocked or wrong-direction move
    HapticService.instance.medium();
    AudioService.instance.playSfx('arrow_blocked');
    AudioService.instance.playSfx('heart_break');

    final nextLives = (current.lives - 1).clamp(0, current.maxLives);
    final failed = nextLives <= 0;
    final nextTotalLost = current.totalHeartsLost + 1;

    final nextState = current.copyWith(
      lives: nextLives,
      totalHeartsLost: nextTotalLost,
      status: failed ? GameStatus.failed : GameStatus.playing,
      blockedArrowId: arrow.id,
      blockedNonce: current.blockedNonce + 1,
      heartLossNonce: current.heartLossNonce + 1,
    );
    state = AsyncValue.data(nextState);

    if (failed && !_friendChallenge) {
      AnalyticsService.instance.logLevelFail(
        level: current.level.levelNumber,
        isDaily: current.isDailyChallenge,
      );
      unawaited(
        ref
            .read(storageProvider.notifier)
            .recordLevelFailure(
              level: current.level.levelNumber,
              isDailyChallenge: current.isDailyChallenge,
              mode: current.mode,
            ),
      );
    } else {
      unawaited(_persistSession(nextState));
    }

    return MoveAttemptResult.blocked;
  }

  /// Removes [arrow] from the board as an escape (a normal free move, or a
  /// "Remove Arrow" booster), updating score, keys, win state and saving.
  MoveAttemptResult _escapeArrow(GameState current, ArrowPiece arrow) {
    final storageSnap = ref.read(storageProvider);
    final alreadyCollectedSaved =
        !current.isDailyChallenge &&
        storageSnap.isLevelKeyCollected(
          current.level.levelNumber,
          mode: current.mode,
        );
    final collectedKeyNow =
        !alreadyCollectedSaved &&
        !current.keyCollected &&
        current.level.keyArrowId != null &&
        arrow.id == current.level.keyArrowId;

    HapticService.instance.light();
    AudioService.instance.playArrowMove(arrow.direction.wireName);
    if (collectedKeyNow) {
      AudioService.instance.playKeyCollect();
      unawaited(
        ref
            .read(storageProvider.notifier)
            .collectKeyForLevel(
              level: current.level.levelNumber,
              isDailyChallenge: current.isDailyChallenge,
              mode: current.mode,
            ),
      );
    }

    final nextRemaining = current.remainingArrows
        .where((a) => a.id != arrow.id)
        .toList(growable: false);
    final totalArrows = current.level.arrows.length.clamp(1, 999);
    final isWon = nextRemaining.isEmpty;

    var delta = (current.level.baseScore ~/ totalArrows);
    if (isWon) {
      final lifeBonus = current.totalHeartsLost == 0
          ? 0
          : -(current.totalHeartsLost * 800);
      final hintPenalty = current.usedAnyHint ? 600 : 0;
      final targetTotal = (current.level.baseScore + lifeBonus - hintPenalty)
          .clamp(500, 999999);
      delta = (targetTotal - current.score).clamp(0, 999999);
    }

    final nextScore = current.score + delta;
    final nextHistory = <GameMoveRecord>[
      ...current.moveHistory,
      GameMoveRecord(arrow: arrow, scoreDelta: delta),
    ];

    final nextState = current.copyWith(
      remainingArrows: nextRemaining,
      moveHistory: nextHistory,
      score: nextScore,
      status: isWon ? GameStatus.won : GameStatus.playing,
      clearHint: current.hintArrowId == arrow.id,
      keyCollected: collectedKeyNow ? true : current.keyCollected,
      keyCollectNonce: collectedKeyNow
          ? current.keyCollectNonce + 1
          : current.keyCollectNonce,
      lastCollectedKeyPoint: collectedKeyNow
          ? (current.level.keyGridPoint ??
                arrow.occupiedCells[arrow.occupiedCells.length ~/ 2])
          : current.lastCollectedKeyPoint,
      pathHintIds: current.pathHintIds
          .where((id) => id != arrow.id)
          .toList(growable: false),
    );
    state = AsyncValue.data(nextState);

    if (isWon) {
      lastCompletedElapsedSec = DateTime.now()
          .difference(_levelStartedAt)
          .inSeconds
          .clamp(1, 86400);
      final earnedStars = nextState.earnedStars;
      final coinReward = nextState.coinRewardForLives(nextState.lives);
      AnalyticsService.instance.logLevelWin(
        level: current.level.levelNumber,
        stars: earnedStars,
        heartsLost: nextState.totalHeartsLost,
        durationSec: lastCompletedElapsedSec,
        isDaily: current.isDailyChallenge,
      );
      _recordWin(
        before: current,
        won: nextState,
        score: nextScore,
        stars: earnedStars,
        coins: coinReward,
      );
    } else {
      unawaited(_persistSession(nextState));
    }
    return MoveAttemptResult.escaped;
  }

  /// Records a win: Shapes/Classic/Daily progress, Shape mastery crowns and
  /// seasonal-event progress. Friend challenges never touch progress.
  void _recordWin({
    required GameState before,
    required GameState won,
    required int score,
    required int stars,
    required int coins,
  }) {
    lastWinCrowned = false;
    lastWinCompletedEvent = false;
    if (_friendChallenge) return;
    final storage = ref.read(storageProvider.notifier);
    if (won.tutorial) {
      unawaited(storage.setTutorialCompleted(true));
      AnalyticsService.instance.logTutorialStep(step: 3, action: 'complete');
    }
    final extrasNotifier = ref.read(extrasProvider.notifier);
    final levelNumber = before.level.levelNumber;

    if (before.mode == GameMode.event) {
      unawaited(storage.addCoins(coins));
      unawaited(storage.saveBoardSession(null));
      // Progress only counts for the event this level belongs to, while live.
      final ev = EventCatalog.activeForLevelId(levelNumber, DateTime.now());
      if (ev == null) return;
      final stage = EventCatalog.decode(levelNumber).n;
      final cleared = {
        ...ref.read(extrasProvider).clearedInEvent(ev.id),
        stage,
      };
      final allDone =
          cleared.length >= ev.levelCount &&
          !ref.read(extrasProvider).eventRewardClaimed.contains(ev.id);
      lastWinCompletedEvent = allDone;
      unawaited(() async {
        await extrasNotifier.recordEventWin(ev.id, stage);
        if (allDone) {
          await extrasNotifier.markEventRewardClaimed(ev.id);
          await storage.grantTheme(ev.rewardThemeId);
          await storage.addCoins(eventCompleteCoinReward);
        }
      }());
      return;
    }

    unawaited(
      storage.completeLevel(
        level: levelNumber,
        score: score,
        coinReward: coins,
        stars: stars,
        isDailyChallenge: before.isDailyChallenge,
        mode: before.mode,
        usedHint: won.usedAnyHint,
        flawless: won.totalHeartsLost == 0 && !won.hasRevived,
        dailyDateKey: before.isDailyChallenge ? currentDailyDateKey : null,
      ),
    );

    final mastered =
        before.mode == GameMode.world &&
        won.totalHeartsLost == 0 &&
        !won.hasRevived &&
        !won.usedAnyHint;
    if (mastered) {
      final item = CategoryCatalog.itemForLevel(levelNumber);
      final itemKey = '${item.categoryIndex}_${item.itemIndex}';
      final itemLevels = [for (var i = 0; i < 4; i++) item.startLevel + i];
      final ex = ref.read(extrasProvider);
      final nowMastered = {...ex.masteredLevels, levelNumber};
      lastWinCrowned =
          itemLevels.every(nowMastered.contains) &&
          !ex.crownedItemKeys.contains(itemKey);
      final payCrown = lastWinCrowned;
      unawaited(() async {
        await extrasNotifier.recordMastery(
          worldLevel: levelNumber,
          itemKey: itemKey,
          itemLevels: itemLevels,
        );
        if (payCrown) await storage.addCoins(crownCoinReward);
      }());
    }
  }

  /// Restores the player from [GameStatus.failed] with `+2` hearts on the
  /// exact same board state, preserving `hasRevived` and `totalHeartsLost`
  /// so a revived win never awards 3 stars.
  Future<bool> revive({required bool viaAd}) async {
    final current = state.asData?.value;
    if (current == null || current.status != GameStatus.failed) {
      return false;
    }

    if (viaAd && current.adRevivesUsed >= maxAdRevivesPerAttempt) {
      return false;
    }
    if (!viaAd && current.gemRevivesUsed >= maxGemRevivesPerAttempt) {
      return false;
    }

    if (!viaAd) {
      final paid = await ref
          .read(storageProvider.notifier)
          .spendGems(reviveGemCost);
      if (!paid) return false;
    }

    final restoredLives = math.min(
      2,
      current.maxLives < 2 ? 2 : current.maxLives,
    );
    final nextState = current.copyWith(
      lives: restoredLives,
      status: GameStatus.playing,
      hasRevived: true,
      adRevivesUsed: viaAd ? current.adRevivesUsed + 1 : current.adRevivesUsed,
      gemRevivesUsed: viaAd
          ? current.gemRevivesUsed
          : current.gemRevivesUsed + 1,
      reviveNonce: current.reviveNonce + 1,
    );
    state = AsyncValue.data(nextState);
    AnalyticsService.instance.logReviveUsed(
      method: viaAd ? 'ad' : 'gems',
      level: current.level.levelNumber,
    );
    await _persistSession(nextState);
    return true;
  }

  /// Restores the last escaped arrow back onto the board.
  bool undoMove() {
    final current = state.asData?.value;
    if (current == null ||
        current.status != GameStatus.playing ||
        current.moveHistory.isEmpty) {
      return false;
    }

    final last = current.moveHistory.last;
    final nextHistory = current.moveHistory.sublist(
      0,
      current.moveHistory.length - 1,
    );
    final nextRemaining = <ArrowPiece>[...current.remainingArrows, last.arrow];
    final nextScore = (current.score - last.scoreDelta).clamp(0, 999999);

    final nextState = current.copyWith(
      remainingArrows: nextRemaining,
      moveHistory: nextHistory,
      score: nextScore,
      clearHint: true,
      pathHintIds: const <String>[],
    );
    state = AsyncValue.data(nextState);

    HapticService.instance.light();
    AudioService.instance.playSfx('undo');
    unawaited(_persistSession(nextState));
    return true;
  }

  /// Highlights the next free arrow on the board for [hintCostCoins].
  Future<({bool success, String? reason})> useHint() async {
    final current = state.asData?.value;
    if (current == null || current.status != GameStatus.playing) {
      return (success: false, reason: null);
    }

    if (current.hintArrowId != null &&
        current.remainingArrows.any((a) => a.id == current.hintArrowId)) {
      AudioService.instance.playSfx('hint_used');
      return (success: true, reason: null);
    }

    final freeArrow = current.findFirstFreeArrow();
    if (freeArrow == null) {
      return (success: false, reason: 'No free arrow found.');
    }

    final storage = ref.read(storageProvider.notifier);
    final usedStoredHint = await storage.consumeBonusHint();
    if (!usedStoredHint) {
      final paid = await storage.spendCoins(hintCostCoins);
      if (!paid) {
        AudioService.instance.playSfx('arrow_blocked');
        return (
          success: false,
          reason: 'Need $hintCostCoins coins to use a Hint!',
        );
      }
    }

    // Payment awaited platform I/O, during which the player may have moved,
    // undone, won, failed, or left the level. Re-read live state so we never
    // overwrite newer moves with the stale pre-await snapshot.
    final fresh = state.asData?.value;
    final freshFree =
        (fresh != null &&
            fresh.status == GameStatus.playing &&
            identical(fresh.level, current.level))
        ? fresh.findFirstFreeArrow()
        : null;
    if (fresh == null || freshFree == null) {
      if (usedStoredHint) {
        await storage.addBonusHints(1);
      } else {
        await storage.addCoins(hintCostCoins);
      }
      return (success: false, reason: null);
    }

    final nextState = fresh.copyWith(
      hintArrowId: freshFree.id,
      usedAnyHint: true,
    );
    state = AsyncValue.data(nextState);

    unawaited(
      storage.recordHintUsed(
        level: current.level.levelNumber,
        isDailyChallenge: current.isDailyChallenge,
        mode: current.mode,
      ),
    );
    unawaited(_persistSession(nextState));
    AnalyticsService.instance.logHintUsed(
      source: usedStoredHint ? 'bonus_pack' : 'coins',
      level: current.level.levelNumber,
    );
    HapticService.instance.selection();
    AudioService.instance.playSfx('hint_used');
    return (success: true, reason: null);
  }

  // ---------------------------------------------------------------- boosters

  /// Live state if it is still the same playing board as [before].
  GameState? _sameBoard(GameState before) {
    final fresh = state.asData?.value;
    if (fresh == null ||
        fresh.status != GameStatus.playing ||
        !identical(fresh.level, before.level)) {
      return null;
    }
    return fresh;
  }

  /// "Remove Arrow" booster: clears [arrow] even if it is blocked.
  Future<bool> useRemoveBooster(ArrowPiece arrow) async {
    final current = state.asData?.value;
    if (current == null ||
        current.status != GameStatus.playing ||
        !current.remainingArrows.any((a) => a.id == arrow.id)) {
      return false;
    }
    final extras = ref.read(extrasProvider.notifier);
    if (!await extras.consumeBooster(BoosterKind.remove)) return false;
    final fresh = _sameBoard(current);
    if (fresh == null || !fresh.remainingArrows.any((a) => a.id == arrow.id)) {
      await extras.addBooster(BoosterKind.remove, 1); // refund
      return false;
    }
    _escapeArrow(fresh.copyWith(usedAnyHint: true), arrow);
    return true;
  }

  /// "Shield" booster: the next wrong tap costs no heart.
  Future<bool> activateShield() async {
    final current = state.asData?.value;
    if (current == null ||
        current.status != GameStatus.playing ||
        current.shieldActive) {
      return false;
    }
    final extras = ref.read(extrasProvider.notifier);
    if (!await extras.consumeBooster(BoosterKind.shield)) return false;
    final fresh = _sameBoard(current);
    if (fresh == null || fresh.shieldActive) {
      await extras.addBooster(BoosterKind.shield, 1); // refund
      return false;
    }
    state = AsyncValue.data(fresh.copyWith(shieldActive: true));
    HapticService.instance.selection();
    AudioService.instance.playSfx('hint_used');
    return true;
  }

  /// The next (up to) [count] arrows that can be cleared in order.
  static List<String> safePath(GameState gs, {int count = 3}) {
    var sim = gs;
    final ids = <String>[];
    for (var i = 0; i < count; i++) {
      final free = sim.findFirstFreeArrow();
      if (free == null) break;
      ids.add(free.id);
      sim = sim.copyWith(
        remainingArrows: sim.remainingArrows
            .where((a) => a.id != free.id)
            .toList(growable: false),
      );
    }
    return ids;
  }

  /// "Show Path" booster: highlights the next 3 safe moves in order.
  Future<bool> useShowPath() async {
    final current = state.asData?.value;
    if (current == null || current.status != GameStatus.playing) return false;
    if (safePath(current).isEmpty) return false;
    final extras = ref.read(extrasProvider.notifier);
    if (!await extras.consumeBooster(BoosterKind.path)) return false;
    final fresh = _sameBoard(current);
    final ids = fresh == null ? const <String>[] : safePath(fresh);
    if (fresh == null || ids.isEmpty) {
      await extras.addBooster(BoosterKind.path, 1); // refund
      return false;
    }
    final next = fresh.copyWith(pathHintIds: ids, usedAnyHint: true);
    state = AsyncValue.data(next);
    unawaited(_persistSession(next));
    HapticService.instance.selection();
    AudioService.instance.playSfx('hint_used');
    return true;
  }

  /// Grants a free hint highlight after watching a rewarded ad on the 10s idle banner.
  bool useFreeAdHint({bool isAdaptiveAssist = false}) {
    final current = state.asData?.value;
    if (current == null || current.status != GameStatus.playing) {
      return false;
    }
    final freeArrow = current.findFirstFreeArrow();
    if (freeArrow == null) return false;
    final nextState = current.copyWith(
      hintArrowId: freeArrow.id,
      usedAnyHint: true,
      adaptiveHelpShown: isAdaptiveAssist ? true : current.adaptiveHelpShown,
    );
    state = AsyncValue.data(nextState);
    unawaited(
      ref
          .read(storageProvider.notifier)
          .recordHintUsed(
            level: current.level.levelNumber,
            isDailyChallenge: current.isDailyChallenge,
            mode: current.mode,
          ),
    );
    unawaited(_persistSession(nextState));
    AnalyticsService.instance.logHintUsed(
      source: isAdaptiveAssist ? 'adaptive_assist' : 'rewarded_ad',
      level: current.level.levelNumber,
    );
    HapticService.instance.selection();
    AudioService.instance.playSfx('hint_used');
    return true;
  }
}

final gameControllerProvider =
    NotifierProvider<GameController, AsyncValue<GameState>>(GameController.new);
