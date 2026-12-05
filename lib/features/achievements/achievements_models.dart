import 'dart:math' as math;

import '../game/data/world_catalog.dart';

/// Central UI display constant so the feature can be renamed cleanly in one place.
const String kAchievementsDisplayName = 'ACHIEVEMENTS';

/// Bitmask helpers for per-world star milestone chests (20★, 40★, 60★) stored
/// in a single 52-character string (`'0'..'7'`, 3 bits per world).
abstract final class WorldMilestones {
  static const List<int> thresholds = <int>[40, 80, 120];

  static ({int coins, int gems, int keys}) rewardFor(
    int categoryIndex,
    int starThreshold,
  ) {
    final c = categoryIndex.clamp(1, CategoryCatalog.totalCategories);
    return switch (starThreshold) {
      40 => (coins: 120 + c * 6, gems: 4 + (c ~/ 5), keys: 0),
      80 => (coins: 200 + c * 8, gems: 10 + (c ~/ 3), keys: 0),
      120 => (coins: 360 + c * 10, gems: 20 + (c ~/ 2), keys: 1),
      _ => (coins: 100, gems: 0, keys: 0),
    };
  }

  static int _bitForThreshold(int threshold) => switch (threshold) {
    40 => 1,
    80 => 2,
    120 => 4,
    _ => 0,
  };

  static bool isClaimed(String packed, int categoryIndex, int threshold) {
    final idx = categoryIndex - 1;
    if (idx < 0 || idx >= packed.length) return false;
    final mask = int.tryParse(packed[idx]) ?? 0;
    return (mask & _bitForThreshold(threshold)) != 0;
  }

  static String markClaimed(String packed, int categoryIndex, int threshold) {
    final idx = categoryIndex - 1;
    if (idx < 0 || idx >= CategoryCatalog.totalCategories) return packed;
    final chars = packed.split('');
    while (chars.length < CategoryCatalog.totalCategories) {
      chars.add('0');
    }
    final cur = int.tryParse(chars[idx]) ?? 0;
    chars[idx] = '${cur | _bitForThreshold(threshold)}';
    return chars.join();
  }
}

enum DailyAchievementKind {
  clearLevels,
  flawlessWin,
  collectKey,
  noHintWins,
  claimDailyReward,
  winDailyPuzzle,
  earnStars,
  finishPuzzles,
}

class DailyAchievementSlot {
  const DailyAchievementSlot({
    required this.kind,
    required this.target,
    required this.progress,
    required this.coinReward,
    required this.claimed,
  });

  final DailyAchievementKind kind;
  final int target;
  final int progress;
  final int coinReward;
  final bool claimed;

  bool get isCompleted => progress >= target;
  bool get isClaimable => isCompleted && !claimed;

  DailyAchievementSlot copyWith({int? progress, bool? claimed}) {
    return DailyAchievementSlot(
      kind: kind,
      target: target,
      progress: progress ?? this.progress,
      coinReward: coinReward,
      claimed: claimed ?? this.claimed,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'k': kind.name,
    't': target,
    'p': progress,
    'r': coinReward,
    'c': claimed,
  };

  static DailyAchievementSlot? tryFromJson(Map<String, dynamic> json) {
    try {
      final rawKind = json['k'] as String;
      final normalized = rawKind == 'spendOrPlayGames'
          ? 'finishPuzzles'
          : rawKind;
      final kind = DailyAchievementKind.values.firstWhere(
        (e) => e.name == normalized,
      );
      return DailyAchievementSlot(
        kind: kind,
        target: (json['t'] as num).toInt(),
        progress: (json['p'] as num).toInt(),
        coinReward: (json['r'] as num).toInt(),
        claimed: json['c'] as bool? ?? false,
      );
    } catch (_) {
      return null;
    }
  }
}

class DailyAchievementsState {
  const DailyAchievementsState({
    required this.dateKey,
    required this.slots,
    required this.bonusClaimed,
  });

  static const int bonusChestCoins = 80;
  static const int bonusChestGems = 5;

  final String dateKey;
  final List<DailyAchievementSlot> slots;
  final bool bonusClaimed;

  bool get allCompleted =>
      slots.length == 3 && slots.every((s) => s.isCompleted);

  bool get allClaimed => slots.length == 3 && slots.every((s) => s.claimed);

  bool get canClaimBonusChest => allCompleted && !bonusClaimed;

  bool get hasAnyClaimable =>
      slots.any((s) => s.isClaimable) || canClaimBonusChest;

