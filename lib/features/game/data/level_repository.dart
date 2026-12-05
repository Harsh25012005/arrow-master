import 'dart:async' show unawaited;
import 'dart:collection';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/services/storage_service.dart';
import '../models/arrow_puzzle_models.dart';
import 'event_catalog.dart';
import 'world_catalog.dart';

/// Solver and difficulty analysis metrics for an [ArrowLevel].
class LevelAnalysis {
  const LevelAnalysis({
    required this.solvable,
    required this.activeDotCount,
    required this.coveredDotCount,
    required this.coverageRatio,
    required this.initialFreeCount,
    required this.initialFreeRatio,
    required this.peelWaves,
    required this.longestDependencyChain,
    required this.averageTurns,
    required this.averageFreeChoicesPerStep,
    required this.trapArrowCount,
    required this.minSegmentLength,
    required this.hasOverlapsOrOutOfBounds,
    required this.maskConnectedAndReachable,
    required this.difficultyScore,
  });

  final bool solvable;
  final int activeDotCount;
  final int coveredDotCount;
  final double coverageRatio;
  final int initialFreeCount;
  final double initialFreeRatio;
  final int peelWaves;
  final int longestDependencyChain;
  final double averageTurns;
  final double averageFreeChoicesPerStep;
  final int trapArrowCount;
  final int minSegmentLength;
  final bool hasOverlapsOrOutOfBounds;
  final bool maskConnectedAndReachable;
  final double difficultyScore;
}

/// Deterministic 1,040-level (26 Categories x 10 Items x 4 Levels) generator,
/// zero-gap silhouette builder, dependency solver, memory + disk LRU cache,
/// and background prefetcher.
class LevelRepository {
  LevelRepository._();

  static final LevelRepository instance = LevelRepository._();

  // v8: Classic (Normal) difficulty ramp retuned; drops stale cached boards.
  static const String _kDiskCacheKey = 'am_lvl_cache_v8';
  static const int _maxDiskCachedLevels = 16;

  SharedPreferences? _prefs;
  final Map<String, ArrowLevel> _memoryCache = <String, ArrowLevel>{};
  final LinkedHashMap<String, Map<String, dynamic>> _diskCacheMap =
      LinkedHashMap<String, Map<String, dynamic>>();
  final Set<String> _prefetching = <String>{};

  void attachPrefs(SharedPreferences prefs) {
    _prefs = prefs;
    final raw = prefs.getString(_kDiskCacheKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        _diskCacheMap.clear();
        for (final entry in decoded.entries) {
          if (entry.value is Map<String, dynamic>) {
            _diskCacheMap[entry.key] = entry.value as Map<String, dynamic>;
          }
        }
      } catch (_) {}
    }
  }

  static String cacheKey(
    int levelNumber,
    GameDifficulty difficulty, {
    GameMode mode = GameMode.world,
    bool isDaily = false,
    int? dailySeedOverride,
  }) {
    final effectiveMode = isDaily ? GameMode.daily : mode;
    if (effectiveMode == GameMode.daily) {
      final dSeed = dailySeedOverride ?? dailySeed();
      return 'daily_${dSeed}_${difficulty.name}';
    }
    return '${effectiveMode.name}_${levelNumber}_${difficulty.name}';
  }

  static int seedFor(
    int levelNumber, {
    GameMode mode = GameMode.world,
    bool isDaily = false,
    int? overrideDailySeed,
    GameDifficulty difficulty = GameDifficulty.normal,
  }) {
    final effectiveMode = isDaily ? GameMode.daily : mode;
    if (effectiveMode == GameMode.daily) {
      return (overrideDailySeed ?? dailySeed()) + difficulty.index * 997;
    }
    if (effectiveMode == GameMode.event) {
      final d = EventCatalog.decode(levelNumber);
      // Winter keeps its original seeds so boards never change for it.
      final base = d.slot == EventCatalog.winterSlot
          ? d.n
          : d.slot * 1000 + d.n;
      return base * 92821 + 4451 + difficulty.index * 313;
    }
    final n = levelNumber.clamp(1, CategoryCatalog.totalLevels);
    if (effectiveMode == GameMode.normal) {
      return n * 131071 + 7919 + difficulty.index * 313;
    }
    final cat = CategoryCatalog.categoryForLevel(n);
    return n * 104729 + cat.categorySalt + difficulty.index * 313;
  }

  /// Loads regular level [levelNumber] (`1..1040`) for [mode] (`normal` classic
  /// full-grid or `world` vector shape) or Today's Daily Challenge.
  Future<ArrowLevel> loadLevel(
    int levelNumber, {
    GameDifficulty difficulty = GameDifficulty.normal,
    GameMode mode = GameMode.world,
    bool isDaily = false,
    int? dailySeedOverride,
  }) async {
    final effectiveMode = isDaily ? GameMode.daily : mode;
    final safeLvl = _safeLevel(levelNumber, effectiveMode);
    final dSeed = dailySeedOverride ?? dailySeed();
    final key = cacheKey(
      safeLvl,
      difficulty,
      mode: effectiveMode,
      isDaily: effectiveMode == GameMode.daily,
      dailySeedOverride: dSeed,
    );

    final memHit = _memoryCache[key];
    if (memHit != null) {
      if (effectiveMode != GameMode.daily && _hasNext(safeLvl, effectiveMode)) {
        _schedulePrefetch(safeLvl + 1, difficulty, mode: effectiveMode);
      }
      return memHit;
    }

    final diskHit = _diskCacheMap[key];
    if (diskHit != null) {
      try {
        final parsed = ArrowLevel.fromJson(diskHit);
        final a = _analyzeLevel(parsed);
        if (parsed.mode == effectiveMode &&
            a.solvable &&
            !a.hasOverlapsOrOutOfBounds &&
            a.minSegmentLength >= 2 &&
            a.coveredDotCount == a.activeDotCount) {
          _memoryCache[key] = parsed;
          if (effectiveMode != GameMode.daily &&
              _hasNext(safeLvl, effectiveMode)) {
            _schedulePrefetch(safeLvl + 1, difficulty, mode: effectiveMode);
          }
          return parsed;
        }
      } catch (_) {}
    }

    final level = await compute(_prepareLevelInIsolate, (
      levelNumber: safeLvl,
      isDaily: effectiveMode == GameMode.daily,
      modeName: effectiveMode.name,
      dailySeed: dSeed,
      difficultyName: difficulty.name,
    ));

    _memoryCache[key] = level;
    _writeDiskCache(key, level);

    if (effectiveMode != GameMode.daily && _hasNext(safeLvl, effectiveMode)) {
      _schedulePrefetch(safeLvl + 1, difficulty, mode: effectiveMode);
    }
    return level;
  }

  void _schedulePrefetch(
    int nextLevel,
    GameDifficulty difficulty, {
    required GameMode mode,
  }) {
    final key = cacheKey(nextLevel, difficulty, mode: mode);
    if (_memoryCache.containsKey(key) ||
        _diskCacheMap.containsKey(key) ||
        _prefetching.contains(key)) {
      return;
    }
    _prefetching.add(key);
    Future<void>.delayed(const Duration(milliseconds: 120), () async {
      try {
        final lvl = await compute(_prepareLevelInIsolate, (
          levelNumber: nextLevel,
          isDaily: false,
          modeName: mode.name,
          dailySeed: dailySeed(),
          difficultyName: difficulty.name,
        ));
        _memoryCache[key] = lvl;
        _writeDiskCache(key, lvl);
      } catch (_) {
      } finally {
        _prefetching.remove(key);
      }
    });
  }

  void _writeDiskCache(String key, ArrowLevel level) {
    final prefs = _prefs;
    if (prefs == null) return;
    _diskCacheMap.remove(key);
    _diskCacheMap[key] = level.toJson();
    while (_diskCacheMap.length > _maxDiskCachedLevels) {
      _diskCacheMap.remove(_diskCacheMap.keys.first);
    }
    unawaited(prefs.setString(_kDiskCacheKey, jsonEncode(_diskCacheMap)));
  }

  /// Valid level number for [mode] (events use slot-encoded numbers).
  static int _safeLevel(int levelNumber, GameMode mode) => switch (mode) {
    GameMode.daily => 0,
    GameMode.event => EventCatalog.normalize(levelNumber),
    _ => levelNumber.clamp(1, CategoryCatalog.totalLevels),
  };

  /// Whether a following level exists to prefetch.
  static bool _hasNext(int safeLvl, GameMode mode) => mode == GameMode.event
      ? EventCatalog.decode(safeLvl).n < 10
      : mode != GameMode.daily && safeLvl < CategoryCatalog.totalLevels;

  /// Synchronous generator helper for unit tests and offline tools.
  ArrowLevel generateLevelSync(
    int levelNumber, {
    GameDifficulty difficulty = GameDifficulty.normal,
    GameMode mode = GameMode.world,
    bool isDaily = false,
    int? overrideDailySeed,
  }) {
    final effectiveMode = isDaily ? GameMode.daily : mode;
    return _generateValidatedLevel(
      levelNumber: _safeLevel(levelNumber, effectiveMode),
      mode: effectiveMode,
      isDaily: effectiveMode == GameMode.daily,
      dailySeed: overrideDailySeed ?? dailySeed(),
      difficulty: difficulty,
    );
  }

  /// Computes full structural, mask, and solver difficulty metrics.
  LevelAnalysis analyzeLevel(ArrowLevel level) => _analyzeLevel(level);

  static int dailySeed([DateTime? dt]) {
    final now = dt ?? DateTime.now();
    return (now.year * 10000 + now.month * 100 + now.day) * 104729 + 13;
  }

  static DateTime dateFromDailySeed(int seed) {
    final raw = (seed - 13) ~/ 104729;
    final year = (raw ~/ 10000).clamp(2020, 2100);
    final month = ((raw % 10000) ~/ 100).clamp(1, 12);
    final day = (raw % 100).clamp(1, 31);
    return DateTime(year, month, day);
  }
}