  DailyAchievementsState copyWith({
    List<DailyAchievementSlot>? slots,
    bool? bonusClaimed,
  }) {
    return DailyAchievementsState(
      dateKey: dateKey,
      slots: slots ?? this.slots,
      bonusClaimed: bonusClaimed ?? this.bonusClaimed,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'd': dateKey,
    's': slots.map((e) => e.toJson()).toList(growable: false),
    'b': bonusClaimed,
  };

  static Duration timeUntilMidnightReset([DateTime? now]) {
    final cur = now ?? DateTime.now();
    final tomorrow = DateTime(cur.year, cur.month, cur.day + 1);
    return tomorrow.difference(cur);
  }

  /// Every possible daily goal (3 are picked per day).
  static const List<DailyAchievementSlot> dailyPool = <DailyAchievementSlot>[
    DailyAchievementSlot(
      kind: DailyAchievementKind.clearLevels,
      target: 6,
      progress: 0,
      coinReward: 70,
      claimed: false,
    ),
    DailyAchievementSlot(
      kind: DailyAchievementKind.flawlessWin,
      target: 3,
      progress: 0,
      coinReward: 60,
      claimed: false,
    ),
    DailyAchievementSlot(
      kind: DailyAchievementKind.collectKey,
      target: 2,
      progress: 0,
      coinReward: 60,
      claimed: false,
    ),
    DailyAchievementSlot(
      kind: DailyAchievementKind.noHintWins,
      target: 5,
      progress: 0,
      coinReward: 70,
      claimed: false,
    ),
    DailyAchievementSlot(
      kind: DailyAchievementKind.claimDailyReward,
      target: 1,
      progress: 0,
      coinReward: 30,
      claimed: false,
    ),
    DailyAchievementSlot(
      kind: DailyAchievementKind.winDailyPuzzle,
      target: 1,
      progress: 0,
      coinReward: 60,
      claimed: false,
    ),
    DailyAchievementSlot(
      kind: DailyAchievementKind.earnStars,
      target: 15,
      progress: 0,
      coinReward: 75,
      claimed: false,
    ),
    DailyAchievementSlot(
      kind: DailyAchievementKind.finishPuzzles,
      target: 8,
      progress: 0,
      coinReward: 70,
      claimed: false,
    ),
  ];

  factory DailyAchievementsState.forDate(String dateKey) {
    final hash = dateKey.codeUnits.fold<int>(2166136261, (h, c) {
      var x = h ^ c;
      x = (x * 16777619) & 0x7fffffff;
      return x;
    });
    final rng = math.Random(hash);
    const pool = dailyPool;

    final indices = List<int>.generate(pool.length, (i) => i);
    for (var i = indices.length - 1; i > 0; i--) {
      final j = rng.nextInt(i + 1);
      final tmp = indices[i];
      indices[i] = indices[j];
      indices[j] = tmp;
    }

    return DailyAchievementsState(
      dateKey: dateKey,
      slots: <DailyAchievementSlot>[
        pool[indices[0]],
        pool[indices[1]],
        pool[indices[2]],
      ],
      bonusClaimed: false,
    );
  }

  static DailyAchievementsState resolveForDate(
    Map<String, dynamic>? json,
    String todayKey,
  ) {
    if (json == null) return DailyAchievementsState.forDate(todayKey);
    try {
      final storedDate = json['d'] as String?;
      if (storedDate != todayKey) {
        return DailyAchievementsState.forDate(todayKey);
      }
      final rawList = json['s'] as List<dynamic>? ?? const <dynamic>[];
      final parsed = rawList
          .map(
            (e) => DailyAchievementSlot.tryFromJson(e as Map<String, dynamic>),
          )
          .whereType<DailyAchievementSlot>()
          .toList(growable: false);
      if (parsed.length != 3) {
        return DailyAchievementsState.forDate(todayKey);
      }
      return DailyAchievementsState(
        dateKey: storedDate!,
        slots: [
          for (final slot in parsed)
            () {
              final def = dailyPool.where((d) => d.kind == slot.kind);
              if (def.isEmpty || slot.claimed) return slot;
              return DailyAchievementSlot(
                kind: slot.kind,
                target: def.first.target,
                progress: slot.progress,
                coinReward: def.first.coinReward,
                claimed: slot.claimed,
              );
            }(),
        ],
        bonusClaimed: json['b'] as bool? ?? false,
      );
    } catch (_) {
      return DailyAchievementsState.forDate(todayKey);
    }
  }
}

enum WeeklyAchievementKind {
  clearLevels,
  flawlessWins,
  collectKeys,
  finishPrizeRounds,
  claimDailyRewards,
  earnStars,
  winDailyPuzzles,
  noHintWins,
}

class WeeklyAchievementSlot {
  const WeeklyAchievementSlot({
    required this.kind,
    required this.target,
    required this.progress,
    required this.coinReward,
    required this.gemReward,
    required this.claimed,
  });

  final WeeklyAchievementKind kind;
  final int target;
  final int progress;
  final int coinReward;
  final int gemReward;
  final bool claimed;

  bool get isCompleted => progress >= target;
  bool get isClaimable => isCompleted && !claimed;

  WeeklyAchievementSlot copyWith({int? progress, bool? claimed}) {
    return WeeklyAchievementSlot(
      kind: kind,
      target: target,
      progress: progress ?? this.progress,
      coinReward: coinReward,
      gemReward: gemReward,
      claimed: claimed ?? this.claimed,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'k': kind.name,
    't': target,
    'p': progress,
    'c': coinReward,
    'g': gemReward,
    'd': claimed,
  };

  static WeeklyAchievementSlot? tryFromJson(Map<String, dynamic> json) {
    try {
      final kindName = json['k'] as String;
      final kind = WeeklyAchievementKind.values.firstWhere(
        (e) => e.name == kindName,
      );
      return WeeklyAchievementSlot(
        kind: kind,
        target: (json['t'] as num).toInt(),
        progress: (json['p'] as num).toInt(),
        coinReward: (json['c'] as num?)?.toInt() ?? 0,
        gemReward: (json['g'] as num?)?.toInt() ?? 0,
        claimed: json['d'] as bool? ?? false,
      );
    } catch (_) {
      return null;
    }
  }
}

class WeeklyAchievementsState {
  const WeeklyAchievementsState({
    required this.weekKey,
    required this.slots,
    required this.bonusClaimed,
  });

  static const int bonusChestGems = 25;

  final String weekKey;
  final List<WeeklyAchievementSlot> slots;
  final bool bonusClaimed;

  bool get allCompleted =>
      slots.length == 5 && slots.every((s) => s.isCompleted);

  bool get canClaimBonusChest => allCompleted && !bonusClaimed;

  bool get hasAnyClaimable =>
      slots.any((s) => s.isClaimable) || canClaimBonusChest;