ArrowLevel _prepareLevelInIsolate(
  ({
    int levelNumber,
    bool isDaily,
    String modeName,
    int dailySeed,
    String difficultyName,
  })
  args,
) {
  final difficulty = GameDifficulty.fromStorage(args.difficultyName);
  final mode = args.isDaily
      ? GameMode.daily
      : switch (args.modeName) {
          'normal' => GameMode.normal,
          'event' => GameMode.event,
          _ => GameMode.world,
        };
  return _generateValidatedLevel(
    levelNumber: args.levelNumber,
    mode: mode,
    isDaily: args.isDaily,
    dailySeed: args.dailySeed,
    difficulty: difficulty,
  );
}

final Map<String, double> _itemFillCache = <String, double>{};

double _fillFractionFor(ItemDef item) {
  final key = '${item.categoryIndex}_${item.itemIndex}';
  return _itemFillCache.putIfAbsent(key, () {
    final mask = ShapeDslRasterizer.rasterizeSolid(
      op: item.maskOp,
      cols: 14,
      rows: 14,
      aspectRatio: item.aspectRatio,
    );
    var active = 0;
    for (final v in mask) {
      if (v) active++;
    }
    return (active / 196.0).clamp(0.32, 0.88);
  });
}

({int cols, int rows}) _fitAspectDims(double targetArea, double aspectRatio) {
  final safeAr = aspectRatio.clamp(0.60, 1.65);
  var cols = math.sqrt(targetArea * safeAr).round().clamp(6, 21);
  var rows = (cols / safeAr).round().clamp(7, 26);
  // If tall clamping reduced height at 26, allow cols to expand up to 21
  if (rows == 26 && cols * rows < targetArea && cols < 21) {
    cols = (targetArea / 26.0).round().clamp(cols, 21);
  }
  // If wide clamping capped width at 21, allow rows to rise smoothly
  if (cols == 21 && cols * rows < targetArea && rows < 24) {
    rows = (targetArea / 21.0).round().clamp(rows, 24);
  }
  return (cols: cols, rows: rows);
}

({
  int cols,
  int rows,
  ItemDef item,
  bool fullRectangle,
  int minLen,
  int maxLen,
  int turnBias,
  int minWaves,
  double maxInitialFreeRatio,
  int categorySalt,
  bool isBoss,
  bool isRelaxing,
})
_curveSpecFor({
  required int levelNumber,
  required GameMode mode,
  required bool isDaily,
  required int dailySeed,
  required GameDifficulty difficulty,
}) {
  if (isDaily || mode == GameMode.daily) {
    final dailyDate = LevelRepository.dateFromDailySeed(dailySeed);
    final item = CategoryCatalog.itemForDaily(dailyDate);
    final dims = _fitAspectDims(210.0, item.aspectRatio);
    return (
      cols: dims.cols,
      rows: dims.rows,
      item: item,
      fullRectangle: false,
      minLen: 3,
      maxLen: 12,
      turnBias: 5,
      minWaves: 8,
      maxInitialFreeRatio: (0.22 + difficulty.freeRatioOffset).clamp(
        0.10,
        0.30,
      ),
      categorySalt: 8887,
      isBoss: false,
      isRelaxing: false,
    );
  }

  if (mode == GameMode.event) {
    // Seasonal event: 10 hand-made shapes, one board each, ramping up.
    final d = EventCatalog.decode(levelNumber);
    final items = EventCatalog.itemsForSlot(d.slot);
    final e = d.n;
    final item = items[e - 1];
    final dims = _fitAspectDims(150.0 + e * 16.0, item.aspectRatio);
    return (
      cols: dims.cols,
      rows: dims.rows,
      item: item,
      fullRectangle: false,
      minLen: 3,
      maxLen: 6 + e,
      turnBias: (3 + e ~/ 2).clamp(1, 9),
      minWaves: 6 + e,
      maxInitialFreeRatio: (0.30 - e * 0.015 + difficulty.freeRatioOffset)
          .clamp(0.10, 0.30),
      categorySalt: 9137,
      isBoss: e == items.length,
      isRelaxing: false,
    );
  }

  final n = levelNumber.clamp(1, CategoryCatalog.totalLevels);
  final cat = CategoryCatalog.categoryForLevel(n);
  final item = CategoryCatalog.itemForLevel(n);
  final stage = CategoryCatalog.itemStageForLevel(n); // 1..4
  final isNormal = mode == GameMode.normal;

  if (isNormal) {
    // Classic Full Rectangular Dot Grid Boards (Figma 18:2043), completely
    // distinct from themed World silhouette levels.
    final isBoss = n % 10 == 0;
    final isRelaxing = n > 8 && (n % 8 == 5) && !isBoss;
    // Steady log-shaped ramp: noticeably harder through the first ~200 levels
    // (where most play happens), then keeps climbing more gently to Lv1040.
    final ramp = n <= 1
        ? 0.0
        : (math.log(1.0 + (n - 1) / 20.0) / math.log(1.0 + 1039.0 / 20.0))
              .clamp(0.0, 1.0);
    final bossBump = isBoss ? 1 : 0;
    final cols = n == 1
        ? 5
        : (n == 2
              ? 6
              : (n <= 5
                    ? 7
                    : (7.0 + ramp * 9.0 + bossBump).round().clamp(7, 16)));
    final rows = n == 1
        ? 6
        : (n == 2
              ? 7
              : (n <= 5
                    ? 8
                    : (8.0 + ramp * 12.0 + bossBump).round().clamp(8, 20)));
    final minLen = n < 10 ? 2 : (n < 60 ? 3 : (n < 300 ? 4 : 5));
    final maxLen = (4.0 + ramp * 12.0).round().clamp(4, 16);
    var turnBias = (2.0 + ramp * 7.0 - (isRelaxing ? 2.0 : 0.0)).round().clamp(
      1,
      9,
    );
    if (isBoss) turnBias = math.min(9, turnBias + 1);
    var minWaves = n <= 3 ? 2 : (4.0 + ramp * 20.0).round();
    if (isBoss) minWaves += 1;
    if (isRelaxing) minWaves = math.max(3, minWaves - 2);

    // Fewer arrows free at the start as levels climb. The old step caps stay
    // as a ceiling so no level ever becomes easier than before.
    final double oldTierCap = n <= 3
        ? 0.55
        : (n <= 20 ? 0.44 : (n <= 100 ? 0.28 : (n <= 400 ? 0.20 : 0.12)));
    final double tierCap = n <= 3
        ? oldTierCap
        : math.min(oldTierCap, 0.44 - ramp * 0.34);
    var maxFree =
        (tierCap + difficulty.freeRatioOffset - (isBoss ? 0.02 : 0.0));
    if (isRelaxing) maxFree = math.min(0.45, tierCap + 0.08);
    maxFree = maxFree.clamp(0.05, isRelaxing ? tierCap + 0.08 : tierCap);

    return (
      cols: cols,
      rows: rows,
      item: item,
      fullRectangle: true,
      minLen: minLen,
      maxLen: maxLen,
      turnBias: turnBias,
      minWaves: minWaves,
      maxInitialFreeRatio: maxFree,
      categorySalt: 7919,
      isBoss: isBoss,
      isRelaxing: isRelaxing,
    );
  }

  // World Levels 1..3 remain 6x8 Apple silhouettes cleanly
  if (n <= 3) {
    return (
      cols: 6,
      rows: 8,
      item: item,
      fullRectangle: false,
      minLen: 2,
      maxLen: 4,
      turnBias: 1,
      minWaves: 2,
      maxInitialFreeRatio: 0.60,
      categorySalt: cat.categorySalt,
      isBoss: false,
      isRelaxing: false,
    );
  }

  final isBoss = n % 10 == 0;
  // 1-in-8 relaxing breather
  final isRelaxing = n > 8 && (n % 8 == 5) && !isBoss;

  final t = ((n - 4) / 1036.0).clamp(0.0, 1.0);
  // Normalize target active dot count across both chunky & slender shapes so
  // puzzle size and complexity climb steadily across every 100-level window.
  final stageBoost = (stage - 1) * 0.04;
  final bossDotBoost = isBoss ? 1.12 : 1.0;
  final desiredDots =
      (34.0 + math.pow(t, 1.02) * 260.0) * (1.0 + stageBoost) * bossDotBoost;
  final fillFrac = _fillFractionFor(item);
  final boundingArea = (desiredDots / fillFrac).clamp(56.0, 540.0);
  final dims = _fitAspectDims(boundingArea, item.aspectRatio);

  final minLen = n < 36 ? 2 : (n < 320 ? 3 : (n < 720 ? 4 : 5));
  final maxLen = (5.0 + t * 12.0).round().clamp(5, 17);
  var turnBias = (2.0 + t * 7.0 - (isRelaxing ? 2.0 : 0.0)).round().clamp(1, 9);
  if (isBoss) turnBias = math.min(9, turnBias + 1);

  // Min peel waves ramp cleanly: Lv4..20 (4+), Lv21..100 (5..8),
  // Lv101..400 (8..11), Lv401..1040 (12..19)
  var minWaves = switch (n) {
    <= 20 => 4,
    <= 100 => (5.0 + ((n - 20) / 80.0) * 3.0).round(),
    <= 400 => (8.0 + ((n - 100) / 300.0) * 3.5).round(),
    _ => (12.0 + ((n - 400) / 640.0) * 6.5).round(),
  };
  if (isBoss) minWaves += 1;
  if (isRelaxing) minWaves = math.max(3, minWaves - 2);

  // Tight initial-free ratios (harder curve):
  // - Lv4..20 <= 0.45
  // - Lv21..100 <= 0.30
  // - Lv101..400 <= 0.20
  // - Lv401..1040 <= 0.12
  double tierCap;
  double baseMaxFree;
  if (n <= 20) {
    tierCap = 0.45;
    baseMaxFree = 0.45 - ((n - 4) / 16.0) * 0.10;
  } else if (n <= 100) {
    tierCap = 0.30;
    baseMaxFree = 0.30 - ((n - 21) / 79.0) * 0.08;
  } else if (n <= 400) {
    tierCap = 0.20;
    baseMaxFree = 0.20 - ((n - 101) / 299.0) * 0.06;
  } else {
    tierCap = 0.12;
    baseMaxFree = 0.12 - ((n - 401) / 639.0) * 0.04;
  }

  var maxFree = baseMaxFree + difficulty.freeRatioOffset;
  if (isBoss) maxFree -= 0.02;
  if (isRelaxing) maxFree = math.min(0.45, tierCap + 0.08);
  final effectiveHardCap = (difficulty == GameDifficulty.normal && !isRelaxing)
      ? tierCap
      : (tierCap + 0.08);
  maxFree = maxFree.clamp(0.05, effectiveHardCap);

  return (
    cols: dims.cols,
    rows: dims.rows,
    item: item,
    fullRectangle: false,
    minLen: minLen,
    maxLen: maxLen,
    turnBias: turnBias,
    minWaves: minWaves,
    maxInitialFreeRatio: maxFree,
    categorySalt: cat.categorySalt,
    isBoss: isBoss,
    isRelaxing: isRelaxing,
  );
}

ArrowLevel _attachKeyIfEligible(
  ArrowLevel level, {
  required bool isDaily,
  required GameMode mode,
}) {
  final hasKey =
      !isDaily &&
      mode != GameMode.event &&
      level.levelNumber >= 3 &&
      level.levelNumber % 3 == 0;
  if (!hasKey) {
    return ArrowLevel(
      levelNumber: level.levelNumber,
      cols: level.cols,
      rows: level.rows,
      arrows: level.arrows,
      coinReward: level.coinReward,
      baseScore: level.baseScore,
      mode: mode,
      mask: level.mask,
      keyArrowId: null,
    );
  }
  if (level.keyArrow != null && level.mode == mode) return level;
  if (level.arrows.isEmpty) {
    return ArrowLevel(
      levelNumber: level.levelNumber,
      cols: level.cols,
      rows: level.rows,
      arrows: level.arrows,
      coinReward: level.coinReward,
      baseScore: level.baseScore,
      mode: mode,
      mask: level.mask,
      keyArrowId: level.keyArrowId,
    );
  }

  final cx = (level.cols - 1) / 2.0;
  final cy = (level.rows - 1) / 2.0;
  var chosen = level.arrows[level.arrows.length ~/ 2];
  var bestScore = double.infinity;
  for (final a in level.arrows) {
    final mid = a.occupiedCells[a.occupiedCells.length ~/ 2];
    final dx = mid.x - cx;
    final dy = mid.y - cy;
    final dist = dx * dx + dy * dy + (a.occupiedCells.length >= 3 ? 0.0 : 3.0);
    if (dist < bestScore) {
      bestScore = dist;
      chosen = a;
    }
  }

  return ArrowLevel(
    levelNumber: level.levelNumber,
    cols: level.cols,
    rows: level.rows,
    arrows: level.arrows,
    coinReward: level.coinReward,
    baseScore: level.baseScore,
    mode: mode,
    mask: level.mask,
    keyArrowId: chosen.id,
  );
}

ArrowLevel _generateValidatedLevel({
  required int levelNumber,
  GameMode mode = GameMode.world,
  required bool isDaily,
  required int dailySeed,
  required GameDifficulty difficulty,
}) {
  final effectiveMode = isDaily ? GameMode.daily : mode;
  final spec = _curveSpecFor(
    levelNumber: levelNumber,
    mode: effectiveMode,
    isDaily: effectiveMode == GameMode.daily,
    dailySeed: dailySeed,
    difficulty: difficulty,
  );

  final baseSeed = LevelRepository.seedFor(
    levelNumber,
    mode: effectiveMode,
    isDaily: effectiveMode == GameMode.daily,
    overrideDailySeed: dailySeed,
    difficulty: difficulty,
  );

  var mask = spec.fullRectangle
      ? BoardMask(
          cols: spec.cols,
          rows: spec.rows,
          active: List<bool>.filled(spec.cols * spec.rows, true),
          dotCount: spec.cols * spec.rows,
        )
      : BoardMask.fromItem(cols: spec.cols, rows: spec.rows, item: spec.item);

  if (mask.dotCount < 14) {
    mask = BoardMask(
      cols: spec.cols,
      rows: spec.rows,
      active: List<bool>.filled(spec.cols * spec.rows, true),
      dotCount: spec.cols * spec.rows,
    );
  }

  final reward = isDaily
      ? 150
      : effectiveMode == GameMode.event
      ? 40
      : (15 + (levelNumber ~/ 10) * 5 + (spec.isBoss ? 10 : 0)).clamp(15, 140);
  final baseScore = isDaily ? 20000 : (10000 + levelNumber * 150);
  final isFullRect = mask.dotCount == spec.cols * spec.rows;
  final maskList = isFullRect ? null : mask.active;

  ArrowLevel? bestPassing;
  var bestPassScore = -1e9;
  ArrowLevel? bestZeroGap;
  var bestZeroGapScore = -1e9;

  var passingEvaluated = 0;
  final targetBossSamples = spec.isBoss ? 5 : 1;
  const maxAttempts = 64;

  for (var attempt = 0; attempt < maxAttempts; attempt++) {
    final rng = math.Random(baseSeed + attempt * 131);
    final rawCandidate = _fastReverseBuild(
      levelNumber: levelNumber,
      cols: spec.cols,
      rows: spec.rows,
      mask: mask,
      maskList: maskList,
      minLen: spec.minLen,
      maxLen: spec.maxLen,
      turnBias: spec.turnBias,
      isBoss: spec.isBoss,
      reward: reward,
      baseScore: baseScore,
      attempt: attempt,
      rng: rng,
    );

    final filled = _fillAllGapsZeroEmpty(
      rawCandidate,
      mask: mask,
      maxFreeRatio: spec.maxInitialFreeRatio,
      rng: rng,
    );

    final analysis = _analyzeLevel(filled);
    if (!analysis.solvable ||
        analysis.hasOverlapsOrOutOfBounds ||
        analysis.minSegmentLength < 2 ||
        analysis.coveredDotCount != analysis.activeDotCount) {
      continue;
    }

    // Tutorial invariants on Lv1 & Lv2
    if (!isDaily && levelNumber == 1 && analysis.initialFreeCount < 1) {
      continue;
    }
    if (!isDaily &&
        levelNumber == 2 &&
        (analysis.initialFreeCount < 1 ||
            filled.arrows.length - analysis.initialFreeCount < 1 ||
            filled.arrows.length < 4)) {
      continue;
    }

    final capOverage = math.max(
      0.0,
      analysis.initialFreeRatio - spec.maxInitialFreeRatio,
    );
    final waveShortfall = math.max(0, spec.minWaves - analysis.peelWaves);
    final quality =
        analysis.difficultyScore - capOverage * 3200.0 - waveShortfall * 45.0;

    if (quality > bestZeroGapScore) {
      bestZeroGapScore = quality;
      bestZeroGap = filled;
    }

    final passesFree = levelNumber <= 3 && !isDaily
        ? analysis.initialFreeRatio <= 0.65
        : analysis.initialFreeRatio <= spec.maxInitialFreeRatio;
    final passesWaves = analysis.peelWaves >= spec.minWaves;

    if (passesFree && passesWaves) {
      passingEvaluated++;
      if (analysis.difficultyScore > bestPassScore) {
        bestPassScore = analysis.difficultyScore;
        bestPassing = filled;
      }
      if (passingEvaluated >= targetBossSamples &&
          (spec.isBoss
              ? attempt >= 8
              : (levelNumber > 680 ? attempt >= 3 : attempt >= 2))) {
        return _attachKeyIfEligible(
          bestPassing!,
          isDaily: isDaily,
          mode: effectiveMode,
        );
      }
    }
  }

  final chosen =
      bestPassing ??
      bestZeroGap ??
      _guaranteedZeroGapMaskFallback(
        levelNumber: levelNumber,
        cols: spec.cols,
        rows: spec.rows,
        mask: mask,
        maskList: maskList,
        reward: reward,
        baseScore: baseScore,
        seed: baseSeed,
      );

  return _attachKeyIfEligible(chosen, isDaily: isDaily, mode: effectiveMode);
}