  WeeklyAchievementsState copyWith({
    List<WeeklyAchievementSlot>? slots,
    bool? bonusClaimed,
  }) {
    return WeeklyAchievementsState(
      weekKey: weekKey,
      slots: slots ?? this.slots,
      bonusClaimed: bonusClaimed ?? this.bonusClaimed,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'w': weekKey,
    's': slots.map((e) => e.toJson()).toList(growable: false),
    'b': bonusClaimed,
  };

  /// Monday 00:00 local date key (`YYYY-MM-DD`) anchoring the weekly cycle.
  static String weekKeyFor([DateTime? dt]) {
    final d = dt ?? DateTime.now();
    final monday = DateTime(
      d.year,
      d.month,
      d.day,
    ).subtract(Duration(days: d.weekday - 1));
    return '${monday.year.toString().padLeft(4, '0')}-'
        '${monday.month.toString().padLeft(2, '0')}-'
        '${monday.day.toString().padLeft(2, '0')}';
  }

  static Duration timeUntilNextMondayReset([DateTime? now]) {
    final cur = now ?? DateTime.now();
    final thisMonday = DateTime(
      cur.year,
      cur.month,
      cur.day,
    ).subtract(Duration(days: cur.weekday - 1));
    final nextMonday = thisMonday.add(const Duration(days: 7));
    return nextMonday.difference(cur);
  }

  /// Every possible weekly goal (5 are picked per week).
  static const List<WeeklyAchievementSlot> weeklyPool = <WeeklyAchievementSlot>[
    WeeklyAchievementSlot(
      kind: WeeklyAchievementKind.clearLevels,
      target: 50,
      progress: 0,
      coinReward: 260,
      gemReward: 0,
      claimed: false,
    ),
    WeeklyAchievementSlot(
      kind: WeeklyAchievementKind.flawlessWins,
      target: 15,
      progress: 0,
      coinReward: 220,
      gemReward: 0,
      claimed: false,
    ),
    WeeklyAchievementSlot(
      kind: WeeklyAchievementKind.collectKeys,
      target: 10,
      progress: 0,
      coinReward: 0,
      gemReward: 12,
      claimed: false,
    ),
    WeeklyAchievementSlot(
      kind: WeeklyAchievementKind.finishPrizeRounds,
      target: 2,
      progress: 0,
      coinReward: 200,
      gemReward: 0,
      claimed: false,
    ),
    WeeklyAchievementSlot(
      kind: WeeklyAchievementKind.claimDailyRewards,
      target: 6,
      progress: 0,
      coinReward: 180,
      gemReward: 0,
      claimed: false,
    ),
    WeeklyAchievementSlot(
      kind: WeeklyAchievementKind.earnStars,
      target: 100,
      progress: 0,
      coinReward: 240,
      gemReward: 0,
      claimed: false,
    ),
    WeeklyAchievementSlot(
      kind: WeeklyAchievementKind.winDailyPuzzles,
      target: 5,
      progress: 0,
      coinReward: 0,
      gemReward: 15,
      claimed: false,
    ),
    WeeklyAchievementSlot(
      kind: WeeklyAchievementKind.noHintWins,
      target: 25,
      progress: 0,
      coinReward: 220,
      gemReward: 0,
      claimed: false,
    ),
  ];

  factory WeeklyAchievementsState.forWeek(String weekKey) {
    final hash = weekKey.codeUnits.fold<int>(2166136261, (h, c) {
      var x = h ^ c;
      x = (x * 16777619) & 0x7fffffff;
      return x;
    });
    final rng = math.Random(hash);

    const pool = weeklyPool;

    final indices = List<int>.generate(pool.length, (i) => i);
    for (var i = indices.length - 1; i > 0; i--) {
      final j = rng.nextInt(i + 1);
      final tmp = indices[i];
      indices[i] = indices[j];
      indices[j] = tmp;
    }

    return WeeklyAchievementsState(
      weekKey: weekKey,
      slots: List<WeeklyAchievementSlot>.generate(
        5,
        (i) => pool[indices[i]],
        growable: false,
      ),
      bonusClaimed: false,
    );
  }

  static WeeklyAchievementsState resolveForWeek(
    Map<String, dynamic>? json,
    String currentWeekKey,
  ) {
    if (json == null) return WeeklyAchievementsState.forWeek(currentWeekKey);
    try {
      final stored = json['w'] as String?;
      if (stored != currentWeekKey) {
        return WeeklyAchievementsState.forWeek(currentWeekKey);
      }
      final rawList = json['s'] as List<dynamic>? ?? const <dynamic>[];
      final parsed = rawList
          .map(
            (e) => WeeklyAchievementSlot.tryFromJson(e as Map<String, dynamic>),
          )
          .whereType<WeeklyAchievementSlot>()
          .toList(growable: false);
      if (parsed.length != 5) {
        return WeeklyAchievementsState.forWeek(currentWeekKey);
      }
      return WeeklyAchievementsState(
        weekKey: stored!,
        slots: [
          for (final slot in parsed)
            () {
              final def = weeklyPool.where((d) => d.kind == slot.kind);
              if (def.isEmpty || slot.claimed) return slot;
              return WeeklyAchievementSlot(
                kind: slot.kind,
                target: def.first.target,
                progress: slot.progress,
                coinReward: def.first.coinReward,
                gemReward: def.first.gemReward,
                claimed: slot.claimed,
              );
            }(),
        ],
        bonusClaimed: json['b'] as bool? ?? false,
      );
    } catch (_) {
      return WeeklyAchievementsState.forWeek(currentWeekKey);
    }
  }
}

class AchievementDef {
  const AchievementDef({
    required this.id,
    required this.index,
    required this.target,
    required this.rewardCoins,
    required this.rewardGems,
    required this.defaultTitle,
    required this.defaultDesc,
  });