ArrowLevel _fastReverseBuild({
  required int levelNumber,
  required int cols,
  required int rows,
  required BoardMask mask,
  required List<bool>? maskList,
  required int minLen,
  required int maxLen,
  required int turnBias,
  required bool isBoss,
  required int reward,
  required int baseScore,
  int attempt = 0,
  required math.Random rng,
}) {
  final total = cols * rows;
  final activeMask = mask.active;
  final occupied = Uint8List(total);
  final heat = Int32List(total);
  final uncoveredHeat = Int32List(total);
  final tempRay = Uint8List(total);
  final tempVisited = Uint8List(total);
  final rayBlocked = <bool>[];
  final rayOwners = List<List<int>>.generate(total, (_) => <int>[]);

  var occupiedCount = 0;
  final activeGoal = mask.dotCount;
  final placedReversed =
      <
        ({
          String id,
          List<int> headToTailIdx,
          List<int> rayIdx,
          ArrowDirection dir,
        })
      >[];
  var idCounter = 1;

  void markCovered(int cellIdx) {
    for (final owner in rayOwners[cellIdx]) {
      if (!rayBlocked[owner]) {
        rayBlocked[owner] = true;
        for (final ri in placedReversed[owner].rayIdx) {
          uncoveredHeat[ri]--;
        }
      }
    }
  }

  const dirs = ArrowDirection.values;

  bool rayClear(int hx, int hy, ArrowDirection dir) {
    var x = hx + dir.dx;
    var y = hy + dir.dy;
    while (x >= 0 && x < cols && y >= 0 && y < rows) {
      if (occupied[y * cols + x] != 0) return false;
      x += dir.dx;
      y += dir.dy;
    }
    return true;
  }

  int emptyNeighborsOf(int x, int y) {
    var c = 0;
    for (final ad in dirs) {
      final ax = x + ad.dx;
      final ay = y + ad.dy;
      if (ax >= 0 && ax < cols && ay >= 0 && ay < rows) {
        final ai = ay * cols + ax;
        if (activeMask[ai] && occupied[ai] == 0) c++;
      }
    }
    return c;
  }

  final candX = <int>[];
  final candY = <int>[];
  final candDir = <ArrowDirection>[];
  final candScore = <int>[];

  while (occupiedCount < activeGoal) {
    candX.clear();
    candY.clear();
    candDir.clear();
    candScore.clear();

    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < cols; x++) {
        final headIdx = y * cols + x;
        if (!activeMask[headIdx] || occupied[headIdx] != 0) continue;

        for (final d in dirs) {
          final bx = x - d.dx;
          final by = y - d.dy;
          if (bx < 0 || bx >= cols || by < 0 || by >= rows) continue;
          final neckIdx = by * cols + bx;
          if (!activeMask[neckIdx] || occupied[neckIdx] != 0) continue;
          if (!rayClear(x, y, d)) continue;

          // Measure open ray length inside active mask for deeper trap paths.
          var raySteps = 0;
          var rx = x + d.dx;
          var ry = y + d.dy;
          while (rx >= 0 && rx < cols && ry >= 0 && ry < rows) {
            if (activeMask[ry * cols + rx]) raySteps++;
            rx += d.dx;
            ry += d.dy;
          }

          final uncovHits = uncoveredHeat[headIdx] + uncoveredHeat[neckIdx];
          final hasUnblockedSoFar = placedReversed.length >= 2;
          final coverBonus = uncovHits > 0
              ? (levelNumber > 20 ? 220 + uncovHits * 28 : 40)
              : (hasUnblockedSoFar && levelNumber > 20 ? -120 : 0);
          final minWantRay = levelNumber > 400 ? 4 : (levelNumber > 80 ? 3 : 1);
          final zeroRayPenalty = (raySteps < minWantRay && levelNumber > 20)
              ? -90
              : 0;

          // Encourage arrows placed early in reverse build to point deep inward
          // so future arrows block them (long tempting rays + single blockers).
          final inwardBonus = placedReversed.length < 18
              ? raySteps * 6
              : (raySteps >= 3 ? raySteps * 4 : 0);

          // Hug narrow empty pockets (degree 1 or 2) to prevent 1-cell voids.
          final neckEmptyDeg = emptyNeighborsOf(bx, by);
          final pocketBonus = neckEmptyDeg <= 2 ? 12 : 0;

          final blockerScore =
              coverBonus +
              zeroRayPenalty +
              pocketBonus +
              heat[headIdx] * 8 +
              heat[neckIdx] * 5;
          candX.add(x);
          candY.add(y);
          candDir.add(d);
          candScore.add(
            blockerScore + inwardBonus + (isBoss ? 4 : 0) + rng.nextInt(3),
          );
        }
      }
    }

    if (candX.isEmpty) break;

    final order = List<int>.generate(candX.length, (i) => i)
      ..sort((a, b) => candScore[b].compareTo(candScore[a]));
    final poolFrac = attempt >= 8 ? 0.03 : (levelNumber > 150 ? 0.06 : 0.14);
    final pool = math.max(1, (order.length * poolFrac).ceil());
    final pickIdx = order[rng.nextInt(pool)];

    final hx = candX[pickIdx];
    final hy = candY[pickIdx];
    final d = candDir[pickIdx];
    final headIdx = hy * cols + hx;
    final neckIdx = (hy - d.dy) * cols + (hx - d.dx);

    final rayIdxList = <int>[];
    var rx = hx + d.dx;
    var ry = hy + d.dy;
    while (rx >= 0 && rx < cols && ry >= 0 && ry < rows) {
      final ri = ry * cols + rx;
      tempRay[ri] = 1;
      rayIdxList.add(ri);
      rx += d.dx;
      ry += d.dy;
    }

    final dense = occupiedCount > activeGoal * 0.52;
    final lo = dense ? (levelNumber > 300 ? 3 : 2) : minLen;
    final hi = dense ? math.min(8, maxLen) : maxLen;
    final targetLen = lo + rng.nextInt(math.max(1, hi - lo + 1));

    final stack = <int>[neckIdx];
    tempVisited[headIdx] = 1;
    tempVisited[neckIdx] = 1;
    final visitedList = <int>[headIdx, neckIdx];
    var best = <int>[neckIdx];
    var carves = 0;

    while (stack.isNotEmpty && carves < 54) {
      carves++;
      final currIdx = stack.last;
      final cx = currIdx % cols;
      final cy = currIdx ~/ cols;
      final prevIdx = stack.length >= 2 ? stack[stack.length - 2] : headIdx;
      final prevDx = cx - (prevIdx % cols);
      final prevDy = cy - (prevIdx ~/ cols);

      var bestNext = -1;
      var bestRank = -999999;

      for (final nd in dirs) {
        final nx = cx + nd.dx;
        final ny = cy + nd.dy;
        if (nx < 0 || nx >= cols || ny < 0 || ny >= rows) continue;
        final ni = ny * cols + nx;
        if (!activeMask[ni] ||
            occupied[ni] != 0 ||
            tempVisited[ni] != 0 ||
            tempRay[ni] != 0) {
          continue;
        }
        final turned = (nd.dx != prevDx || nd.dy != prevDy) ? turnBias : 0;
        final inter =
            (uncoveredHeat[ni] > 0 ? (levelNumber > 20 ? 32 : 12) : 0) +
            (heat[ni] > 0 ? 5 : 0);
        // Count occupied/boundary adjacency + prioritize consuming degree-1 pockets
        var wallAdj = 0;
        var emptyDeg = 0;
        for (final ad in dirs) {
          final ax = nx + ad.dx;
          final ay = ny + ad.dy;
          if (ax < 0 ||
              ax >= cols ||
              ay < 0 ||
              ay >= rows ||
              !activeMask[ay * cols + ax] ||
              occupied[ay * cols + ax] != 0) {
            wallAdj++;
          } else if (tempVisited[ay * cols + ax] == 0) {
            emptyDeg++;
          }
        }
        final deadEndSweep = emptyDeg <= 1 ? 14 : 0;
        final rank = inter + turned + wallAdj + deadEndSweep + rng.nextInt(3);
        if (rank > bestRank) {
          bestRank = rank;
          bestNext = ni;
        }
      }

      if (bestNext >= 0) {
        tempVisited[bestNext] = 1;
        visitedList.add(bestNext);
        stack.add(bestNext);
        if (stack.length > best.length) {
          best = List<int>.from(stack);
        }
        if (best.length + 1 >= targetLen) break;
      } else {
        stack.removeLast();
      }
    }

    for (final vi in visitedList) {
      tempVisited[vi] = 0;
    }

    final pathIdx = <int>[headIdx, ...best];
    for (final pi in pathIdx) {
      occupied[pi] = 1;
      occupiedCount++;
      markCovered(pi);
    }

    final myIdx = placedReversed.length;
    rayBlocked.add(false);
    for (final ri in rayIdxList) {
      tempRay[ri] = 0;
      heat[ri] += 1;
      uncoveredHeat[ri] += 1;
      rayOwners[ri].add(myIdx);
    }

    placedReversed.add((
      id: 'L${levelNumber}_${idCounter.toString().padLeft(2, '0')}',
      headToTailIdx: pathIdx,
      rayIdx: rayIdxList,
      dir: d,
    ));
    idCounter++;
  }

  // Pass A: Tail-absorb adjacent empty pockets safely
  final laterRays = Uint8List(total);
  final maxAbsorbLen = (maxLen + 14).clamp(6, 36);
  for (var i = placedReversed.length - 1; i >= 0; i--) {
    final entry = placedReversed[i];
    final path = entry.headToTailIdx;
    for (final ri in entry.rayIdx) {
      tempRay[ri] = 1;
    }
    var grew = true;
    while (grew && path.length < maxAbsorbLen) {
      grew = false;
      final tail = path.last;
      final tx = tail % cols;
      final ty = tail ~/ cols;
      var bestExt = -1;
      var bestExtScore = -999;
      for (final nd in dirs) {
        final nx = tx + nd.dx;
        final ny = ty + nd.dy;
        if (nx < 0 || nx >= cols || ny < 0 || ny >= rows) continue;
        final ni = ny * cols + nx;
        if (!activeMask[ni] ||
            occupied[ni] != 0 ||
            tempRay[ni] != 0 ||
            laterRays[ni] != 0) {
          continue;
        }
        final sc = uncoveredHeat[ni] * 10 - emptyNeighborsOf(nx, ny);
        if (sc > bestExtScore) {
          bestExtScore = sc;
          bestExt = ni;
        }
      }
      if (bestExt >= 0) {
        path.add(bestExt);
        occupied[bestExt] = 1;
        occupiedCount++;
        markCovered(bestExt);
        grew = true;
      }
    }
    for (final ri in entry.rayIdx) {
      tempRay[ri] = 0;
      laterRays[ri] = 1;
    }
  }

  final arrowsOut = <ArrowPiece>[];
  for (final entry in placedReversed.reversed) {
    final pts = entry.headToTailIdx.reversed
        .map((i) => GridPoint(i % cols, i ~/ cols))
        .toList();
    arrowsOut.add(
      ArrowPiece(
        id: entry.id,
        waypoints: _compressWaypoints(pts),
        direction: entry.dir,
      ),
    );
  }

  return ArrowLevel(
    levelNumber: levelNumber,
    cols: cols,
    rows: rows,
    arrows: arrowsOut,
    coinReward: reward,
    baseScore: baseScore,
    mask: maskList,
  );
}

/// Mandatory 7B Gap-Filler pass ensuring EVERY masked cell on the board is
/// covered by a valid >= 2-cell acyclic arrow (`coveredDotCount == activeDotCount`).
ArrowLevel _fillAllGapsZeroEmpty(
  ArrowLevel level, {
  required BoardMask mask,
  required double maxFreeRatio,
  required math.Random rng,
}) {
  final cols = level.cols;
  final rows = level.rows;
  final total = cols * rows;
  final activeMask = mask.active;
  const dirs = ArrowDirection.values;

  final cellOwner = Int32List(total)..fillRange(0, total, -1);
  // Expanded polyline cells in tail -> head order for each arrow
  final arrowCells = <List<GridPoint>>[];
  final arrowDirs = <ArrowDirection>[];
  final arrowIds = <String>[];

  for (var ai = 0; ai < level.arrows.length; ai++) {
    final a = level.arrows[ai];
    final pts = List<GridPoint>.from(a.occupiedCells);
    arrowCells.add(pts);
    arrowDirs.add(a.direction);
    arrowIds.add(a.id);
    for (final c in pts) {
      cellOwner[c.y * cols + c.x] = ai;
    }
  }

  int countUncovered() {
    var empty = 0;
    for (var i = 0; i < total; i++) {
      if (activeMask[i] && cellOwner[i] < 0) empty++;
    }
    return empty;
  }

  // Build mutable ray-blocking lists
  List<Set<int>> blockersOf = <Set<int>>[];
  List<List<int>> dependentsOf = <List<int>>[];
  var hasSelfCollision = false;

  void rebuildDeps() {
    final n = arrowCells.length;
    hasSelfCollision = false;
    blockersOf = List<Set<int>>.generate(n, (_) => <int>{});
    dependentsOf = List<List<int>>.generate(n, (_) => <int>[]);
    for (var ai = 0; ai < n; ai++) {
      final head = arrowCells[ai].last;
      final d = arrowDirs[ai];
      var x = head.x + d.dx;
      var y = head.y + d.dy;
      while (x >= 0 && x < cols && y >= 0 && y < rows) {
        final bi = cellOwner[y * cols + x];
        if (bi == ai) {
          hasSelfCollision = true;
        } else if (bi >= 0 && blockersOf[ai].add(bi)) {
          dependentsOf[bi].add(ai);
        }
        x += d.dx;
        y += d.dy;
      }
    }
  }

  // Returns true if `target` is already an ancestor (blocker*) of `start`,
  // meaning adding `start` as a blocker of `target` creates a cycle.
  bool reachesViaBlockers(int start, int target) {
    if (start == target) return true;
    final seen = <int>{start};
    final q = Queue<int>()..add(start);
    while (q.isNotEmpty) {
      final cur = q.removeFirst();
      for (final b in blockersOf[cur]) {
        if (b == target) return true;
        if (seen.add(b)) q.add(b);
      }
    }
    return false;
  }

  List<int> arrowsCrossingCell(int cx, int cy, {int ignoreArrow = -1}) {
    final hit = <int>[];
    for (var aj = 0; aj < arrowCells.length; aj++) {
      if (aj == ignoreArrow) continue;
      final head = arrowCells[aj].last;
      final d = arrowDirs[aj];
      // Fast collinear check along ray from head in direction d
      final dx = cx - head.x;
      final dy = cy - head.y;
      if (d.dx != 0) {
        if (dy == 0 && (dx * d.dx) > 0) hit.add(aj);
      } else {
        if (dx == 0 && (dy * d.dy) > 0) hit.add(aj);
      }
    }
    return hit;
  }

  bool isAllAcyclic() {
    if (hasSelfCollision) return false;
    final n = arrowCells.length;
    final rem = List<int>.generate(n, (i) => blockersOf[i].length);
    final q = Queue<int>();
    for (var i = 0; i < n; i++) {
      if (rem[i] == 0) q.add(i);
    }
    var cleared = 0;
    while (q.isNotEmpty) {
      final cur = q.removeFirst();
      cleared++;
      for (final dep in dependentsOf[cur]) {
        rem[dep]--;
        if (rem[dep] == 0) q.add(dep);
      }
    }
    return cleared == n;
  }

  rebuildDeps();
  var extraId = 1;
  var guard = 0;

  while (countUncovered() > 0 && guard < 80) {
    guard++;
    var madeProgress = false;

    // 1) Extend an orthogonal neighbor arrow's TAIL into an uncovered pocket.
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < cols; x++) {
        final uIdx = y * cols + x;
        if (!activeMask[uIdx] || cellOwner[uIdx] >= 0) continue;

        final adjTails = <int>[];
        for (final d in dirs) {
          final nx = x + d.dx;
          final ny = y + d.dy;
          if (nx < 0 || nx >= cols || ny < 0 || ny >= rows) continue;
          final owner = cellOwner[ny * cols + nx];
          if (owner < 0) continue;
          final tail = arrowCells[owner].first;
          if (tail.x == nx && tail.y == ny && !adjTails.contains(owner)) {
            adjTails.add(owner);
          }
        }
        if (adjTails.isEmpty) continue;

        final crossing = arrowsCrossingCell(x, y);
        for (final ai in adjTails) {
          // Verify `ai` doesn't reach any crossing arrow `aj` via blockersOf
          var cycle = false;
          for (final aj in crossing) {
            if (reachesViaBlockers(ai, aj)) {
              cycle = true;
              break;
            }
          }
          if (cycle) continue;

          // Prepend u to tail of arrow `ai`
          arrowCells[ai].insert(0, GridPoint(x, y));
          cellOwner[uIdx] = ai;
          for (final aj in crossing) {
            if (blockersOf[aj].add(ai)) {
              dependentsOf[ai].add(aj);
            }
          }
          madeProgress = true;
          break;
        }
      }
    }
    if (madeProgress) continue;

    // 2) Place a new >=2-cell arrow into remaining adjacent uncovered cells
    //    (preferring blocked starts so initial free ratio stays low!).
    final newCand =
        <({List<GridPoint> pts, ArrowDirection dir, bool blocked})>[];
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < cols; x++) {
        final hIdx = y * cols + x;
        if (!activeMask[hIdx] || cellOwner[hIdx] >= 0) continue;

        for (final d in dirs) {
          final nx = x - d.dx;
          final ny = y - d.dy;
          if (nx < 0 || nx >= cols || ny < 0 || ny >= rows) continue;
          final nIdx = ny * cols + nx;
          if (!activeMask[nIdx] || cellOwner[nIdx] >= 0) continue;

          // Collect existing blockers along forward ray from (x, y)
          final rayBlockers = <int>{};
          var rx = x + d.dx;
          var ry = y + d.dy;
          while (rx >= 0 && rx < cols && ry >= 0 && ry < rows) {
            final bi = cellOwner[ry * cols + rx];
            if (bi >= 0) rayBlockers.add(bi);
            rx += d.dx;
            ry += d.dy;
          }

          // Collect existing arrows crossing head or neck
          final crossHead = arrowsCrossingCell(x, y);
          final crossNeck = arrowsCrossingCell(nx, ny);
          final allCross = <int>{...crossHead, ...crossNeck};

          // Cycle occurs iff any crossing arrow `aj` reaches any `bk`?
          // Escape order: `bk -> N -> aj`. Cycle iff `aj ->* bk`!
          // (i.e. `bk` reaches `aj` via `blockersOf`!).
          var cycle = false;
          for (final bk in rayBlockers) {
            for (final aj in allCross) {
              if (reachesViaBlockers(bk, aj)) {
                cycle = true;
                break;
              }
            }
            if (cycle) break;
          }
          if (cycle) continue;

          // Greedily extend tail inside uncovered cells without blocking own ray or cycles
          final headToTail = <GridPoint>[GridPoint(x, y), GridPoint(nx, ny)];
          final localUsed = <int>{hIdx, nIdx};
          while (headToTail.length < 6) {
            final cur = headToTail.last;
            GridPoint? nextPt;
            for (final ed in dirs) {
              final tx = cur.x + ed.dx;
              final ty = cur.y + ed.dy;
              if (tx < 0 || tx >= cols || ty < 0 || ty >= rows) continue;
              final tIdx = ty * cols + tx;
              if (!activeMask[tIdx] ||
                  cellOwner[tIdx] >= 0 ||
                  localUsed.contains(tIdx)) {
                continue;
              }
              // Must not lie on own forward ray
              final onOwnRay = d.dx != 0
                  ? (ty == y && (tx - x) * d.dx > 0)
                  : (tx == x && (ty - y) * d.dy > 0);
              if (onOwnRay) continue;

              final crossT = arrowsCrossingCell(tx, ty);
              var cellCycle = false;
              for (final bk in rayBlockers) {
                for (final aj in crossT) {
                  if (reachesViaBlockers(bk, aj)) {
                    cellCycle = true;
                    break;
                  }
                }
                if (cellCycle) break;
              }
              if (!cellCycle) {
                nextPt = GridPoint(tx, ty);
                localUsed.add(tIdx);
                break;
              }
            }
            if (nextPt == null) break;
            headToTail.add(nextPt);
          }

          newCand.add((
            pts: headToTail.reversed.toList(),
            dir: d,
            blocked: rayBlockers.isNotEmpty,
          ));
        }
      }
    }

    if (newCand.isNotEmpty) {
      newCand.sort((a, b) {
        if (a.blocked != b.blocked) return a.blocked ? -1 : 1;
        return b.pts.length.compareTo(a.pts.length);
      });
      final pick = newCand.first;
      final newIdx = arrowCells.length;
      arrowCells.add(List<GridPoint>.from(pick.pts));
      arrowDirs.add(pick.dir);
      arrowIds.add('Z${level.levelNumber}_${extraId++}');
      for (final c in pick.pts) {
        cellOwner[c.y * cols + c.x] = newIdx;
      }
      rebuildDeps();
      madeProgress = true;
      continue;
    }

    // 3) Advance an adjacent arrow's HEAD into a single uncovered stub `u`
    for (var y = 0; y < rows && !madeProgress; y++) {
      for (var x = 0; x < cols && !madeProgress; x++) {
        final uIdx = y * cols + x;
        if (!activeMask[uIdx] || cellOwner[uIdx] >= 0) continue;

        for (final d in dirs) {
          final hx = x - d.dx;
          final hy = y - d.dy;
          if (hx < 0 || hx >= cols || hy < 0 || hy >= rows) continue;
          final ai = cellOwner[hy * cols + hx];
          if (ai < 0) continue;
          final oldHead = arrowCells[ai].last;
          if (oldHead.x != hx || oldHead.y != hy) continue;

          // Candidate: advance arrow `ai` head to (x, y) facing `d`
          final oldDir = arrowDirs[ai];
          arrowCells[ai].add(GridPoint(x, y));
          arrowDirs[ai] = d;
          cellOwner[uIdx] = ai;
          rebuildDeps();
          if (isAllAcyclic()) {
            madeProgress = true;
            break;
          }
          // Revert if cycle created
          arrowCells[ai].removeLast();
          arrowDirs[ai] = oldDir;
          cellOwner[uIdx] = -1;
          rebuildDeps();
        }
      }
    }
    if (madeProgress) continue;

    // 4) Steal-and-split from an adjacent length >= 3 arrow to absorb stub `u`
    for (var y = 0; y < rows && !madeProgress; y++) {
      for (var x = 0; x < cols && !madeProgress; x++) {
        final uIdx = y * cols + x;
        if (!activeMask[uIdx] || cellOwner[uIdx] >= 0) continue;
        final uPt = GridPoint(x, y);

        for (final d in dirs) {
          final nx = x + d.dx;
          final ny = y + d.dy;
          if (nx < 0 || nx >= cols || ny < 0 || ny >= rows) continue;
          final ai = cellOwner[ny * cols + nx];
          if (ai < 0) continue;
          final cells = arrowCells[ai];
          if (cells.length < 3) continue;

          // Find exact index `k` of (nx, ny) inside `cells`
          final k = cells.indexWhere((c) => c.x == nx && c.y == ny);
          if (k < 0) continue;

          // Option A: split at `k >= 2`: tailPart = [0..k-1], headPart = [u, k..end]
          if (k >= 2 && cells.length - k >= 1) {
            final tailSeg = cells.sublist(0, k);
            final tLast = tailSeg.last;
            final tPrev = tailSeg[tailSeg.length - 2];
            final tDir = _dirFromDelta(tLast.x - tPrev.x, tLast.y - tPrev.y);
            final newHeadSeg = <GridPoint>[uPt, ...cells.sublist(k)];

            final backup = List<GridPoint>.from(cells);
            arrowCells[ai] = newHeadSeg;
            cellOwner[uIdx] = ai;
            final newIdx = arrowCells.length;
            arrowCells.add(tailSeg);
            arrowDirs.add(tDir);
            arrowIds.add('Z${level.levelNumber}_${extraId++}');
            for (final c in tailSeg) {
              cellOwner[c.y * cols + c.x] = newIdx;
            }
            rebuildDeps();
            if (isAllAcyclic()) {
              madeProgress = true;
              break;
            }
            // Revert
            arrowCells.removeLast();
            arrowDirs.removeLast();
            arrowIds.removeLast();
            arrowCells[ai] = backup;
            for (final c in backup) {
              cellOwner[c.y * cols + c.x] = ai;
            }
            cellOwner[uIdx] = -1;
            rebuildDeps();
          }

          // Option B: split at `k <= len - 3`: tailPart = [0..k, u], headPart = [k+1..end]
          if (!madeProgress && k <= cells.length - 3) {
            final tailSeg = <GridPoint>[...cells.sublist(0, k + 1), uPt];
            final tDir = _dirFromDelta(uPt.x - nx, uPt.y - ny);
            final newHeadSeg = cells.sublist(k + 1);

            final backup = List<GridPoint>.from(cells);
            arrowCells[ai] = newHeadSeg;
            final newIdx = arrowCells.length;
            arrowCells.add(tailSeg);
            arrowDirs.add(tDir);
            arrowIds.add('Z${level.levelNumber}_${extraId++}');
            for (final c in tailSeg) {
              cellOwner[c.y * cols + c.x] = newIdx;
            }
            rebuildDeps();
            if (isAllAcyclic()) {
              madeProgress = true;
              break;
            }
            arrowCells.removeLast();
            arrowDirs.removeLast();
            arrowIds.removeLast();
            arrowCells[ai] = backup;
            for (final c in backup) {
              cellOwner[c.y * cols + c.x] = ai;
            }
            cellOwner[uIdx] = -1;
            rebuildDeps();
          }
        }
      }
    }

    if (!madeProgress) {
      break;
    }
  }

  // Tightening pass (preserving 0 gaps & acyclicity):
  // If initialFreeRatio exceeds maxFreeRatio, convert excess initially-free
  // arrows via inward flips or blocked-neighbor tail merges without creating
  // self-collisions or ray cycles!
  bool hasSelfRayHit(int ai, GridPoint head, ArrowDirection dir) {
    var rx = head.x + dir.dx;
    var ry = head.y + dir.dy;
    while (rx >= 0 && rx < cols && ry >= 0 && ry < rows) {
      if (cellOwner[ry * cols + rx] == ai) return true;
      rx += dir.dx;
      ry += dir.dy;
    }
    return false;
  }

  // Verify no existing arrow aims through its own body either
  if (countUncovered() == 0 && level.levelNumber > 3) {
    var reduceGuard = 0;
    while (arrowCells.length > 5 && reduceGuard < 48) {
      reduceGuard++;
      final n = arrowCells.length;
      final freeIndices = <int>[
        for (var i = 0; i < n; i++)
          if (blockersOf[i].isEmpty) i,
      ];
      if (freeIndices.length <= 1 || freeIndices.length / n <= maxFreeRatio) {
        break;
      }

      var reduced = false;

      // Strategy A: Flip an initially-free arrow so its old tail becomes head
      // pointing INTO an existing arrow (not self!), preserving 100% acyclicity.
      freeIndices.sort(
        (a, b) => arrowCells[a].length.compareTo(arrowCells[b].length),
      );
      for (final fi in freeIndices) {
        final cells = arrowCells[fi];
        if (cells.length < 2) continue;
        final rev = cells.reversed.toList();
        final newHead = rev.last;
        final newPrev = rev[rev.length - 2];
        final revDir = _dirFromDelta(
          newHead.x - newPrev.x,
          newHead.y - newPrev.y,
        );

        if (hasSelfRayHit(fi, newHead, revDir)) continue;
        // Must actually be blocked by >= 1 other arrow to reduce free count!
        var hitsOther = false;
        var rx = newHead.x + revDir.dx;
        var ry = newHead.y + revDir.dy;
        while (rx >= 0 && rx < cols && ry >= 0 && ry < rows) {
          final bi = cellOwner[ry * cols + rx];
          if (bi >= 0 && bi != fi) {
            hitsOther = true;
            break;
          }
          rx += revDir.dx;
          ry += revDir.dy;
        }
        if (!hitsOther) continue;

        final oldDir = arrowDirs[fi];
        arrowCells[fi] = rev;
        arrowDirs[fi] = revDir;
        rebuildDeps();
        if (isAllAcyclic()) {
          reduced = true;
          break;
        }
        arrowCells[fi] = cells;
        arrowDirs[fi] = oldDir;
        rebuildDeps();
      }
      if (reduced) continue;

      // Strategy B: Absorb all cells of a short initially-free arrow `fi` into
      // adjacent arrows' tails cleanly (preserving 0 gaps, reducing arrow count
      // and free count by 1!).
      for (final fi in freeIndices) {
        final fCells = List<GridPoint>.from(arrowCells[fi]);
        if (fCells.length > 14) continue;
        final savedCells = arrowCells
            .map((l) => List<GridPoint>.from(l))
            .toList();
        final savedDirs = List<ArrowDirection>.from(arrowDirs);
        final savedIds = List<String>.from(arrowIds);
        final savedOwner = Int32List.fromList(cellOwner);

        // Temporarily unclaim fi's cells
        for (final c in fCells) {
          cellOwner[c.y * cols + c.x] = -1;
        }
        final remaining = List<GridPoint>.from(fCells);
        var absorbOk = true;
        while (remaining.isNotEmpty) {
          var stepAbsorbed = false;
          for (var ri = 0; ri < remaining.length && !stepAbsorbed; ri++) {
            final pt = remaining[ri];
            for (final d in dirs) {
              final nx = pt.x + d.dx;
              final ny = pt.y + d.dy;
              if (nx < 0 || nx >= cols || ny < 0 || ny >= rows) continue;
              final targetAi = cellOwner[ny * cols + nx];
              if (targetAi < 0 || targetAi == fi) continue;
              final tTail = arrowCells[targetAi].first;
              if (tTail.x != nx || tTail.y != ny) continue;

              // Prepend `pt` onto `targetAi`'s tail & make sure `targetAi` stays acyclic + no self-ray-hit
              if (hasSelfRayHit(
                targetAi,
                arrowCells[targetAi].last,
                arrowDirs[targetAi],
              )) {
                continue;
              }
              final h = arrowCells[targetAi].last;
              final td = arrowDirs[targetAi];
              final onOwnRay = td.dx != 0
                  ? (pt.y == h.y && (pt.x - h.x) * td.dx > 0)
                  : (pt.x == h.x && (pt.y - h.y) * td.dy > 0);
              if (onOwnRay) continue;

              arrowCells[targetAi].insert(0, pt);
              cellOwner[pt.y * cols + pt.x] = targetAi;
              rebuildDeps();
              if (isAllAcyclic()) {
                remaining.removeAt(ri);
                stepAbsorbed = true;
                break;
              }
              arrowCells[targetAi].removeAt(0);
              cellOwner[pt.y * cols + pt.x] = -1;
              rebuildDeps();
            }
          }
          if (!stepAbsorbed) {
            absorbOk = false;
            break;
          }
        }

        if (absorbOk) {
          // Remove empty arrow `fi` and re-index owners cleanly
          arrowCells.removeAt(fi);
          arrowDirs.removeAt(fi);
          arrowIds.removeAt(fi);
          cellOwner.fillRange(0, total, -1);
          for (var ai = 0; ai < arrowCells.length; ai++) {
            for (final c in arrowCells[ai]) {
              cellOwner[c.y * cols + c.x] = ai;
            }
          }
          rebuildDeps();
          if (isAllAcyclic()) {
            reduced = true;
            break;
          }
        }

        // Restore if absorb couldn't finish cleanly
        for (var ai = 0; ai < savedCells.length; ai++) {
          if (ai < arrowCells.length) {
            arrowCells[ai] = savedCells[ai];
            arrowDirs[ai] = savedDirs[ai];
            arrowIds[ai] = savedIds[ai];
          } else {
            arrowCells.add(savedCells[ai]);
            arrowDirs.add(savedDirs[ai]);
            arrowIds.add(savedIds[ai]);
          }
        }
        arrowCells.length = savedCells.length;
        arrowDirs.length = savedDirs.length;
        arrowIds.length = savedIds.length;
        cellOwner.setAll(0, savedOwner);
        rebuildDeps();
      }
      if (reduced) continue;

      // Strategy C: Collinear split of any long BLOCKED arrow `bi` (`len >= 4`):
      // splits `[0..k-1]` facing straight into `[k..end]` (`k >= 2`, `len-k >= 2`),
      // increasing total arrows cleanly while adding 0 new free arrows!
      for (var bi = 0; bi < arrowCells.length && !reduced; bi++) {
        if (blockersOf[bi].isEmpty) continue;
        final cells = arrowCells[bi];
        if (cells.length < 4) continue;
        for (var k = 2; k <= cells.length - 2; k++) {
          final a = cells[k - 2];
          final b = cells[k - 1];
          final c = cells[k];
          final d1x = b.x - a.x;
          final d1y = b.y - a.y;
          final d2x = c.x - b.x;
          final d2y = c.y - b.y;
          if (d1x != d2x || d1y != d2y) continue;
          final tDir = _dirFromDelta(d1x, d1y);
          final tailSeg = cells.sublist(0, k);
          final headSeg = cells.sublist(k);

          final backup = List<GridPoint>.from(cells);
          arrowCells[bi] = headSeg;
          final newIdx = arrowCells.length;
          arrowCells.add(tailSeg);
          arrowDirs.add(tDir);
          arrowIds.add('S${level.levelNumber}_${extraId++}');
          for (final pt in tailSeg) {
            cellOwner[pt.y * cols + pt.x] = newIdx;
          }
          rebuildDeps();
          if (isAllAcyclic() && blockersOf[newIdx].isNotEmpty) {
            reduced = true;
            break;
          }
          arrowCells.removeLast();
          arrowDirs.removeLast();
          arrowIds.removeLast();
          arrowCells[bi] = backup;
          for (final pt in backup) {
            cellOwner[pt.y * cols + pt.x] = bi;
          }
          rebuildDeps();
        }
      }
      if (reduced) continue;

      // Strategy D: Targeted two-arrow coordinated flip for 2-cycles:
      // flip an initially-free arrow `fi` and one of its new blockers/dependents.
      for (final fi in freeIndices.take(4)) {
        final fCells = arrowCells[fi];
        if (fCells.length < 2) continue;
        final fRev = fCells.reversed.toList();
        final fRevDir = _dirFromDelta(
          fRev.last.x - fRev[fRev.length - 2].x,
          fRev.last.y - fRev[fRev.length - 2].y,
        );
        if (hasSelfRayHit(fi, fRev.last, fRevDir)) continue;

        final oldFDir = arrowDirs[fi];
        arrowCells[fi] = fRev;
        arrowDirs[fi] = fRevDir;
        rebuildDeps();

        if (blockersOf[fi].isNotEmpty) {
          final peers = <int>{...blockersOf[fi], ...dependentsOf[fi]};
          for (final bi in peers) {
            if (bi == fi) continue;
            final bCells = arrowCells[bi];
            if (bCells.length < 2) continue;
            final bRev = bCells.reversed.toList();
            final bRevDir = _dirFromDelta(
              bRev.last.x - bRev[bRev.length - 2].x,
              bRev.last.y - bRev[bRev.length - 2].y,
            );
            if (hasSelfRayHit(bi, bRev.last, bRevDir)) continue;
            final oldBDir = arrowDirs[bi];
            arrowCells[bi] = bRev;
            arrowDirs[bi] = bRevDir;
            rebuildDeps();
            var newFree = 0;
            for (var k = 0; k < arrowCells.length; k++) {
              if (blockersOf[k].isEmpty) newFree++;
            }
            if (isAllAcyclic() && newFree < freeIndices.length) {
              reduced = true;
              break;
            }
            arrowCells[bi] = bCells;
            arrowDirs[bi] = oldBDir;
            rebuildDeps();
          }
        }
        if (reduced) break;
        arrowCells[fi] = fCells;
        arrowDirs[fi] = oldFDir;
        rebuildDeps();
      }
      if (!reduced) break;
    }
  }

  final outArrows = <ArrowPiece>[];
  for (var ai = 0; ai < arrowCells.length; ai++) {
    outArrows.add(
      ArrowPiece(
        id: arrowIds[ai],
        waypoints: _compressWaypoints(arrowCells[ai]),
        direction: arrowDirs[ai],
      ),
    );
  }

  return ArrowLevel(
    levelNumber: level.levelNumber,
    cols: cols,
    rows: rows,
    arrows: outArrows,
    coinReward: level.coinReward,
    baseScore: level.baseScore,
    mask: level.mask,
  );
}