  final String id;
  final int index;
  final int target;
  final int rewardCoins;
  final int rewardGems;
  final String defaultTitle;
  final String defaultDesc;
}

abstract final class AchievementCatalog {
  static const List<AchievementDef> all = <AchievementDef>[
    AchievementDef(
      id: 'first_win',
      index: 0,
      target: 1,
      rewardCoins: 30,
      rewardGems: 0,
      defaultTitle: 'First Escape',
      defaultDesc: 'Clear your first level.',
    ),
    AchievementDef(
      id: 'wins_10',
      index: 1,
      target: 10,
      rewardCoins: 75,
      rewardGems: 0,
      defaultTitle: 'Getting Warmed Up',
      defaultDesc: 'Clear 10 campaign levels.',
    ),
    AchievementDef(
      id: 'wins_100',
      index: 2,
      target: 100,
      rewardCoins: 200,
      rewardGems: 5,
      defaultTitle: 'Century Solver',
      defaultDesc: 'Clear 100 campaign levels.',
    ),
    AchievementDef(
      id: 'wins_500',
      index: 3,
      target: 500,
      rewardCoins: 500,
      rewardGems: 15,
      defaultTitle: 'Master Navigator',
      defaultDesc: 'Clear 500 campaign levels.',
    ),
    AchievementDef(
      id: 'wins_1000',
      index: 4,
      target: 1000,
      rewardCoins: 1000,
      rewardGems: 30,
      defaultTitle: 'Legend of the Grid',
      defaultDesc: 'Clear 1,000 campaign levels.',
    ),
    AchievementDef(
      id: 'streak_3star_3',
      index: 5,
      target: 3,
      rewardCoins: 60,
      rewardGems: 0,
      defaultTitle: 'Clean Sweep',
      defaultDesc: 'Win 3 three-star levels in a row.',
    ),
    AchievementDef(
      id: 'streak_3star_10',
      index: 6,
      target: 10,
      rewardCoins: 180,
      rewardGems: 5,
      defaultTitle: 'Flawless Precision',
      defaultDesc: 'Win 10 three-star levels in a row.',
    ),
    AchievementDef(
      id: 'boss_1',
      index: 7,
      target: 1,
      rewardCoins: 50,
      rewardGems: 0,
      defaultTitle: 'Boss Breaker',
      defaultDesc: 'Clear a Boss level.',
    ),
    AchievementDef(
      id: 'boss_10',
      index: 8,
      target: 10,
      rewardCoins: 200,
      rewardGems: 10,
      defaultTitle: 'Boss Conqueror',
      defaultDesc: 'Clear 10 Boss levels.',
    ),
    AchievementDef(
      id: 'keys_1',
      index: 9,
      target: 1,
      rewardCoins: 35,
      rewardGems: 0,
      defaultTitle: 'Golden KeyFinder',
      defaultDesc: 'Collect your first golden key.',
    ),
    AchievementDef(
      id: 'keys_10',
      index: 10,
      target: 10,
      rewardCoins: 120,
      rewardGems: 5,
      defaultTitle: 'Master Keyholder',
      defaultDesc: 'Collect 10 golden keys.',
    ),
    AchievementDef(
      id: 'first_diamond',
      index: 11,
      target: 1,
      rewardCoins: 80,
      rewardGems: 0,
      defaultTitle: 'Diamond Luck',
      defaultDesc: 'Win a Diamond jackpot in the Prize Machine.',
    ),
    AchievementDef(
      id: 'first_theme',
      index: 12,
      target: 1,
      rewardCoins: 40,
      rewardGems: 0,
      defaultTitle: 'Fresh Paint',
      defaultDesc: 'Unlock your first new arrow theme.',
    ),
    AchievementDef(
      id: 'themes_4',
      index: 13,
      target: 4,
      rewardCoins: 0,
      rewardGems: 10,
      defaultTitle: 'Style Collector',
      defaultDesc: 'Unlock 4 arrow themes.',
    ),
    AchievementDef(
      id: 'daily_streak_7',
      index: 14,
      target: 7,
      rewardCoins: 150,
      rewardGems: 5,
      defaultTitle: 'Dedicated Player',
      defaultDesc: 'Reach a 7-day Daily Reward streak.',
    ),
    AchievementDef(
      id: 'no_hint_world',
      index: 15,
      target: 1,
      rewardCoins: 0,
      rewardGems: 15,
      defaultTitle: 'Pure Genius',
      defaultDesc: 'Clear all 20 levels of any World using 0 hints.',
    ),
    AchievementDef(
      id: 'daily_puzzles_5',
      index: 16,
      target: 5,
      rewardCoins: 120,
      rewardGems: 5,
      defaultTitle: 'Daily Devotee',
      defaultDesc: 'Complete 5 Daily Puzzles.',
    ),
    AchievementDef(
      id: 'coins_5000',
      index: 17,
      target: 5000,
      rewardCoins: 0,
      rewardGems: 10,
      defaultTitle: 'Coin Vault',
      defaultDesc: 'Earn 5,000 total coins.',
    ),
    AchievementDef(
      id: 'stars_150',
      index: 18,
      target: 150,
      rewardCoins: 250,
      rewardGems: 10,
      defaultTitle: 'Star Chaser',
      defaultDesc: 'Collect 150 total stars.',
    ),
    AchievementDef(
      id: 'prize_rounds_3',
      index: 19,
      target: 3,
      rewardCoins: 100,
      rewardGems: 5,
      defaultTitle: 'Chest Opener',
      defaultDesc: 'Complete 3 Prize Machine rounds.',
    ),
  ];