ArrowDirection _dirFromDelta(int dx, int dy) {
  if (dx > 0) return ArrowDirection.right;
  if (dx < 0) return ArrowDirection.left;
  if (dy > 0) return ArrowDirection.down;
  return ArrowDirection.up;
}

/// Guaranteed 100%-coverage fallback built from our verified minimum-length-2
/// spanning tree decomposition oriented outward without cycles.
ArrowLevel _guaranteedZeroGapMaskFallback({
  required int levelNumber,
  required int cols,
  required int rows,
  required BoardMask mask,
  required List<bool>? maskList,
  required int reward,
  required int baseScore,
  required int seed,
}) {
  final cover = ShapeDslRasterizer.findMin2PathCover(mask.active, cols, rows);
  if (cover != null && cover.isNotEmpty) {
    final rng = math.Random(seed ^ 0x9E3779B9);
    // For each path `p`, two candidate orientations: forward (tail->head=p.last)
    // and reversed (tail->head=p.first).
    final ptsList = cover
        .map((p) => p.map((i) => GridPoint(i % cols, i ~/ cols)).toList())
        .toList();
    final total = cols * rows;
    final owner = Int32List(total)..fillRange(0, total, -1);
    for (var ai = 0; ai < ptsList.length; ai++) {
      for (final c in ptsList[ai]) {
        owner[c.y * cols + c.x] = ai;
      }
    }

    final dirsList = <ArrowDirection>[];
    for (final pts in ptsList) {
      final a = pts[pts.length - 2];
      final b = pts.last;
      dirsList.add(_dirFromDelta(b.x - a.x, b.y - a.y));
    }

    // Orient paths whose heads point closer to edge first, then run cycle-breaking flips.
    for (var ai = 0; ai < ptsList.length; ai++) {
      final pts = ptsList[ai];
      final dFwd = _dirFromDelta(
        pts.last.x - pts[pts.length - 2].x,
        pts.last.y - pts[pts.length - 2].y,
      );
      final dRev = _dirFromDelta(pts[0].x - pts[1].x, pts[0].y - pts[1].y);
      int rayHits(GridPoint h, ArrowDirection d) {
        var c = 0;
        var rx = h.x + d.dx;
        var ry = h.y + d.dy;
        while (rx >= 0 && rx < cols && ry >= 0 && ry < rows) {
          if (owner[ry * cols + rx] >= 0) c++;
          rx += d.dx;
          ry += d.dy;
        }
        return c;
      }

      if (rayHits(pts.first, dRev) < rayHits(pts.last, dFwd)) {
        ptsList[ai] = pts.reversed.toList();
        dirsList[ai] = dRev;
      } else {
        dirsList[ai] = dFwd;
      }
    }

    // Break any cycle via stochastic flips of cycle participants.
    for (var step = 0; step < 300; step++) {
      final n = ptsList.length;
      final blockers = List<Set<int>>.generate(n, (_) => <int>{});
      for (var ai = 0; ai < n; ai++) {
        final h = ptsList[ai].last;
        final d = dirsList[ai];
        var rx = h.x + d.dx;
        var ry = h.y + d.dy;
        while (rx >= 0 && rx < cols && ry >= 0 && ry < rows) {
          final bi = owner[ry * cols + rx];
          if (bi >= 0 && bi != ai) blockers[ai].add(bi);
          rx += d.dx;
          ry += d.dy;
        }
      }
      final removed = List<bool>.filled(n, false);
      var count = n;
      while (true) {
        var progressed = false;
        for (var i = 0; i < n; i++) {
          if (removed[i]) continue;
          if (blockers[i].every((b) => removed[b])) {
            removed[i] = true;
            count--;
            progressed = true;
          }
        }
        if (!progressed) break;
      }
      if (count == 0) {
        // Acyclic valid 100%-cover!
        return ArrowLevel(
          levelNumber: levelNumber,
          cols: cols,
          rows: rows,
          arrows: [
            for (var ai = 0; ai < n; ai++)
              ArrowPiece(
                id: 'C${levelNumber}_${ai + 1}',
                waypoints: _compressWaypoints(ptsList[ai]),
                direction: dirsList[ai],
              ),
          ],
          coinReward: reward,
          baseScore: baseScore,
          mask: maskList,
        );
      }
      final stuck = <int>[
        for (var i = 0; i < n; i++)
          if (!removed[i]) i,
      ];
      final flipIdx = stuck[rng.nextInt(stuck.length)];
      ptsList[flipIdx] = ptsList[flipIdx].reversed.toList();
      final p = ptsList[flipIdx];
      dirsList[flipIdx] = _dirFromDelta(
        p.last.x - p[p.length - 2].x,
        p.last.y - p[p.length - 2].y,
      );
    }
  }

  // Last-resort onion peel across full rectangle fallback
  final arrows = <ArrowPiece>[];
  var id = 1;
  final leftHalf = cols ~/ 2;
  for (var y = 0; y < rows; y++) {
    arrows.add(
      ArrowPiece(
        id: 'F${id++}',
        waypoints: [GridPoint(leftHalf, y), GridPoint(0, y)],
        direction: ArrowDirection.left,
      ),
    );
    arrows.add(
      ArrowPiece(
        id: 'F${id++}',
        waypoints: [GridPoint(leftHalf + 1, y), GridPoint(cols - 1, y)],
        direction: ArrowDirection.right,
      ),
    );
  }
  return ArrowLevel(
    levelNumber: levelNumber,
    cols: cols,
    rows: rows,
    arrows: arrows,
    coinReward: reward,
    baseScore: baseScore,
    mask: null,
  );
}

LevelAnalysis _analyzeLevel(ArrowLevel level) {
  final cols = level.cols;
  final rows = level.rows;
  final total = cols * rows;
  final cellOwner = Int32List(total)..fillRange(0, total, -1);

  var hasOverlapOrOob = false;
  var minSegLen = level.arrows.isEmpty ? 0 : 9999;
  var coveredDots = 0;
  var totalTurns = 0;

  for (var ai = 0; ai < level.arrows.length; ai++) {
    final a = level.arrows[ai];
    if (a.occupiedCells.length < minSegLen) {
      minSegLen = a.occupiedCells.length;
    }
    if (a.waypoints.length > 2) {
      totalTurns += a.waypoints.length - 2;
    }
    for (final c in a.occupiedCells) {
      if (c.x < 0 ||
          c.x >= cols ||
          c.y < 0 ||
          c.y >= rows ||
          !level.isCellActive(c.x, c.y)) {
        hasOverlapOrOob = true;
        continue;
      }
      final idx = c.y * cols + c.x;
      if (cellOwner[idx] != -1) {
        hasOverlapOrOob = true;
      } else {
        cellOwner[idx] = ai;
        coveredDots++;
      }
    }
  }

  var maskOk = true;
  final activeDots = level.activeDotCount;
  if (activeDots == 0) {
    maskOk = false;
  } else {
    var firstIdx = -1;
    for (var y = 0; y < rows && maskOk; y++) {
      for (var x = 0; x < cols; x++) {
        if (!level.isCellActive(x, y)) continue;
        if (firstIdx < 0) firstIdx = y * cols + x;
        var deg = 0;
        if (level.isCellActive(x - 1, y)) deg++;
        if (level.isCellActive(x + 1, y)) deg++;
        if (level.isCellActive(x, y - 1)) deg++;
        if (level.isCellActive(x, y + 1)) deg++;
        if (deg == 0) {
          maskOk = false;
          break;
        }
      }
    }
    if (maskOk && firstIdx >= 0) {
      final visited = Uint8List(total);
      final queue = Queue<int>()..add(firstIdx);
      visited[firstIdx] = 1;
      var reach = 0;
      const dx = [1, -1, 0, 0];
      const dy = [0, 0, 1, -1];
      while (queue.isNotEmpty) {
        final cur = queue.removeFirst();
        reach++;
        final cx = cur % cols;
        final cy = cur ~/ cols;
        for (var k = 0; k < 4; k++) {
          final nx = cx + dx[k];
          final ny = cy + dy[k];
          if (!level.isCellActive(nx, ny)) continue;
          final ni = ny * cols + nx;
          if (visited[ni] == 0) {
            visited[ni] = 1;
            queue.add(ni);
          }
        }
      }
      if (reach != activeDots) maskOk = false;
    }
  }

  final numArrows = level.arrows.length;
  final removed = Uint8List(numArrows);
  final order = <int>[];
  final blockersOf = List<List<int>>.generate(numArrows, (_) => <int>[]);
  final dependentsOf = List<List<int>>.generate(numArrows, (_) => <int>[]);

  for (var ai = 0; ai < numArrows; ai++) {
    final a = level.arrows[ai];
    final seenBlockers = <int>{};
    var x = a.head.x + a.direction.dx;
    var y = a.head.y + a.direction.dy;
    while (x >= 0 && x < cols && y >= 0 && y < rows) {
      final bi = cellOwner[y * cols + x];
      if (bi == ai) {
        hasOverlapOrOob = true;
      } else if (bi >= 0 && seenBlockers.add(bi)) {
        blockersOf[ai].add(bi);
        dependentsOf[bi].add(ai);
      }
      x += a.direction.dx;
      y += a.direction.dy;
    }
  }

  var remainingCount = numArrows;
  var initialFreeCount = 0;
  var waves = 0;

  while (remainingCount > 0) {
    final wave = <int>[];
    for (var ai = 0; ai < numArrows; ai++) {
      if (removed[ai] != 0) continue;
      var blocked = false;
      for (final bi in blockersOf[ai]) {
        if (removed[bi] == 0) {
          blocked = true;
          break;
        }
      }
      if (!blocked) wave.add(ai);
    }

    if (wave.isEmpty) {
      return LevelAnalysis(
        solvable: false,
        activeDotCount: activeDots,
        coveredDotCount: coveredDots,
        coverageRatio: activeDots == 0 ? 0.0 : coveredDots / activeDots,
        initialFreeCount: initialFreeCount,
        initialFreeRatio: numArrows == 0 ? 1.0 : initialFreeCount / numArrows,
        peelWaves: waves,
        longestDependencyChain: 0,
        averageTurns: numArrows == 0 ? 0.0 : totalTurns / numArrows,
        averageFreeChoicesPerStep: 0.0,
        trapArrowCount: 0,
        minSegmentLength: minSegLen,
        hasOverlapsOrOutOfBounds: hasOverlapOrOob,
        maskConnectedAndReachable: maskOk,
        difficultyScore: 0.0,
      );
    }

    if (waves == 0) initialFreeCount = wave.length;
    for (final ai in wave) {
      removed[ai] = 1;
      order.add(ai);
      remainingCount--;
    }
    waves++;
  }

  // Step-by-step decision tightness (average free choices available per step)
  final remBlockers = List<int>.generate(
    numArrows,
    (i) => blockersOf[i].length,
  );
  final freeQueue = <int>[
    for (var i = 0; i < numArrows; i++)
      if (remBlockers[i] == 0) i,
  ];
  var cursor = 0;
  var sumChoices = 0;
  while (cursor < freeQueue.length) {
    final availableNow = freeQueue.length - cursor;
    sumChoices += availableNow;
    final picked = freeQueue[cursor++];
    for (final dep in dependentsOf[picked]) {
      remBlockers[dep]--;
      if (remBlockers[dep] == 0) freeQueue.add(dep);
    }
  }
  final avgChoicesPerStep = numArrows == 0 ? 0.0 : sumChoices / numArrows;

  final depth = Int32List(numArrows);
  var maxChain = 0;
  var trapCount = 0;
  for (final ai in order) {
    var bestPrev = 0;
    for (final bi in blockersOf[ai]) {
      if (depth[bi] > bestPrev) bestPrev = depth[bi];
    }
    final d = bestPrev + 1;
    depth[ai] = d;
    if (d > maxChain) maxChain = d;
    // Trap arrow: looks almost clear (only 1 direct blocker), yet nested >= 3 waves deep
    if (blockersOf[ai].length == 1 && d >= 3) {
      trapCount++;
    }
  }

  final avgTurns = numArrows == 0 ? 0.0 : totalTurns / numArrows;
  final freeRatio = numArrows == 0 ? 0.0 : initialFreeCount / numArrows;
  final covRatio = activeDots == 0 ? 0.0 : coveredDots / activeDots;
  final choiceTightness = (12.0 / math.max(1.0, avgChoicesPerStep)).clamp(
    0.5,
    12.0,
  );
  final diffScore =
      activeDots * 0.90 +
      numArrows * 1.10 +
      maxChain * 22.0 +
      waves * 18.0 +
      avgTurns * 20.0 +
      trapCount * 3.5 +
      choiceTightness * 6.0 +
      (1.0 - freeRatio) * 140.0;

  return LevelAnalysis(
    solvable: true,
    activeDotCount: activeDots,
    coveredDotCount: coveredDots,
    coverageRatio: covRatio,
    initialFreeCount: initialFreeCount,
    initialFreeRatio: freeRatio,
    peelWaves: waves,
    longestDependencyChain: maxChain,
    averageTurns: avgTurns,
    averageFreeChoicesPerStep: avgChoicesPerStep,
    trapArrowCount: trapCount,
    minSegmentLength: minSegLen,
    hasOverlapsOrOutOfBounds: hasOverlapOrOob,
    maskConnectedAndReachable: maskOk,
    difficultyScore: diffScore,
  );
}

List<GridPoint> _compressWaypoints(List<GridPoint> path) {
  if (path.length <= 2) return path;
  final out = <GridPoint>[path.first];
  for (var i = 1; i < path.length - 1; i++) {
    final a = out.last;
    final b = path[i];
    final c = path[i + 1];
    if ((b.x - a.x, b.y - a.y) != (c.x - b.x, c.y - b.y)) {
      out.add(b);
    }
  }
  out.add(path.last);
  return out;
}