  static AchievementDef? byId(String id) {
    for (final a in all) {
      if (a.id == id) return a;
    }
    return null;
  }
}

/// Compact persistent achievement progress & claim bitmask (`am_achievements`).
class AchievementsState {
  const AchievementsState({
    this.claimedMask = 0,
    this.cur3StarStreak = 0,
    this.max3StarStreak = 0,
    this.bossLevelsCleared = 0,
    this.dailyPuzzlesCleared = 0,
    this.diamondsWon = 0,
    this.prizeRoundsCompleted = 0,
    this.hintedWorldsHex = '0',
    this.maxStreakReached = 0,
  });

  final int claimedMask;
  final int cur3StarStreak;
  final int max3StarStreak;
  final int bossLevelsCleared;
  final int dailyPuzzlesCleared;
  final int diamondsWon;
  final int prizeRoundsCompleted;

  /// BigInt hex bitmask of 1-based world indices where ANY hint was ever used.
  final String hintedWorldsHex;
  final int maxStreakReached;

  bool isClaimed(int index) => (claimedMask & (1 << index)) != 0;

  bool isWorldHinted(int worldIndex) {
    final val = BigInt.tryParse(hintedWorldsHex, radix: 16) ?? BigInt.zero;
    return (val & (BigInt.one << (worldIndex - 1))) != BigInt.zero;
  }

  AchievementsState markWorldHinted(int worldIndex) {
    final val = BigInt.tryParse(hintedWorldsHex, radix: 16) ?? BigInt.zero;
    final next = val | (BigInt.one << (worldIndex - 1));
    return copyWith(hintedWorldsHex: next.toRadixString(16));
  }

  AchievementsState copyWith({
    int? claimedMask,
    int? cur3StarStreak,
    int? max3StarStreak,
    int? bossLevelsCleared,
    int? dailyPuzzlesCleared,
    int? diamondsWon,
    int? prizeRoundsCompleted,
    String? hintedWorldsHex,
    int? maxStreakReached,
  }) {
    return AchievementsState(
      claimedMask: claimedMask ?? this.claimedMask,
      cur3StarStreak: cur3StarStreak ?? this.cur3StarStreak,
      max3StarStreak: max3StarStreak ?? this.max3StarStreak,
      bossLevelsCleared: bossLevelsCleared ?? this.bossLevelsCleared,
      dailyPuzzlesCleared: dailyPuzzlesCleared ?? this.dailyPuzzlesCleared,
      diamondsWon: diamondsWon ?? this.diamondsWon,
      prizeRoundsCompleted: prizeRoundsCompleted ?? this.prizeRoundsCompleted,
      hintedWorldsHex: hintedWorldsHex ?? this.hintedWorldsHex,
      maxStreakReached: maxStreakReached ?? this.maxStreakReached,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'cm': claimedMask,
    'c3': cur3StarStreak,
    'm3': max3StarStreak,
    'bs': bossLevelsCleared,
    'dp': dailyPuzzlesCleared,
    'dm': diamondsWon,
    'pr': prizeRoundsCompleted,
    'hw': hintedWorldsHex,
    'ms': maxStreakReached,
  };

  static AchievementsState fromJson(Map<String, dynamic>? json) {
    if (json == null) return const AchievementsState();
    return AchievementsState(
      claimedMask: (json['cm'] as num?)?.toInt() ?? 0,
      cur3StarStreak: (json['c3'] as num?)?.toInt() ?? 0,
      max3StarStreak: (json['m3'] as num?)?.toInt() ?? 0,
      bossLevelsCleared: (json['bs'] as num?)?.toInt() ?? 0,
      dailyPuzzlesCleared: (json['dp'] as num?)?.toInt() ?? 0,
      diamondsWon: (json['dm'] as num?)?.toInt() ?? 0,
      prizeRoundsCompleted: (json['pr'] as num?)?.toInt() ?? 0,
      hintedWorldsHex: json['hw'] as String? ?? '0',
      maxStreakReached: (json['ms'] as num?)?.toInt() ?? 0,
    );
  }
}
