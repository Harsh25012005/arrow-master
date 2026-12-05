import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/app_animations.dart';
import '../../features/achievements/achievements_models.dart';
import '../../features/game/data/world_catalog.dart';
import '../../features/game/models/arrow_puzzle_models.dart';
import '../../features/game/models/saved_game_session.dart';
import '../../features/shop/shop_catalog.dart';
import 'analytics_service.dart';
import 'audio_service.dart';
import 'haptic_service.dart';
import 'notification_service.dart';
import 'performance_service.dart';

/// Must be overridden in [ProviderScope] at app startup with an initialized
/// [SharedPreferences] instance loaded BEFORE `runApp`.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) =>
      throw UnimplementedError('sharedPreferencesProvider must be overridden'),
);

/// Ensures a permanent 6-digit player ID exists on [prefs] before `runApp`
/// renders its first frame, preventing startup overwrite races.
Future<String> ensurePlayerIdPreloaded(SharedPreferences prefs) async {
  final existing = prefs.getString(StorageNotifier.keyPlayerId);
  if (existing != null &&
      existing.length == 6 &&
      int.tryParse(existing) != null) {
    return existing;
  }
  final numId = 100000 + math.Random().nextInt(900000);
  final created = '$numId';
  await prefs.setString(StorageNotifier.keyPlayerId, created);
  return created;
}

/// Puzzle difficulty setting controlling starting hearts and initial free
/// arrow ratio tuning.
enum GameDifficulty {
  easy(label: 'Easy', startingHearts: 4, freeRatioOffset: 0.06),
  normal(label: 'Normal', startingHearts: 3, freeRatioOffset: 0.0),
  hard(label: 'Hard', startingHearts: 2, freeRatioOffset: -0.05);

  const GameDifficulty({
    required this.label,
    required this.startingHearts,
    required this.freeRatioOffset,
  });

  final String label;
  final int startingHearts;
  final double freeRatioOffset;

  static GameDifficulty fromStorage(String? value) {
    for (final d in GameDifficulty.values) {
      if (d.name == value) return d;
    }
    return GameDifficulty.normal;
  }
}

/// Saved in-progress Prize Machine 3-pick chest round so leaving mid-round
/// preserves opened chests, diamond index, and remaining picks.
class PrizeRoundState {
  const PrizeRoundState({
    required this.diamondIndex,
    required this.diamondGems,
    required this.slotCoins,
    required this.openedIndices,
    required this.picksRemaining,
    this.roundCoinsWon = 0,
    this.roundGemsWon = 0,
  });

  factory PrizeRoundState.fromJson(Map<String, dynamic> json) {
    return PrizeRoundState(
      diamondIndex: (json['diamondIndex'] as num).toInt().clamp(0, 8),
      diamondGems: (json['diamondGems'] as num).toInt(),
      slotCoins: (json['slotCoins'] as List<dynamic>)
          .map((e) => (e as num).toInt())
          .toList(growable: false),
      openedIndices: (json['openedIndices'] as List<dynamic>)
          .map((e) => (e as num).toInt())
          .toSet(),
      picksRemaining: (json['picksRemaining'] as num).toInt(),
      roundCoinsWon: (json['roundCoinsWon'] as num?)?.toInt() ?? 0,
      roundGemsWon: (json['roundGemsWon'] as num?)?.toInt() ?? 0,
    );
  }

  final int diamondIndex;
  final int diamondGems;
  final List<int> slotCoins;
  final Set<int> openedIndices;
  final int picksRemaining;
  final int roundCoinsWon;
  final int roundGemsWon;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'diamondIndex': diamondIndex,
    'diamondGems': diamondGems,
    'slotCoins': slotCoins,
    'openedIndices': openedIndices.toList()..sort(),
    'picksRemaining': picksRemaining,
    'roundCoinsWon': roundCoinsWon,
    'roundGemsWon': roundGemsWon,
  };

  PrizeRoundState copyWith({
    Set<int>? openedIndices,
    int? picksRemaining,
    int? roundCoinsWon,
    int? roundGemsWon,
  }) {
    return PrizeRoundState(
      diamondIndex: diamondIndex,
      diamondGems: diamondGems,
      slotCoins: slotCoins,
      openedIndices: openedIndices ?? this.openedIndices,
      picksRemaining: picksRemaining ?? this.picksRemaining,
      roundCoinsWon: roundCoinsWon ?? this.roundCoinsWon,
      roundGemsWon: roundGemsWon ?? this.roundGemsWon,
    );
  }
}

/// Persistent player progression, currencies, compact 1,040-level star map,
/// shop inventory, active prize round, and profile settings.
class PlayerProgressState {
  const PlayerProgressState({
    required this.coins,
    required this.gems,
    required this.keys,
    required this.unlockedLevel,
    required this.dailyStreak,
    required this.lastClaimDate,
    required this.musicEnabled,
    required this.sfxEnabled,
    required this.musicVolume,
    required this.sfxVolume,
    required this.hapticsEnabled,
    this.difficulty = GameDifficulty.normal,
    this.showDotGrid = true,
    this.showHintHighlight = true,
    this.reduceMotion = false,
    this.resetZoomOnNewLevel = true,
    this.confirmRestart = true,
    this.lowPerformanceMode = false,
    this.levelStarsPacked = '',
    this.bestScores = const <int, int>{},
    required this.lastDailyChallengeDate,
    this.dailyChallengeHistory = const <String>{},
    this.newlyUnlockedLevel,
    this.ownedThemes = const <String>{'classic_navy'},
    this.equippedTheme = 'classic_navy',
    this.removeAds = false,
    this.bonusHints = 0,
    this.freeGiftNextAtMs = 0,
    this.adKeyNextAtMs = 0,
    this.adGemsNextAtMs = 0,
    this.totalCoinsEarned = 0,
    this.totalKeysCollected = 0,
    this.playerId = '100001',
    this.playerName = 'Player0001',
    this.avatarId = 0,
    this.avatarBgIndex = 0,
    this.prizeRound,
    this.tutorialCompleted = false,
    this.savedBoard,
    this.keyCollectedPacked = '',
    this.normalUnlockedLevel = 1,
    this.normalStarsPacked = '',
    this.normalKeysCollectedPacked = '',
    this.worldMilestones = '',
    this.lastCategoryIndex = 1,
    this.dailyAchievements,
    this.weeklyAchievements,
    this.achievements = const AchievementsState(),
    this.failStreaks = const <int, int>{},
    this.analyticsOptIn = true,
    this.remindersEnabled = true,
    this.colorblindMode = false,
    this.processedPurchaseIds = const <String>{},
    this.pendingAchievementBanner,
  });

  final int coins;
  final int gems;
  final int keys;
  final int unlockedLevel;
  final int dailyStreak;
  final String? lastClaimDate;
  final bool musicEnabled;
  final bool sfxEnabled;
  final double musicVolume;
  final double sfxVolume;
  final bool hapticsEnabled;
  final GameDifficulty difficulty;
  final bool showDotGrid;
  final bool showHintHighlight;
  final bool reduceMotion;
  final bool resetZoomOnNewLevel;
  final bool confirmRestart;
  final bool lowPerformanceMode;

  /// Compact 1-char-per-level star string (`'0'` = incomplete, `'1'..'3'` stars).
  final String levelStarsPacked;
  final Map<int, int> bestScores;
  final String? lastDailyChallengeDate;

  /// Date keys (`yyyy-MM-dd`) of every solved Daily Puzzle (last ~2 months).
  final Set<String> dailyChallengeHistory;
  final int? newlyUnlockedLevel;

  final Set<String> ownedThemes;
  final String equippedTheme;
  final bool removeAds;
  final int bonusHints;
  final int freeGiftNextAtMs;

  /// Next time (epoch ms) the Shop "watch ad for a key" reward is available.
  final int adKeyNextAtMs;

  /// Next time (epoch ms) the Shop "watch ad for gems" reward is available.
  final int adGemsNextAtMs;

  final int totalCoinsEarned;
  final int totalKeysCollected;
  final String playerId;
  final String playerName;
  final int avatarId;
  final int avatarBgIndex;
  final PrizeRoundState? prizeRound;

  final bool tutorialCompleted;
  final SavedGameSession? savedBoard;
  final String keyCollectedPacked;
  final int normalUnlockedLevel;
  final String normalStarsPacked;
  final String normalKeysCollectedPacked;
  final String worldMilestones;
  final int lastCategoryIndex;
  final DailyAchievementsState? dailyAchievements;
  final WeeklyAchievementsState? weeklyAchievements;
  final AchievementsState achievements;
  final Map<int, int> failStreaks;
  final bool analyticsOptIn;
  final bool remindersEnabled;
  final bool colorblindMode;
  final Set<String> processedPurchaseIds;
  final AchievementDef? pendingAchievementBanner;

  bool get showTutorial => !tutorialCompleted;

  int get nextNormalLevel =>
      normalUnlockedLevel.clamp(1, CategoryCatalog.totalLevels);

  bool isLevelKeyCollected(int level, {GameMode mode = GameMode.world}) {
    // Daily & event boards never carry golden keys.
    if (mode == GameMode.daily || mode == GameMode.event) return true;
    final packed = mode == GameMode.normal
        ? normalKeysCollectedPacked
        : keyCollectedPacked;
    final idx = level - 1;
    if (idx < 0 || idx >= packed.length) return false;
    return packed[idx] == '1';
  }

  static final RegExp _nameAllowed = RegExp(r'^[a-zA-Z0-9_ ]+$');

  static String? validatePlayerName(String raw) {
    final trimmed = raw.trim();
    if (trimmed.length < 2) {
      return 'Enter at least 2 characters.';
    }
    if (trimmed.length > 14) {
      return 'Maximum 14 characters allowed.';
    }
    if (!_nameAllowed.hasMatch(trimmed)) {
      return 'Letters, numbers, spaces, and _ only.';
    }
    return null;
  }

  static String dateKey([DateTime? dt]) {
    final d = dt ?? DateTime.now();
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  /// Stars earned (`0..3`) for 1-based [level].
  int starsForLevel(int level, {GameMode mode = GameMode.world}) {
    final packed = mode == GameMode.normal
        ? normalStarsPacked
        : levelStarsPacked;
    final idx = level - 1;
    if (idx < 0 || idx >= packed.length) return 0;
    final code = packed.codeUnitAt(idx) - 48;
    return (code >= 0 && code <= 3) ? code : 0;
  }

  int get normalCompletedCount {
    var count = 0;
    for (var i = 0; i < normalStarsPacked.length; i++) {
      final c = normalStarsPacked.codeUnitAt(i);
      if (c > 48 && c <= 51) count++;
    }
    return count;
  }

  bool get starterBundleOwned =>
      processedPurchaseIds.contains(ShopCatalog.starterBundleProductId);

  bool isLevelCompleted(int level) => starsForLevel(level) > 0;

  int get completedLevelCount {
    var count = 0;
    for (var i = 0; i < levelStarsPacked.length; i++) {
      final c = levelStarsPacked.codeUnitAt(i);
      if (c > 48 && c <= 51) count++;
    }
    return count;
  }

  /// Convenience set view for callers inspecting completed levels.
  Set<int> get completedLevels {
    final set = <int>{};
    for (var i = 0; i < levelStarsPacked.length; i++) {
      final c = levelStarsPacked.codeUnitAt(i);
      if (c > 48 && c <= 51) set.add(i + 1);
    }
    return set;
  }

  int get totalStars {
    var total = 0;
    for (var i = 0; i < levelStarsPacked.length; i++) {
      final c = levelStarsPacked.codeUnitAt(i) - 48;
      if (c > 0 && c <= 3) total += c;
    }
    return total;
  }

  /// Stars earned on Classic (square grid) levels.
  int get classicStars {
    var total = 0;
    for (var i = 0; i < normalStarsPacked.length; i++) {
      final c = normalStarsPacked.codeUnitAt(i) - 48;
      if (c > 0 && c <= 3) total += c;
    }
    return total;
  }

  /// Stars across Shapes and Classic levels together.
  int get allModeStars => totalStars + classicStars;

  /// Stars earned across inclusive `[startLevel..endLevel]`.
  int starsInRange(int startLevel, int endLevel) {
    var total = 0;
    for (var lvl = startLevel; lvl <= endLevel; lvl++) {
      total += starsForLevel(lvl);
    }
    return total;
  }

  int completedInRange(int startLevel, int endLevel) {
    var total = 0;
    for (var lvl = startLevel; lvl <= endLevel; lvl++) {
      if (isLevelCompleted(lvl)) total++;
    }
    return total;
  }

  bool get canClaimDailyToday => lastClaimDate != dateKey();

  int effectiveStreak([DateTime? now]) {
    if (lastClaimDate == null) return 0;
    final today = DateTime(
      (now ?? DateTime.now()).year,
      (now ?? DateTime.now()).month,
      (now ?? DateTime.now()).day,
    );
    final parsed = DateTime.tryParse(lastClaimDate!);
    if (parsed == null) return 0;
    final last = DateTime(parsed.year, parsed.month, parsed.day);
    final diffDays = today.difference(last).inDays;
    if (diffDays <= 1) {
      return dailyStreak.clamp(0, 7);
    }
    return 0;
  }

  int currentDailyDay([DateTime? now]) {
    final streak = effectiveStreak(now);
    if (!canClaimDailyToday) {
      return streak == 0 ? 1 : streak;
    }
    return (streak % 7) + 1;
  }

  bool get dailyChallengeCompletedToday => lastDailyChallengeDate == dateKey();

  /// Whether the Daily Puzzle for [dayKey] (`yyyy-MM-dd`) has been solved.
  bool isDailyChallengeDone(String dayKey) =>
      dailyChallengeHistory.contains(dayKey) ||
      lastDailyChallengeDate == dayKey;

  int get highestScore =>
      bestScores.values.fold<int>(0, (best, val) => val > best ? val : best);

  int get totalXp =>
      completedLevelCount * 150 +
      bestScores.values.fold<int>(0, (sum, s) => sum + (s ~/ 100));

  bool canClaimAdKey([DateTime? now]) =>
      (now ?? DateTime.now()).millisecondsSinceEpoch >= adKeyNextAtMs;

  bool canClaimAdGems([DateTime? now]) =>
      (now ?? DateTime.now()).millisecondsSinceEpoch >= adGemsNextAtMs;

  static Duration _remainingUntil(int atMs, DateTime? now) {
    final diff = atMs - (now ?? DateTime.now()).millisecondsSinceEpoch;
    return diff <= 0 ? Duration.zero : Duration(milliseconds: diff);
  }

  Duration adKeyRemaining([DateTime? now]) =>
      _remainingUntil(adKeyNextAtMs, now);

  Duration adGemsRemaining([DateTime? now]) =>
      _remainingUntil(adGemsNextAtMs, now);

  bool canClaimFreeGift([DateTime? now]) {
    final nowMs = (now ?? DateTime.now()).millisecondsSinceEpoch;
    return nowMs >= freeGiftNextAtMs;
  }

  int starsInWorld(int worldIndex) {
    final cat = CategoryCatalog.categoryForIndex(worldIndex);
    return starsInRange(cat.startLevel, cat.endLevel);
  }

  int starsInCategory(int categoryIndex) => starsInWorld(categoryIndex);

  bool isCategoryUnlocked(int categoryIndex) {
    if (categoryIndex <= 1) return true;
    final safe = categoryIndex.clamp(1, CategoryCatalog.totalCategories);
    final prev = CategoryCatalog.categoryForIndex(safe - 1);
    final cur = CategoryCatalog.categoryForIndex(safe);
    return completedInRange(prev.startLevel, prev.endLevel) >=
            prev.levelsNeededToUnlockNext ||
        unlockedLevel >= cur.startLevel;
  }

  bool isLevelUnlocked(int levelNumber) {
    final safe = levelNumber.clamp(1, CategoryCatalog.totalLevels);
    final cat = CategoryCatalog.categoryForLevel(safe);
    if (!isCategoryUnlocked(cat.index)) return false;
    final stage = CategoryCatalog.itemStageForLevel(safe);
    if (stage == 1) return true;
    return starsForLevel(safe - 1) > 0 || safe <= unlockedLevel;
  }

  int itemClearedCount(ItemDef item) =>
      completedInRange(item.startLevel, item.endLevel);

  bool isItemCompleted(ItemDef item) =>
      itemClearedCount(item) >= CategoryCatalog.levelsPerItem;

  /// Next unfinished unlocked level inside the latest category played (or next
  /// unlocked category if that category is 100% cleared).
  int get nextCampaignLevel {
    final safeCat = lastCategoryIndex.clamp(1, CategoryCatalog.totalCategories);
    final preferredOrder = <int>[
      safeCat,
      for (var c = 1; c <= CategoryCatalog.totalCategories; c++)
        if (c != safeCat) c,
    ];
    for (final cIdx in preferredOrder) {
      if (!isCategoryUnlocked(cIdx)) continue;
      final cat = CategoryCatalog.categoryForIndex(cIdx);
      for (final item in cat.items) {
        for (var lv = item.startLevel; lv <= item.endLevel; lv++) {
          if (starsForLevel(lv) == 0 && isLevelUnlocked(lv)) {
            return lv;
          }
        }
      }
    }
    return CategoryCatalog.totalLevels;
  }

  bool isWorldMilestoneClaimed(int worldIndex, int threshold) =>
      WorldMilestones.isClaimed(worldMilestones, worldIndex, threshold);

  bool isWorldMilestoneReady(int worldIndex, int threshold) =>
      !isWorldMilestoneClaimed(worldIndex, threshold) &&
      starsInWorld(worldIndex) >= threshold;

  bool hasThemeUnlocked(ArrowThemeDef theme) {
    if (ownedThemes.contains(theme.id)) return true;
    final c = theme.unlockCategoryIndex;
    if (c != null && starsInWorld(c) >= theme.unlockStarsRequired) {
      return true;
    }
    return false;
  }

  int get unlockedCustomThemeCount {
    var count = 0;
    for (final t in ShopCatalog.arrowThemes) {
      if (t.id != 'classic_navy' && hasThemeUnlocked(t)) {
        count++;
      }
    }
    return count;
  }

  int failStreakFor(
    int levelNumber, {
    bool isDaily = false,
    GameMode mode = GameMode.world,
  }) {
    if (isDaily || mode == GameMode.daily) return failStreaks[0] ?? 0;
    final key = switch (mode) {
      GameMode.normal => 10000 + levelNumber,
      GameMode.event => 20000 + levelNumber,
      _ => levelNumber,
    };
    return failStreaks[key] ?? 0;
  }

  DailyAchievementsState resolvedDailyAchievements([DateTime? now]) {
    final today = dateKey(now);
    final da = dailyAchievements;
    if (da == null || da.dateKey != today) {
      return DailyAchievementsState.forDate(today);
    }
    return da;
  }

  WeeklyAchievementsState resolvedWeeklyAchievements([DateTime? now]) {
    final wk = WeeklyAchievementsState.weekKeyFor(now);
    final wa = weeklyAchievements;
    if (wa == null || wa.weekKey != wk) {
      return WeeklyAchievementsState.forWeek(wk);
    }
    return wa;
  }

  bool get hasClaimableMilestone {
    for (final def in AchievementCatalog.all) {
      if (!achievements.isClaimed(def.index) &&
          achievementProgress(def) >= def.target) {
        return true;
      }
    }
    return false;
  }

  bool hasAnyAchievementClaimable([DateTime? now]) =>
      resolvedDailyAchievements(now).hasAnyClaimable ||
      resolvedWeeklyAchievements(now).hasAnyClaimable ||
      hasClaimableMilestone;

  int achievementProgress(AchievementDef def) {
    switch (def.id) {
      case 'first_win':
      case 'wins_10':
      case 'wins_100':
      case 'wins_500':
      case 'wins_1000':
        return completedLevelCount;
      case 'streak_3star_3':
      case 'streak_3star_10':
        return achievements.max3StarStreak;
      case 'boss_1':
      case 'boss_10':
        return achievements.bossLevelsCleared;
      case 'keys_1':
      case 'keys_10':
        return totalKeysCollected;
      case 'first_diamond':
        return achievements.diamondsWon;
      case 'first_theme':
      case 'themes_4':
        return unlockedCustomThemeCount;
      case 'daily_streak_7':
        return math.max(achievements.maxStreakReached, effectiveStreak());
      case 'no_hint_world':
        for (var c = 1; c <= CategoryCatalog.totalCategories; c++) {
          final cat = CategoryCatalog.categoryForIndex(c);
          if (completedInRange(cat.startLevel, cat.endLevel) >=
                  CategoryCatalog.levelsPerCategory &&
              !achievements.isWorldHinted(c)) {
            return 1;
          }
        }
        return 0;
      case 'daily_puzzles_5':
        return achievements.dailyPuzzlesCleared;
      case 'coins_5000':
        return totalCoinsEarned;
      case 'stars_150':
        return totalStars;
      case 'prize_rounds_3':
        return achievements.prizeRoundsCompleted;
      default:
        return 0;
    }
  }

  Duration freeGiftRemaining([DateTime? now]) {
    final nowMs = (now ?? DateTime.now()).millisecondsSinceEpoch;
    final diff = freeGiftNextAtMs - nowMs;
    if (diff <= 0) return Duration.zero;
    return Duration(milliseconds: diff);
  }

  static String setStarsInPacked(String packed, int level, int stars) {
    if (level < 1) return packed;
    final idx = level - 1;
    final clamped = stars.clamp(0, 3);
    final chars = packed.split('');
    while (chars.length <= idx) {
      chars.add('0');
    }
    final existing = int.tryParse(chars[idx]) ?? 0;
    if (clamped > existing) {
      chars[idx] = '$clamped';
    }
    return chars.join();
  }

  static String setKeyCollectedInPacked(String packed, int level) {
    if (level < 1) return packed;
    final idx = level - 1;
    final chars = packed.split('');
    while (chars.length <= idx) {
      chars.add('0');
    }
    chars[idx] = '1';
    return chars.join();
  }

  PlayerProgressState copyWith({
    int? coins,
    int? gems,
    int? keys,
    int? unlockedLevel,
    int? dailyStreak,
    String? lastClaimDate,
    bool clearLastClaimDate = false,
    bool? musicEnabled,
    bool? sfxEnabled,
    double? musicVolume,
    double? sfxVolume,
    bool? hapticsEnabled,
    GameDifficulty? difficulty,
    bool? showDotGrid,
    bool? showHintHighlight,
    bool? reduceMotion,
    bool? resetZoomOnNewLevel,
    bool? confirmRestart,
    bool? lowPerformanceMode,
    String? levelStarsPacked,
    Map<int, int>? bestScores,
    String? lastDailyChallengeDate,
    Set<String>? dailyChallengeHistory,
    int? newlyUnlockedLevel,
    bool clearNewlyUnlocked = false,
    Set<String>? ownedThemes,
    String? equippedTheme,
    bool? removeAds,
    int? bonusHints,
    int? freeGiftNextAtMs,
    int? adKeyNextAtMs,
    int? adGemsNextAtMs,
    int? totalCoinsEarned,
    int? totalKeysCollected,
    String? playerId,
    String? playerName,
    int? avatarId,
    int? avatarBgIndex,
    PrizeRoundState? prizeRound,
    bool clearPrizeRound = false,
    bool? tutorialCompleted,
    SavedGameSession? savedBoard,
    bool clearSavedBoard = false,
    String? keyCollectedPacked,
    int? normalUnlockedLevel,
    String? normalStarsPacked,
    String? normalKeysCollectedPacked,
    String? worldMilestones,
    int? lastCategoryIndex,
    DailyAchievementsState? dailyAchievements,
    bool clearDailyAchievements = false,
    WeeklyAchievementsState? weeklyAchievements,
    bool clearWeeklyAchievements = false,
    AchievementsState? achievements,
    Map<int, int>? failStreaks,
    bool? analyticsOptIn,
    bool? remindersEnabled,
    bool? colorblindMode,
    Set<String>? processedPurchaseIds,
    AchievementDef? pendingAchievementBanner,
    bool clearAchievementBanner = false,
  }) {
    return PlayerProgressState(
      coins: coins ?? this.coins,
      gems: gems ?? this.gems,
      keys: keys ?? this.keys,
      unlockedLevel: unlockedLevel ?? this.unlockedLevel,
      dailyStreak: dailyStreak ?? this.dailyStreak,
      lastClaimDate: clearLastClaimDate
          ? null
          : (lastClaimDate ?? this.lastClaimDate),
      musicEnabled: musicEnabled ?? this.musicEnabled,
      sfxEnabled: sfxEnabled ?? this.sfxEnabled,
      musicVolume: musicVolume ?? this.musicVolume,
      sfxVolume: sfxVolume ?? this.sfxVolume,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      difficulty: difficulty ?? this.difficulty,
      showDotGrid: showDotGrid ?? this.showDotGrid,
      showHintHighlight: showHintHighlight ?? this.showHintHighlight,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      resetZoomOnNewLevel: resetZoomOnNewLevel ?? this.resetZoomOnNewLevel,
      confirmRestart: confirmRestart ?? this.confirmRestart,
      lowPerformanceMode: lowPerformanceMode ?? this.lowPerformanceMode,
      levelStarsPacked: levelStarsPacked ?? this.levelStarsPacked,
      bestScores: bestScores ?? this.bestScores,
      lastDailyChallengeDate:
          lastDailyChallengeDate ?? this.lastDailyChallengeDate,
      dailyChallengeHistory:
          dailyChallengeHistory ?? this.dailyChallengeHistory,
      newlyUnlockedLevel: clearNewlyUnlocked
          ? null
          : (newlyUnlockedLevel ?? this.newlyUnlockedLevel),
      ownedThemes: ownedThemes ?? this.ownedThemes,
      equippedTheme: equippedTheme ?? this.equippedTheme,
      removeAds: removeAds ?? this.removeAds,
      bonusHints: bonusHints ?? this.bonusHints,
      freeGiftNextAtMs: freeGiftNextAtMs ?? this.freeGiftNextAtMs,
      adKeyNextAtMs: adKeyNextAtMs ?? this.adKeyNextAtMs,
      adGemsNextAtMs: adGemsNextAtMs ?? this.adGemsNextAtMs,
      totalCoinsEarned: totalCoinsEarned ?? this.totalCoinsEarned,
      totalKeysCollected: totalKeysCollected ?? this.totalKeysCollected,
      playerId: playerId ?? this.playerId,
      playerName: playerName ?? this.playerName,
      avatarId: avatarId ?? this.avatarId,
      avatarBgIndex: avatarBgIndex ?? this.avatarBgIndex,
      prizeRound: clearPrizeRound ? null : (prizeRound ?? this.prizeRound),
      tutorialCompleted: tutorialCompleted ?? this.tutorialCompleted,
      savedBoard: clearSavedBoard ? null : (savedBoard ?? this.savedBoard),
      keyCollectedPacked: keyCollectedPacked ?? this.keyCollectedPacked,
      normalUnlockedLevel: normalUnlockedLevel ?? this.normalUnlockedLevel,
      normalStarsPacked: normalStarsPacked ?? this.normalStarsPacked,
      normalKeysCollectedPacked:
          normalKeysCollectedPacked ?? this.normalKeysCollectedPacked,
      worldMilestones: worldMilestones ?? this.worldMilestones,
      lastCategoryIndex: lastCategoryIndex ?? this.lastCategoryIndex,
      dailyAchievements: clearDailyAchievements
          ? null
          : (dailyAchievements ?? this.dailyAchievements),
      weeklyAchievements: clearWeeklyAchievements
          ? null
          : (weeklyAchievements ?? this.weeklyAchievements),
      achievements: achievements ?? this.achievements,
      failStreaks: failStreaks ?? this.failStreaks,
      analyticsOptIn: analyticsOptIn ?? this.analyticsOptIn,
      remindersEnabled: remindersEnabled ?? this.remindersEnabled,
      colorblindMode: colorblindMode ?? this.colorblindMode,
      processedPurchaseIds: processedPurchaseIds ?? this.processedPurchaseIds,
      pendingAchievementBanner: clearAchievementBanner
          ? null
          : (pendingAchievementBanner ?? this.pendingAchievementBanner),
    );
  }
}

/// Manages persistent storage in [SharedPreferences]:
/// All durable state (profile, shop/purchases, coins, gems, keys, prize round,
/// level stars, settings) is written IMMEDIATELY (`await _prefs.set...`) so
/// force-closing the app never drops changes; only live slider drag previews
/// remain debounced and flush cleanly on lifecycle pause.
class StorageNotifier extends Notifier<PlayerProgressState> {
  static const String keyPlayerId = 'am_player_id';

  static const String _kCoins = 'am_coins';
  static const String _kGems = 'am_gems';
  static const String _kKeys = 'am_keys';
  static const String _kUnlockedLevel = 'am_unlocked_level';
  static const String _kDailyStreak = 'am_daily_streak';
  static const String _kLastClaimDate = 'am_last_claim_date';
  static const String _kMusicEnabled = 'am_music_enabled';
  static const String _kSfxEnabled = 'am_sfx_enabled';
  static const String _kMusicVolume = 'am_music_volume';
  static const String _kSfxVolume = 'am_sfx_volume';
  static const String _kHapticsEnabled = 'am_haptics_enabled';
  static const String _kDifficulty = 'am_difficulty';
  static const String _kShowDotGrid = 'am_show_dot_grid';
  static const String _kShowHintHighlight = 'am_show_hint_highlight';
  static const String _kReduceMotion = 'am_reduce_motion';
  static const String _kResetZoomOnNewLevel = 'am_reset_zoom_new_level';
  static const String _kLowPerfMode = 'am_low_perf_mode';
  static const String _kConfirmRestart = 'am_confirm_restart';
  static const String _kLevelStarsPacked = 'am_stars_packed';
  static const String _kLegacyCompletedLevels = 'am_completed_levels';
  static const String _kLegacyLevelStars = 'am_level_stars';
  static const String _kBestScores = 'am_best_scores';
  static const String _kLastChallengeDate = 'am_last_challenge_date';
  static const String _kDailyChallengeHistory = 'am_daily_challenge_history';

  static const String _kOwnedThemes = 'am_owned_themes';
  static const String _kEquippedTheme = 'am_equipped_theme';
  static const String _kRemoveAds = 'am_remove_ads';
  static const String _kBonusHints = 'am_bonus_hints';
  static const String _kFreeGiftNextMs = 'am_free_gift_next_ms';
  static const String _kAdKeyNextMs = 'am_ad_key_next_ms';
  static const String _kAdGemsNextMs = 'am_ad_gems_next_ms';
  static const String _kTotalCoinsEarned = 'am_total_coins_earned';
  static const String _kTotalKeysCollected = 'am_total_keys_collected';

  static const String _kPlayerName = 'am_player_name';
  static const String _kAvatarId = 'am_avatar_id';
  static const String _kAvatarBgIndex = 'am_avatar_bg_index';
  static const String _kPrizeRound = 'am_prize_round_state';

  static const String _kTutorialDone = 'am_tutorial_done';
  static const String _kSavedBoard = 'am_saved_board';
  static const String _kKeysCollectedPacked = 'am_keys_collected_packed';
  static const String _kNormalUnlockedLevel = 'am_normal_unlocked_level';
  static const String _kNormalStarsPacked = 'am_normal_stars_packed';
  static const String _kNormalKeysCollectedPacked = 'am_normal_keys_packed';
  static const String _kWorldMilestones = 'am_cat_milestones';
  static const String _kLastCategoryIndex = 'am_last_category_index';
  static const String _kDailyAchievements = 'am_daily_achievements';
  static const String _kLegacyDailyQuests = 'am_daily_quests';
  static const String _kWeeklyAchievements = 'am_weekly_achievements';
  static const String _kAchievements = 'am_achievements';
  static const String _kFailStreaks = 'am_fail_streaks';
  static const String _kAnalyticsOptIn = 'am_analytics_opt_in';
  static const String _kRemindersEnabled = 'am_reminders_enabled';
  static const String _kColorblindMode = 'am_colorblind_mode';
  static const String _kProcessedPurchases = 'am_processed_purchases';

  final Set<String> _notifiedAchievementIds = <String>{};
  Timer? _sliderFlushTimer;

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  void _scheduleSliderFlush() {
    _sliderFlushTimer?.cancel();
    _sliderFlushTimer = Timer(const Duration(milliseconds: 350), flushPending);
  }

  /// Flushes any pending slider or volatile state immediately (called on
  /// lifecycle pause/inactive/hidden/detached as well).
  Future<void> flushPending() async {
    _sliderFlushTimer?.cancel();
    _sliderFlushTimer = null;
    final s = state;
    await Future.wait([
      _prefs.setBool(_kMusicEnabled, s.musicEnabled),
      _prefs.setBool(_kSfxEnabled, s.sfxEnabled),
      _prefs.setDouble(_kMusicVolume, s.musicVolume),
      _prefs.setDouble(_kSfxVolume, s.sfxVolume),
      _prefs.setInt(_kCoins, s.coins),
      _prefs.setInt(_kGems, s.gems),
      _prefs.setInt(_kKeys, s.keys),
      _prefs.setString(_kPlayerName, s.playerName),
      _prefs.setInt(_kAvatarId, s.avatarId),
      _prefs.setInt(_kAvatarBgIndex, s.avatarBgIndex),
      _prefs.setString(_kLevelStarsPacked, s.levelStarsPacked),
      _prefs.setInt(_kUnlockedLevel, s.unlockedLevel),
    ]);
  }

  Map<int, int> _decodeIntMap(String? raw) {
    final map = <int, int>{};
    if (raw == null || raw.isEmpty) return map;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      for (final entry in decoded.entries) {
        final k = int.tryParse(entry.key);
        if (k != null && entry.value is num) {
          map[k] = (entry.value as num).toInt();
        }
      }
    } catch (_) {}
    return map;
  }

  @override
  PlayerProgressState build() {
    final prefs = _prefs;
    final scores = _decodeIntMap(prefs.getString(_kBestScores));

    // Read packed stars string, migrating legacy lists cleanly if needed.
    var packedStars = prefs.getString(_kLevelStarsPacked) ?? '';
    if (packedStars.isEmpty) {
      final legacyCompleted =
          prefs.getStringList(_kLegacyCompletedLevels) ?? const <String>[];
      final legacyStarMap = _decodeIntMap(prefs.getString(_kLegacyLevelStars));
      for (final rawLvl in legacyCompleted) {
        final lvl = int.tryParse(rawLvl);
        if (lvl != null) {
          final st = legacyStarMap[lvl] ?? 3;
          packedStars = PlayerProgressState.setStarsInPacked(
            packedStars,
            lvl,
            st,
          );
        }
      }
      for (final entry in legacyStarMap.entries) {
        packedStars = PlayerProgressState.setStarsInPacked(
          packedStars,
          entry.key,
          entry.value,
        );
      }
      if (packedStars.isNotEmpty) {
        unawaited(prefs.setString(_kLevelStarsPacked, packedStars));
      }
    }

    // Read persisted player ID; generate once only if absent.
    var playerId = prefs.getString(keyPlayerId);
    if (playerId == null || playerId.length != 6) {
      final numId = 100000 + math.Random().nextInt(900000);
      playerId = '$numId';
      unawaited(prefs.setString(keyPlayerId, playerId));
    }
    final defaultName = 'Player${playerId.substring(playerId.length - 4)}';
    final playerName = prefs.getString(_kPlayerName) ?? defaultName;

    final ownedRaw = prefs.getStringList(_kOwnedThemes);
    final ownedThemes = <String>{'classic_navy', ...?ownedRaw};
    var equipped = prefs.getString(_kEquippedTheme) ?? 'classic_navy';
    if (!ownedThemes.contains(equipped)) {
      equipped = 'classic_navy';
    }

    PrizeRoundState? prizeRound;
    final roundRaw = prefs.getString(_kPrizeRound);
    if (roundRaw != null && roundRaw.isNotEmpty) {
      try {
        prizeRound = PrizeRoundState.fromJson(
          jsonDecode(roundRaw) as Map<String, dynamic>,
        );
      } catch (_) {}
    }

    SavedGameSession? savedBoard;
    final savedRaw = prefs.getString(_kSavedBoard);
    if (savedRaw != null && savedRaw.isNotEmpty) {
      try {
        savedBoard = SavedGameSession.tryFromJson(
          jsonDecode(savedRaw) as Map<String, dynamic>,
        );
      } catch (_) {}
      if (savedBoard == null) {
        unawaited(prefs.remove(_kSavedBoard));
      }
    }

    final today = PlayerProgressState.dateKey();
    DailyAchievementsState dailyAchievements = DailyAchievementsState.forDate(
      today,
    );
    final daRaw =
        prefs.getString(_kDailyAchievements) ??
        prefs.getString(_kLegacyDailyQuests);
    if (daRaw != null && daRaw.isNotEmpty) {
      try {
        dailyAchievements = DailyAchievementsState.resolveForDate(
          jsonDecode(daRaw) as Map<String, dynamic>,
          today,
        );
      } catch (_) {}
    }

    final currentWeek = WeeklyAchievementsState.weekKeyFor();
    WeeklyAchievementsState weeklyAchievements =
        WeeklyAchievementsState.forWeek(currentWeek);
    final waRaw = prefs.getString(_kWeeklyAchievements);
    if (waRaw != null && waRaw.isNotEmpty) {
      try {
        weeklyAchievements = WeeklyAchievementsState.resolveForWeek(
          jsonDecode(waRaw) as Map<String, dynamic>,
          currentWeek,
        );
      } catch (_) {}
    }

    AchievementsState achievements = const AchievementsState();
    final achRaw = prefs.getString(_kAchievements);
    if (achRaw != null && achRaw.isNotEmpty) {
      try {
        achievements = AchievementsState.fromJson(
          jsonDecode(achRaw) as Map<String, dynamic>,
        );
      } catch (_) {}
    }

    final failStreaks = _decodeIntMap(prefs.getString(_kFailStreaks));
    final processedPurchases =
        (prefs.getStringList(_kProcessedPurchases) ?? const <String>[]).toSet();

    final initial = PlayerProgressState(
      coins: prefs.getInt(_kCoins) ?? 0,
      gems: prefs.getInt(_kGems) ?? 0,
      keys: prefs.getInt(_kKeys) ?? 0,
      unlockedLevel: prefs.getInt(_kUnlockedLevel) ?? 1,
      dailyStreak: prefs.getInt(_kDailyStreak) ?? 0,
      lastClaimDate: prefs.getString(_kLastClaimDate),
      musicEnabled: prefs.getBool(_kMusicEnabled) ?? true,
      sfxEnabled: prefs.getBool(_kSfxEnabled) ?? true,
      musicVolume: prefs.getDouble(_kMusicVolume) ?? 0.4,
      sfxVolume: prefs.getDouble(_kSfxVolume) ?? 0.7,
      hapticsEnabled: prefs.getBool(_kHapticsEnabled) ?? true,
      difficulty: GameDifficulty.fromStorage(prefs.getString(_kDifficulty)),
      showDotGrid: prefs.getBool(_kShowDotGrid) ?? true,
      showHintHighlight: prefs.getBool(_kShowHintHighlight) ?? true,
      reduceMotion: prefs.getBool(_kReduceMotion) ?? false,
      resetZoomOnNewLevel: prefs.getBool(_kResetZoomOnNewLevel) ?? true,
      confirmRestart: prefs.getBool(_kConfirmRestart) ?? true,
      lowPerformanceMode: prefs.getBool(_kLowPerfMode) ?? false,
      levelStarsPacked: packedStars,
      bestScores: scores,
      lastDailyChallengeDate: prefs.getString(_kLastChallengeDate),
      dailyChallengeHistory:
          (prefs.getStringList(_kDailyChallengeHistory) ?? const <String>[])
              .toSet(),
      ownedThemes: ownedThemes,
      equippedTheme: equipped,
      removeAds: prefs.getBool(_kRemoveAds) ?? false,
      bonusHints: prefs.getInt(_kBonusHints) ?? 0,
      freeGiftNextAtMs: prefs.getInt(_kFreeGiftNextMs) ?? 0,
      adKeyNextAtMs: prefs.getInt(_kAdKeyNextMs) ?? 0,
      adGemsNextAtMs: prefs.getInt(_kAdGemsNextMs) ?? 0,
      totalCoinsEarned: prefs.getInt(_kTotalCoinsEarned) ?? 0,
      totalKeysCollected: prefs.getInt(_kTotalKeysCollected) ?? 0,
      playerId: playerId,
      playerName: playerName,
      avatarId: (prefs.getInt(_kAvatarId) ?? 0).clamp(0, 11),
      avatarBgIndex: (prefs.getInt(_kAvatarBgIndex) ?? 0).clamp(0, 5),
      prizeRound: prizeRound,
      tutorialCompleted: prefs.getBool(_kTutorialDone) ?? false,
      savedBoard: savedBoard,
      keyCollectedPacked: prefs.getString(_kKeysCollectedPacked) ?? '',
      normalUnlockedLevel: prefs.getInt(_kNormalUnlockedLevel) ?? 1,
      normalStarsPacked: prefs.getString(_kNormalStarsPacked) ?? '',
      normalKeysCollectedPacked:
          prefs.getString(_kNormalKeysCollectedPacked) ?? '',
      worldMilestones: prefs.getString(_kWorldMilestones) ?? '',
      lastCategoryIndex: (prefs.getInt(_kLastCategoryIndex) ?? 1).clamp(
        1,
        CategoryCatalog.totalCategories,
      ),
      dailyAchievements: dailyAchievements,
      weeklyAchievements: weeklyAchievements,
      achievements: achievements,
      failStreaks: failStreaks,
      analyticsOptIn: prefs.getBool(_kAnalyticsOptIn) ?? true,
      remindersEnabled: prefs.getBool(_kRemindersEnabled) ?? true,
      colorblindMode: prefs.getBool(_kColorblindMode) ?? false,
      processedPurchaseIds: processedPurchases,
    );

    _notifiedAchievementIds.clear();
    for (final a in AchievementCatalog.all) {
      if (initial.achievementProgress(a) >= a.target ||
          initial.achievements.isClaimed(a.index)) {
        _notifiedAchievementIds.add(a.id);
      }
    }

    HapticService.instance.enabled = initial.hapticsEnabled;
    AppAnimations.userReduceMotion = initial.reduceMotion;
    PerformanceService.instance.setManualLowPerformance(
      initial.lowPerformanceMode,
    );
    ref.onDispose(() {
      _sliderFlushTimer?.cancel();
    });
    return initial;
  }

  Future<void> addCoins(int delta) async {
    final next = (state.coins + delta).clamp(0, 9999999);
    final earned = delta > 0
        ? state.totalCoinsEarned + delta
        : state.totalCoinsEarned;
    state = state.copyWith(coins: next, totalCoinsEarned: earned);
    await Future.wait([
      _prefs.setInt(_kCoins, next),
      if (delta > 0) _prefs.setInt(_kTotalCoinsEarned, earned),
    ]);
    _checkAndQueueNewAchievements();
  }

  Future<bool> spendCoins(int cost) async {
    if (cost <= 0) return true;
    if (state.coins < cost) return false;
    await addCoins(-cost);
    return true;
  }

  Future<void> addGems(int delta) async {
    final next = (state.gems + delta).clamp(0, 9999999);
    state = state.copyWith(gems: next);
    await _prefs.setInt(_kGems, next);
  }

  Future<bool> spendGems(int cost) async {
    if (cost <= 0) return true;
    if (state.gems < cost) return false;
    await addGems(-cost);
    return true;
  }

  Future<void> addKeys(int delta) async {
    final next = (state.keys + delta).clamp(0, 999);
    final collected = delta > 0
        ? state.totalKeysCollected + delta
        : state.totalKeysCollected;
    var dq = state.resolvedDailyAchievements();
    var wq = state.resolvedWeeklyAchievements();
    if (delta > 0) {
      dq = _incrementDailySlots(dq, {DailyAchievementKind.collectKey: delta});
      wq = _incrementWeeklySlots(wq, {
        WeeklyAchievementKind.collectKeys: delta,
      });
    }
    state = state.copyWith(
      keys: next,
      totalKeysCollected: collected,
      dailyAchievements: dq,
      weeklyAchievements: wq,
    );
    await Future.wait([
      _prefs.setInt(_kKeys, next),
      if (delta > 0) _prefs.setInt(_kTotalKeysCollected, collected),
      if (delta > 0)
        _prefs.setString(_kDailyAchievements, jsonEncode(dq.toJson())),
      if (delta > 0)
        _prefs.setString(_kWeeklyAchievements, jsonEncode(wq.toJson())),
    ]);
    _checkAndQueueNewAchievements();
  }

  /// Grants the golden key from a level AT MOST ONCE per level & mode
  /// (`am_keys_collected_packed` for Worlds, `am_normal_keys_packed` for Normal),
  /// preventing key farming across replays/fails.
  Future<bool> collectKeyForLevel({
    required int level,
    bool isDailyChallenge = false,
    GameMode mode = GameMode.world,
  }) async {
    final effectiveMode = isDailyChallenge ? GameMode.daily : mode;
    if (effectiveMode == GameMode.daily ||
        effectiveMode == GameMode.event ||
        level < 1) {
      return false;
    }
    if (state.isLevelKeyCollected(level, mode: effectiveMode)) return false;

    final isNormal = effectiveMode == GameMode.normal;
    final nextPacked = PlayerProgressState.setKeyCollectedInPacked(
      isNormal ? state.normalKeysCollectedPacked : state.keyCollectedPacked,
      level,
    );
    final nextKeys = (state.keys + 1).clamp(0, 999);
    final collected = state.totalKeysCollected + 1;
    var dq = state.resolvedDailyAchievements();
    dq = _incrementDailySlots(dq, const {DailyAchievementKind.collectKey: 1});
    var wq = state.resolvedWeeklyAchievements();
    wq = _incrementWeeklySlots(wq, const {
      WeeklyAchievementKind.collectKeys: 1,
    });

    state = state.copyWith(
      keyCollectedPacked: isNormal ? state.keyCollectedPacked : nextPacked,
      normalKeysCollectedPacked: isNormal
          ? nextPacked
          : state.normalKeysCollectedPacked,
      keys: nextKeys,
      totalKeysCollected: collected,
      dailyAchievements: dq,
      weeklyAchievements: wq,
    );
    await Future.wait([
      _prefs.setString(
        isNormal ? _kNormalKeysCollectedPacked : _kKeysCollectedPacked,
        nextPacked,
      ),
      _prefs.setInt(_kKeys, nextKeys),
      _prefs.setInt(_kTotalKeysCollected, collected),
      _prefs.setString(_kDailyAchievements, jsonEncode(dq.toJson())),
      _prefs.setString(_kWeeklyAchievements, jsonEncode(wq.toJson())),
    ]);
    _checkAndQueueNewAchievements();
    return true;
  }

  Future<bool> consumeKeys(int count) async {
    if (count <= 0) return true;
    if (state.keys < count) return false;
    await addKeys(-count);
    return true;
  }

  Future<bool> consumeKey() => consumeKeys(1);

  Future<void> addBonusHints(int delta) async {
    final next = (state.bonusHints + delta).clamp(0, 999);
    state = state.copyWith(bonusHints: next);
    await _prefs.setInt(_kBonusHints, next);
  }

  Future<bool> consumeBonusHint() async {
    if (state.bonusHints <= 0) return false;
    await addBonusHints(-1);
    return true;
  }

  /// Adds [themeId] to owned arrow themes for free (event rewards).
  Future<void> grantTheme(String themeId) async {
    if (state.ownedThemes.contains(themeId)) return;
    final next = <String>{...state.ownedThemes, themeId};
    state = state.copyWith(ownedThemes: next);
    await _prefs.setStringList(_kOwnedThemes, next.toList());
  }

  Future<bool> purchaseTheme(String themeId, int coinCost) async {
    final theme = ShopCatalog.themeById(themeId);
    if (theme.isWorldExclusive) {
      if (state.hasThemeUnlocked(theme)) {
        await equipTheme(themeId);
        return true;
      }
      return false;
    }
    if (state.ownedThemes.contains(themeId)) {
      await equipTheme(themeId);
      return true;
    }
    if (state.coins < coinCost) return false;
    final nextCoins = (state.coins - coinCost).clamp(0, 9999999);
    final nextOwned = <String>{...state.ownedThemes, themeId};
    state = state.copyWith(
      coins: nextCoins,
      ownedThemes: nextOwned,
      equippedTheme: themeId,
    );
    await Future.wait([
      _prefs.setInt(_kCoins, nextCoins),
      _prefs.setStringList(_kOwnedThemes, nextOwned.toList()),
      _prefs.setString(_kEquippedTheme, themeId),
    ]);
    _checkAndQueueNewAchievements();
    return true;
  }

  Future<void> equipTheme(String themeId) async {
    final theme = ShopCatalog.themeById(themeId);
    if (!state.hasThemeUnlocked(theme)) return;
    final nextOwned = state.ownedThemes.contains(themeId)
        ? state.ownedThemes
        : <String>{...state.ownedThemes, themeId};
    state = state.copyWith(ownedThemes: nextOwned, equippedTheme: themeId);
    await Future.wait([
      if (nextOwned.length != state.ownedThemes.length)
        _prefs.setStringList(_kOwnedThemes, nextOwned.toList()),
      _prefs.setString(_kEquippedTheme, themeId),
    ]);
  }

  Future<void> grantRemoveAds() async {
    state = state.copyWith(removeAds: true);
    await _prefs.setBool(_kRemoveAds, true);
  }

  /// Grants the one-time Starter Bundle idempotently. Returns `true` iff newly
  /// unlocked so restoring purchases never double-credits currency.
  Future<bool> grantStarterBundle() async {
    if (state.starterBundleOwned) return false;
    final nextCoins = (state.coins + ShopCatalog.starterBundleCoins).clamp(
      0,
      9999999,
    );
    final nextTotal = state.totalCoinsEarned + ShopCatalog.starterBundleCoins;
    final nextGems = (state.gems + ShopCatalog.starterBundleGems).clamp(
      0,
      9999999,
    );
    final nextKeys = (state.keys + ShopCatalog.starterBundleKeys).clamp(0, 999);
    final nextTotalKeys =
        state.totalKeysCollected + ShopCatalog.starterBundleKeys;
    final nextProcessed = <String>{
      ...state.processedPurchaseIds,
      ShopCatalog.starterBundleProductId,
    };
    state = state.copyWith(
      coins: nextCoins,
      totalCoinsEarned: nextTotal,
      gems: nextGems,
      keys: nextKeys,
      totalKeysCollected: nextTotalKeys,
      processedPurchaseIds: nextProcessed,
    );
    await Future.wait([
      _prefs.setInt(_kCoins, nextCoins),
      _prefs.setInt(_kTotalCoinsEarned, nextTotal),
      _prefs.setInt(_kGems, nextGems),
      _prefs.setInt(_kKeys, nextKeys),
      _prefs.setInt(_kTotalKeysCollected, nextTotalKeys),
      _prefs.setStringList(_kProcessedPurchases, nextProcessed.toList()),
    ]);
    _checkAndQueueNewAchievements();
    return true;
  }

  /// Rewarded-ad Shop reward: +[keys] keys, then a [cooldown] wait.
  Future<void> claimAdKey(int keys, Duration cooldown) async {
    if (!state.canClaimAdKey()) return;
    final nextMs = DateTime.now().add(cooldown).millisecondsSinceEpoch;
    state = state.copyWith(adKeyNextAtMs: nextMs);
    await _prefs.setInt(_kAdKeyNextMs, nextMs);
    await addKeys(keys);
  }

  /// Rewarded-ad Shop reward: +[gems] gems, then a [cooldown] wait.
  Future<void> claimAdGems(int gems, Duration cooldown) async {
    if (!state.canClaimAdGems()) return;
    final nextMs = DateTime.now().add(cooldown).millisecondsSinceEpoch;
    state = state.copyWith(adGemsNextAtMs: nextMs);
    await _prefs.setInt(_kAdGemsNextMs, nextMs);
    await addGems(gems);
  }

  Future<void> claimFreeGift(int coins, Duration cooldown) async {
    final nextMs = DateTime.now().add(cooldown).millisecondsSinceEpoch;
    final nextCoins = (state.coins + coins).clamp(0, 9999999);
    final nextTotal = state.totalCoinsEarned + coins;
    state = state.copyWith(
      coins: nextCoins,
      totalCoinsEarned: nextTotal,
      freeGiftNextAtMs: nextMs,
    );
    await Future.wait([
      _prefs.setInt(_kCoins, nextCoins),
      _prefs.setInt(_kTotalCoinsEarned, nextTotal),
      _prefs.setInt(_kFreeGiftNextMs, nextMs),
    ]);
    await NotificationService.instance.cancelPendingReminders();
  }

  Future<void> updateProfile({
    String? name,
    int? avatarId,
    int? avatarBgIndex,
  }) async {
    var cleanName = state.playerName;
    if (name != null) {
      final err = PlayerProgressState.validatePlayerName(name);
      if (err == null) {
        cleanName = name.trim();
      }
    }
    final nextAvatarId = avatarId != null
        ? avatarId.clamp(0, 11)
        : state.avatarId;
    final nextBgIdx = avatarBgIndex != null
        ? avatarBgIndex.clamp(0, 5)
        : state.avatarBgIndex;

    state = state.copyWith(
      playerName: cleanName,
      avatarId: nextAvatarId,
      avatarBgIndex: nextBgIdx,
    );

    await Future.wait([
      _prefs.setString(keyPlayerId, state.playerId),
      _prefs.setString(_kPlayerName, cleanName),
      _prefs.setInt(_kAvatarId, nextAvatarId),
      _prefs.setInt(_kAvatarBgIndex, nextBgIdx),
    ]);
  }

  Future<void> savePrizeRound(PrizeRoundState? round) async {
    if (round == null) {
      state = state.copyWith(clearPrizeRound: true);
      await _prefs.remove(_kPrizeRound);
      return;
    }
    state = state.copyWith(prizeRound: round);
    await _prefs.setString(_kPrizeRound, jsonEncode(round.toJson()));
  }

  Future<void> completeLevel({
    required int level,
    required int score,
    required int coinReward,
    int stars = 3,
    bool isDailyChallenge = false,
    GameMode mode = GameMode.world,
    bool usedHint = false,
    bool flawless = true,
    String? dailyDateKey,
  }) async {
    final effectiveMode = isDailyChallenge ? GameMode.daily : mode;
    final isDaily = effectiveMode == GameMode.daily;
    final isNormal = effectiveMode == GameMode.normal;
    final clampedStars = stars.clamp(1, 3);
    final todayKey = PlayerProgressState.dateKey();
    final playedDayKey = isDaily ? (dailyDateKey ?? todayKey) : null;
    var nextDailyHistory = state.dailyChallengeHistory;
    if (playedDayKey != null) {
      // Keep only the most recent ~2 months of solved days.
      final sorted = <String>{
        ...state.dailyChallengeHistory,
        playedDayKey,
      }.toList()..sort();
      nextDailyHistory = sorted
          .sublist(math.max(0, sorted.length - 62))
          .toSet();
    }
    final nextCoins = state.coins + coinReward;
    final nextTotalCoins = state.totalCoinsEarned + coinReward;

    var nextPackedStars = state.levelStarsPacked;
    var nextNormalStars = state.normalStarsPacked;
    if (!isDaily && level >= 1) {
      if (isNormal) {
        nextNormalStars = PlayerProgressState.setStarsInPacked(
          nextNormalStars,
          level,
          clampedStars,
        );
      } else {
        nextPackedStars = PlayerProgressState.setStarsInPacked(
          nextPackedStars,
          level,
          clampedStars,
        );
      }
    }

    final scoreKey = isDaily ? 0 : (isNormal ? (10000 + level) : level);
    final nextScores = <int, int>{...state.bestScores};
    final prevBest = nextScores[scoreKey] ?? 0;
    if (score > prevBest) {
      nextScores[scoreKey] = score;
    }

    var nextUnlocked = state.unlockedLevel;
    var nextNormalUnlocked = state.normalUnlockedLevel;
    int? newlyUnlocked;
    if (!isDaily) {
      if (isNormal) {
        if (level >= state.normalUnlockedLevel) {
          nextNormalUnlocked = (level + 1).clamp(
            1,
            WorldCatalog.totalLevels + 1,
          );
          newlyUnlocked = nextNormalUnlocked;
        }
      } else if (level >= state.unlockedLevel) {
        nextUnlocked = (level + 1).clamp(1, WorldCatalog.totalLevels + 1);
        newlyUnlocked = nextUnlocked;
      }
    }

    // Only solving *today's* puzzle marks "done today"; past calendar days
    // are recorded in the history without touching today's state.
    final dailyDate = (isDaily && playedDayKey == todayKey)
        ? todayKey
        : state.lastDailyChallengeDate;

    // Reset consecutive fail streak for this level.
    final nextFails = <int, int>{...state.failStreaks}..remove(scoreKey);

    // Unlock any Category-Exclusive Arrow Theme newly crossing 90+ category stars.
    final nextOwnedThemes = <String>{...state.ownedThemes};
    for (final t in ShopCatalog.arrowThemes) {
      final cIdx = t.unlockCategoryIndex;
      if (cIdx != null && !nextOwnedThemes.contains(t.id)) {
        final cat = CategoryCatalog.categoryForIndex(cIdx);
        var cStars = 0;
        for (var l = cat.startLevel; l <= cat.endLevel; l++) {
          final i = l - 1;
          if (i >= 0 && i < nextPackedStars.length) {
            final c = nextPackedStars.codeUnitAt(i) - 48;
            if (c > 0 && c <= 3) cStars += c;
          }
        }
        if (cStars >= t.unlockStarsRequired) {
          nextOwnedThemes.add(t.id);
        }
      }
    }

    // Update Achievement cumulative counters cleanly.
    final nextCur3 = clampedStars == 3
        ? state.achievements.cur3StarStreak + 1
        : 0;
    final nextMax3 = math.max(state.achievements.max3StarStreak, nextCur3);
    final isBoss = !isDaily && level > 0 && level % 10 == 0;
    final nextBoss = state.achievements.bossLevelsCleared + (isBoss ? 1 : 0);
    final nextDailyCount =
        state.achievements.dailyPuzzlesCleared + (isDaily ? 1 : 0);
    var nextAch = state.achievements.copyWith(
      cur3StarStreak: nextCur3,
      max3StarStreak: nextMax3,
      bossLevelsCleared: nextBoss,
      dailyPuzzlesCleared: nextDailyCount,
    );
    if (usedHint && effectiveMode == GameMode.world && level >= 1) {
      final cat = CategoryCatalog.categoryForLevel(level);
      nextAch = nextAch.markWorldHinted(cat.index);
    }
    final nextLastCat = (effectiveMode == GameMode.world && level >= 1)
        ? CategoryCatalog.categoryForLevel(level).index
        : state.lastCategoryIndex;

    // Update Daily & Weekly Achievements progress immediately.
    var dq = state.resolvedDailyAchievements();
    dq = _incrementDailySlots(dq, {
      DailyAchievementKind.clearLevels: 1,
      DailyAchievementKind.finishPuzzles: 1,
      DailyAchievementKind.earnStars: clampedStars,
      if (flawless) DailyAchievementKind.flawlessWin: 1,
      if (!usedHint) DailyAchievementKind.noHintWins: 1,
      if (isDaily) DailyAchievementKind.winDailyPuzzle: 1,
    });
    var wq = state.resolvedWeeklyAchievements();
    wq = _incrementWeeklySlots(wq, {
      WeeklyAchievementKind.clearLevels: 1,
      WeeklyAchievementKind.earnStars: clampedStars,
      if (flawless) WeeklyAchievementKind.flawlessWins: 1,
      if (!usedHint) WeeklyAchievementKind.noHintWins: 1,
      if (isDaily) WeeklyAchievementKind.winDailyPuzzles: 1,
    });

    state = state.copyWith(
      coins: nextCoins,
      totalCoinsEarned: nextTotalCoins,
      levelStarsPacked: nextPackedStars,
      normalStarsPacked: nextNormalStars,
      bestScores: nextScores,
      unlockedLevel: nextUnlocked,
      normalUnlockedLevel: nextNormalUnlocked,
      newlyUnlockedLevel: newlyUnlocked,
      lastCategoryIndex: nextLastCat,
      lastDailyChallengeDate: dailyDate,
      dailyChallengeHistory: nextDailyHistory,
      failStreaks: nextFails,
      ownedThemes: nextOwnedThemes,
      achievements: nextAch,
      dailyAchievements: dq,
      weeklyAchievements: wq,
      clearSavedBoard: true,
    );

    await Future.wait([
      _prefs.setInt(_kCoins, nextCoins),
      _prefs.setInt(_kTotalCoinsEarned, nextTotalCoins),
      _prefs.setString(_kLevelStarsPacked, nextPackedStars),
      _prefs.setString(_kNormalStarsPacked, nextNormalStars),
      _prefs.setInt(_kUnlockedLevel, nextUnlocked),
      _prefs.setInt(_kNormalUnlockedLevel, nextNormalUnlocked),
      _prefs.setInt(_kLastCategoryIndex, nextLastCat),
      _prefs.setString(
        _kBestScores,
        jsonEncode(nextScores.map((k, v) => MapEntry(k.toString(), v))),
      ),
      _prefs.setString(
        _kFailStreaks,
        jsonEncode(nextFails.map((k, v) => MapEntry(k.toString(), v))),
      ),
      _prefs.setStringList(_kOwnedThemes, nextOwnedThemes.toList()),
      _prefs.setString(_kAchievements, jsonEncode(nextAch.toJson())),
      _prefs.setString(_kDailyAchievements, jsonEncode(dq.toJson())),
      _prefs.setString(_kWeeklyAchievements, jsonEncode(wq.toJson())),
      _prefs.remove(_kSavedBoard),
      if (isDaily && dailyDate != null)
        _prefs.setString(_kLastChallengeDate, dailyDate),
      if (isDaily)
        _prefs.setStringList(
          _kDailyChallengeHistory,
          nextDailyHistory.toList(),
        ),
    ]);
    _checkAndQueueNewAchievements();
  }

  void clearNewlyUnlockedHighlight() {
    if (state.newlyUnlockedLevel != null) {
      state = state.copyWith(clearNewlyUnlocked: true);
    }
  }

  Future<({int day, int coins, int bonusKeys})?> claimDailyReward([
    DateTime? now,
  ]) async {
    final todayKey = PlayerProgressState.dateKey(now);
    if (state.lastClaimDate == todayKey) return null;

    final currentStreak = state.effectiveStreak(now);
    final claimedDay = (currentStreak % 7) + 1;
    final rewardCoins = claimedDay == 1 ? 50 : (claimedDay == 7 ? 150 : 75);
    final bonusKeys = claimedDay == 7 ? 1 : 0;

    final nextCoins = state.coins + rewardCoins;
    final nextTotalCoins = state.totalCoinsEarned + rewardCoins;
    final nextKeys = (state.keys + bonusKeys).clamp(0, 999);
    final nextTotalKeys = state.totalKeysCollected + bonusKeys;

    final nextStreakMax = math.max(
      state.achievements.maxStreakReached,
      claimedDay,
    );
    final nextAch = state.achievements.copyWith(
      maxStreakReached: nextStreakMax,
    );
    var dq = state.resolvedDailyAchievements(now);
    dq = _incrementDailySlots(dq, const {
      DailyAchievementKind.claimDailyReward: 1,
    });
    var wq = state.resolvedWeeklyAchievements(now);
    wq = _incrementWeeklySlots(wq, const {
      WeeklyAchievementKind.claimDailyRewards: 1,
    });

    state = state.copyWith(
      coins: nextCoins,
      totalCoinsEarned: nextTotalCoins,
      keys: nextKeys,
      totalKeysCollected: nextTotalKeys,
      dailyStreak: claimedDay,
      lastClaimDate: todayKey,
      achievements: nextAch,
      dailyAchievements: dq,
      weeklyAchievements: wq,
    );

    await Future.wait([
      _prefs.setInt(_kCoins, nextCoins),
      _prefs.setInt(_kTotalCoinsEarned, nextTotalCoins),
      _prefs.setInt(_kKeys, nextKeys),
      _prefs.setInt(_kTotalKeysCollected, nextTotalKeys),
      _prefs.setInt(_kDailyStreak, claimedDay),
      _prefs.setString(_kLastClaimDate, todayKey),
      _prefs.setString(_kAchievements, jsonEncode(nextAch.toJson())),
      _prefs.setString(_kDailyAchievements, jsonEncode(dq.toJson())),
      _prefs.setString(_kWeeklyAchievements, jsonEncode(wq.toJson())),
    ]);
    await NotificationService.instance.cancelPendingReminders();
    _checkAndQueueNewAchievements();

    return (day: claimedDay, coins: rewardCoins, bonusKeys: bonusKeys);
  }

  Future<void> setMusicEnabled(bool enabled) async {
    state = state.copyWith(musicEnabled: enabled);
    await _prefs.setBool(_kMusicEnabled, enabled);
    await AudioService.instance.toggleMusic(enabled);
  }

  Future<void> setSfxEnabled(bool enabled) async {
    state = state.copyWith(sfxEnabled: enabled);
    await _prefs.setBool(_kSfxEnabled, enabled);
    AudioService.instance.toggleSfx(enabled);
  }

  void previewMusicVolume(double volume) {
    final v = volume.clamp(0.0, 1.0);
    final enabled = v > 0.01;
    state = state.copyWith(musicVolume: v, musicEnabled: enabled);
    _scheduleSliderFlush();
    AudioService.instance.toggleMusic(enabled);
    AudioService.instance.setMusicVolume(v);
  }

  Future<void> setMusicVolume(double volume) async {
    final v = volume.clamp(0.0, 1.0);
    final enabled = v > 0.01;
    state = state.copyWith(musicVolume: v, musicEnabled: enabled);
    await Future.wait([
      _prefs.setDouble(_kMusicVolume, v),
      _prefs.setBool(_kMusicEnabled, enabled),
    ]);
    await AudioService.instance.toggleMusic(enabled);
    await AudioService.instance.setMusicVolume(v);
  }

  void previewSfxVolume(double volume) {
    final v = volume.clamp(0.0, 1.0);
    final enabled = v > 0.01;
    state = state.copyWith(sfxVolume: v, sfxEnabled: enabled);
    _scheduleSliderFlush();
    AudioService.instance.toggleSfx(enabled);
    AudioService.instance.setSfxVolume(v);
  }

  Future<void> setSfxVolume(double volume) async {
    final v = volume.clamp(0.0, 1.0);
    final enabled = v > 0.01;
    state = state.copyWith(sfxVolume: v, sfxEnabled: enabled);
    await Future.wait([
      _prefs.setDouble(_kSfxVolume, v),
      _prefs.setBool(_kSfxEnabled, enabled),
    ]);
    await AudioService.instance.setSfxVolume(v);
    AudioService.instance.toggleSfx(enabled);
  }

  Future<void> setHapticsEnabled(bool enabled) async {
    state = state.copyWith(hapticsEnabled: enabled);
    HapticService.instance.enabled = enabled;
    await _prefs.setBool(_kHapticsEnabled, enabled);
  }

  Future<void> setDifficulty(GameDifficulty difficulty) async {
    state = state.copyWith(difficulty: difficulty);
    await _prefs.setString(_kDifficulty, difficulty.name);
  }

  Future<void> setShowDotGrid(bool enabled) async {
    state = state.copyWith(showDotGrid: enabled);
    await _prefs.setBool(_kShowDotGrid, enabled);
  }

  Future<void> setShowHintHighlight(bool enabled) async {
    state = state.copyWith(showHintHighlight: enabled);
    await _prefs.setBool(_kShowHintHighlight, enabled);
  }

  Future<void> setReduceMotion(bool enabled) async {
    state = state.copyWith(reduceMotion: enabled);
    AppAnimations.userReduceMotion = enabled;
    await _prefs.setBool(_kReduceMotion, enabled);
  }

  Future<void> setResetZoomOnNewLevel(bool enabled) async {
    state = state.copyWith(resetZoomOnNewLevel: enabled);
    await _prefs.setBool(_kResetZoomOnNewLevel, enabled);
  }

  Future<void> setConfirmRestart(bool enabled) async {
    state = state.copyWith(confirmRestart: enabled);
    await _prefs.setBool(_kConfirmRestart, enabled);
  }

  Future<void> setLowPerformanceMode(bool enabled) async {
    state = state.copyWith(lowPerformanceMode: enabled);
    PerformanceService.instance.setManualLowPerformance(enabled);
    await _prefs.setBool(_kLowPerfMode, enabled);
  }

  Future<void> resetProgress({bool resetProfile = false}) async {
    _sliderFlushTimer?.cancel();
    final defaultName =
        'Player${state.playerId.substring(state.playerId.length - 4)}';
    final nextName = resetProfile ? defaultName : state.playerName;
    final nextAvatarId = resetProfile ? 0 : state.avatarId;
    final nextBg = resetProfile ? 0 : state.avatarBgIndex;

    state = PlayerProgressState(
      coins: 0,
      gems: 0,
      keys: 0,
      unlockedLevel: 1,
      dailyStreak: 0,
      lastClaimDate: null,
      musicEnabled: state.musicEnabled,
      sfxEnabled: state.sfxEnabled,
      musicVolume: state.musicVolume,
      sfxVolume: state.sfxVolume,
      hapticsEnabled: state.hapticsEnabled,
      difficulty: state.difficulty,
      showDotGrid: state.showDotGrid,
      showHintHighlight: state.showHintHighlight,
      reduceMotion: state.reduceMotion,
      resetZoomOnNewLevel: state.resetZoomOnNewLevel,
      confirmRestart: state.confirmRestart,
      lowPerformanceMode: state.lowPerformanceMode,
      levelStarsPacked: '',
      bestScores: const <int, int>{},
      lastDailyChallengeDate: null,
      dailyChallengeHistory: const <String>{},
      ownedThemes: const <String>{'classic_navy'},
      equippedTheme: 'classic_navy',
      removeAds: state.removeAds,
      bonusHints: 0,
      freeGiftNextAtMs: 0,
      adKeyNextAtMs: 0,
      adGemsNextAtMs: 0,
      totalCoinsEarned: 0,
      totalKeysCollected: 0,
      playerId: state.playerId,
      playerName: nextName,
      avatarId: nextAvatarId,
      avatarBgIndex: nextBg,
      prizeRound: null,
      tutorialCompleted: state.tutorialCompleted,
      savedBoard: null,
      keyCollectedPacked: '',
      normalUnlockedLevel: 1,
      normalStarsPacked: '',
      normalKeysCollectedPacked: '',
      worldMilestones: '',
      lastCategoryIndex: 1,
      dailyAchievements: DailyAchievementsState.forDate(
        PlayerProgressState.dateKey(),
      ),
      weeklyAchievements: WeeklyAchievementsState.forWeek(
        WeeklyAchievementsState.weekKeyFor(),
      ),
      achievements: const AchievementsState(),
      failStreaks: const <int, int>{},
      analyticsOptIn: state.analyticsOptIn,
      remindersEnabled: state.remindersEnabled,
      colorblindMode: state.colorblindMode,
      processedPurchaseIds: state.processedPurchaseIds,
    );

    _notifiedAchievementIds.clear();

    await Future.wait([
      _prefs.setInt(_kCoins, 0),
      _prefs.setInt(_kGems, 0),
      _prefs.setInt(_kKeys, 0),
      _prefs.setInt(_kUnlockedLevel, 1),
      _prefs.setInt(_kDailyStreak, 0),
      _prefs.setString(_kLevelStarsPacked, ''),
      _prefs.setString(_kBestScores, '{}'),
      _prefs.setStringList(_kOwnedThemes, const <String>['classic_navy']),
      _prefs.setString(_kEquippedTheme, 'classic_navy'),
      _prefs.setInt(_kBonusHints, 0),
      _prefs.setInt(_kFreeGiftNextMs, 0),
      _prefs.setInt(_kAdKeyNextMs, 0),
      _prefs.setInt(_kAdGemsNextMs, 0),
      _prefs.setInt(_kTotalCoinsEarned, 0),
      _prefs.setInt(_kTotalKeysCollected, 0),
      _prefs.setString(_kPlayerName, nextName),
      _prefs.setInt(_kAvatarId, nextAvatarId),
      _prefs.setInt(_kAvatarBgIndex, nextBg),
      _prefs.remove(_kLastClaimDate),
      _prefs.remove(_kLastChallengeDate),
      _prefs.remove(_kDailyChallengeHistory),
      _prefs.remove(_kPrizeRound),
      _prefs.remove(_kSavedBoard),
      _prefs.remove(_kKeysCollectedPacked),
      _prefs.remove(_kNormalUnlockedLevel),
      _prefs.remove(_kNormalStarsPacked),
      _prefs.remove(_kNormalKeysCollectedPacked),
      _prefs.remove(_kWorldMilestones),
      _prefs.remove(_kLastCategoryIndex),
      _prefs.remove(_kDailyAchievements),
      _prefs.remove(_kLegacyDailyQuests),
      _prefs.remove(_kWeeklyAchievements),
      _prefs.remove(_kAchievements),
      _prefs.remove(_kFailStreaks),
      _prefs.remove(_kLegacyCompletedLevels),
      _prefs.remove(_kLegacyLevelStars),
    ]);
  }

  DailyAchievementsState _incrementDailySlots(
    DailyAchievementsState da,
    Map<DailyAchievementKind, int> deltas,
  ) {
    final nextSlots = da.slots
        .map((slot) {
          final d = deltas[slot.kind];
          if (d == null || d <= 0 || slot.claimed) return slot;
          return slot.copyWith(
            progress: (slot.progress + d).clamp(0, slot.target),
          );
        })
        .toList(growable: false);
    return da.copyWith(slots: nextSlots);
  }

  WeeklyAchievementsState _incrementWeeklySlots(
    WeeklyAchievementsState wa,
    Map<WeeklyAchievementKind, int> deltas,
  ) {
    final nextSlots = wa.slots
        .map((slot) {
          final d = deltas[slot.kind];
          if (d == null || d <= 0 || slot.claimed) return slot;
          return slot.copyWith(
            progress: (slot.progress + d).clamp(0, slot.target),
          );
        })
        .toList(growable: false);
    return wa.copyWith(slots: nextSlots);
  }

  void _checkAndQueueNewAchievements() {
    for (final a in AchievementCatalog.all) {
      if (_notifiedAchievementIds.contains(a.id) ||
          state.achievements.isClaimed(a.index)) {
        continue;
      }
      if (state.achievementProgress(a) >= a.target) {
        _notifiedAchievementIds.add(a.id);
        AnalyticsService.instance.logAchievementUnlocked(a.id);
        state = state.copyWith(pendingAchievementBanner: a);
        break;
      }
    }
  }

  void clearAchievementBanner() {
    if (state.pendingAchievementBanner != null) {
      state = state.copyWith(clearAchievementBanner: true);
      _checkAndQueueNewAchievements();
    }
  }

  Future<void> setTutorialCompleted(bool done) async {
    state = state.copyWith(tutorialCompleted: done);
    await _prefs.setBool(_kTutorialDone, done);
  }

  Future<void> saveBoardSession(SavedGameSession? session) async {
    if (session == null) {
      if (state.savedBoard != null || _prefs.containsKey(_kSavedBoard)) {
        state = state.copyWith(clearSavedBoard: true);
        await _prefs.remove(_kSavedBoard);
      }
      return;
    }
    state = state.copyWith(savedBoard: session);
    await _prefs.setString(_kSavedBoard, jsonEncode(session.toJson()));
  }

  Future<int> recordLevelFailure({
    required int level,
    bool isDailyChallenge = false,
    GameMode mode = GameMode.world,
  }) async {
    final effectiveMode = isDailyChallenge ? GameMode.daily : mode;
    final key = switch (effectiveMode) {
      GameMode.daily => 0,
      GameMode.normal => 10000 + level,
      GameMode.event => 20000 + level,
      GameMode.world => level,
    };
    final nextCount = (state.failStreaks[key] ?? 0) + 1;
    final nextFails = <int, int>{...state.failStreaks, key: nextCount};
    final nextAch = state.achievements.copyWith(cur3StarStreak: 0);
    state = state.copyWith(
      failStreaks: nextFails,
      achievements: nextAch,
      clearSavedBoard: true,
    );
    await Future.wait([
      _prefs.setString(
        _kFailStreaks,
        jsonEncode(nextFails.map((k, v) => MapEntry(k.toString(), v))),
      ),
      _prefs.setString(_kAchievements, jsonEncode(nextAch.toJson())),
      _prefs.remove(_kSavedBoard),
    ]);
    return nextCount;
  }

  Future<({int coins, int gems, int keys})?> claimWorldMilestone(
    int worldIndex,
    int starThreshold,
  ) async {
    if (!state.isWorldMilestoneReady(worldIndex, starThreshold)) {
      return null;
    }
    final reward = WorldMilestones.rewardFor(worldIndex, starThreshold);
    final nextMilestones = WorldMilestones.markClaimed(
      state.worldMilestones,
      worldIndex,
      starThreshold,
    );
    final nextCoins = (state.coins + reward.coins).clamp(0, 9999999);
    final nextTotalCoins = state.totalCoinsEarned + reward.coins;
    final nextGems = (state.gems + reward.gems).clamp(0, 9999999);
    final nextKeys = (state.keys + reward.keys).clamp(0, 999);
    final nextTotalKeys = state.totalKeysCollected + reward.keys;

    state = state.copyWith(
      worldMilestones: nextMilestones,
      coins: nextCoins,
      totalCoinsEarned: nextTotalCoins,
      gems: nextGems,
      keys: nextKeys,
      totalKeysCollected: nextTotalKeys,
    );

    await Future.wait([
      _prefs.setString(_kWorldMilestones, nextMilestones),
      _prefs.setInt(_kCoins, nextCoins),
      _prefs.setInt(_kTotalCoinsEarned, nextTotalCoins),
      _prefs.setInt(_kGems, nextGems),
      _prefs.setInt(_kKeys, nextKeys),
      _prefs.setInt(_kTotalKeysCollected, nextTotalKeys),
    ]);

    AnalyticsService.instance.logWorldMilestoneClaimed(
      worldIndex: worldIndex,
      starMilestone: starThreshold,
    );
    _checkAndQueueNewAchievements();
    return reward;
  }

  Future<void> setLastCategoryIndex(int categoryIndex) async {
    final safe = categoryIndex.clamp(1, CategoryCatalog.totalCategories);
    if (state.lastCategoryIndex == safe) return;
    state = state.copyWith(lastCategoryIndex: safe);
    await _prefs.setInt(_kLastCategoryIndex, safe);
  }

  Future<void> recordHintUsed({
    required int level,
    bool isDailyChallenge = false,
    GameMode mode = GameMode.world,
  }) async {
    if (isDailyChallenge || mode != GameMode.world || level < 1) return;
    final cat = CategoryCatalog.categoryForLevel(level);
    final nextAch = state.achievements.markWorldHinted(cat.index);
    state = state.copyWith(achievements: nextAch);
    await _prefs.setString(_kAchievements, jsonEncode(nextAch.toJson()));
  }

  Future<void> recordPrizeRoundFinished({bool wonDiamond = false}) async {
    final nextAch = state.achievements.copyWith(
      prizeRoundsCompleted: state.achievements.prizeRoundsCompleted + 1,
      diamondsWon: state.achievements.diamondsWon + (wonDiamond ? 1 : 0),
    );
    var wq = state.resolvedWeeklyAchievements();
    wq = _incrementWeeklySlots(wq, const {
      WeeklyAchievementKind.finishPrizeRounds: 1,
    });
    state = state.copyWith(achievements: nextAch, weeklyAchievements: wq);
    await Future.wait([
      _prefs.setString(_kAchievements, jsonEncode(nextAch.toJson())),
      _prefs.setString(_kWeeklyAchievements, jsonEncode(wq.toJson())),
    ]);
    _checkAndQueueNewAchievements();
  }

  Future<void> advanceDailyAchievement(
    DailyAchievementKind kind, {
    int delta = 1,
    DateTime? now,
  }) async {
    if (delta <= 0) return;
    final currentDa = state.resolvedDailyAchievements(now);
    final nextDa = _incrementDailySlots(currentDa, {kind: delta});
    state = state.copyWith(dailyAchievements: nextDa);
    await _prefs.setString(_kDailyAchievements, jsonEncode(nextDa.toJson()));
  }

  Future<int?> claimDailyAchievement(int slotIndex, {DateTime? now}) async {
    final da = state.resolvedDailyAchievements(now);
    if (slotIndex < 0 || slotIndex >= da.slots.length) return null;
    final slot = da.slots[slotIndex];
    if (!slot.isClaimable) return null;

    final updated = List<DailyAchievementSlot>.from(da.slots);
    updated[slotIndex] = slot.copyWith(claimed: true);
    final nextDa = da.copyWith(slots: updated);
    final nextCoins = (state.coins + slot.coinReward).clamp(0, 9999999);
    final nextTotalCoins = state.totalCoinsEarned + slot.coinReward;

    state = state.copyWith(
      dailyAchievements: nextDa,
      coins: nextCoins,
      totalCoinsEarned: nextTotalCoins,
    );
    await Future.wait([
      _prefs.setString(_kDailyAchievements, jsonEncode(nextDa.toJson())),
      _prefs.setInt(_kCoins, nextCoins),
      _prefs.setInt(_kTotalCoinsEarned, nextTotalCoins),
    ]);
    _checkAndQueueNewAchievements();
    return slot.coinReward;
  }

  Future<({int coins, int gems})?> claimDailyAchievementsBonusChest({
    DateTime? now,
  }) async {
    final da = state.resolvedDailyAchievements(now);
    if (!da.canClaimBonusChest) return null;

    final nextDa = da.copyWith(bonusClaimed: true);
    const coins = DailyAchievementsState.bonusChestCoins;
    const gems = DailyAchievementsState.bonusChestGems;
    final nextCoins = (state.coins + coins).clamp(0, 9999999);
    final nextTotalCoins = state.totalCoinsEarned + coins;
    final nextGems = (state.gems + gems).clamp(0, 9999999);

    state = state.copyWith(
      dailyAchievements: nextDa,
      coins: nextCoins,
      totalCoinsEarned: nextTotalCoins,
      gems: nextGems,
    );
    await Future.wait([
      _prefs.setString(_kDailyAchievements, jsonEncode(nextDa.toJson())),
      _prefs.setInt(_kCoins, nextCoins),
      _prefs.setInt(_kTotalCoinsEarned, nextTotalCoins),
      _prefs.setInt(_kGems, nextGems),
    ]);
    _checkAndQueueNewAchievements();
    return (coins: coins, gems: gems);
  }

  Future<({int coins, int gems})?> claimWeeklyAchievement(
    int slotIndex, {
    DateTime? now,
  }) async {
    final wa = state.resolvedWeeklyAchievements(now);
    if (slotIndex < 0 || slotIndex >= wa.slots.length) return null;
    final slot = wa.slots[slotIndex];
    if (!slot.isClaimable) return null;

    final updated = List<WeeklyAchievementSlot>.from(wa.slots);
    updated[slotIndex] = slot.copyWith(claimed: true);
    final nextWa = wa.copyWith(slots: updated);
    final nextCoins = (state.coins + slot.coinReward).clamp(0, 9999999);
    final nextTotalCoins = state.totalCoinsEarned + slot.coinReward;
    final nextGems = (state.gems + slot.gemReward).clamp(0, 9999999);

    state = state.copyWith(
      weeklyAchievements: nextWa,
      coins: nextCoins,
      totalCoinsEarned: nextTotalCoins,
      gems: nextGems,
    );
    await Future.wait([
      _prefs.setString(_kWeeklyAchievements, jsonEncode(nextWa.toJson())),
      _prefs.setInt(_kCoins, nextCoins),
      _prefs.setInt(_kTotalCoinsEarned, nextTotalCoins),
      _prefs.setInt(_kGems, nextGems),
    ]);
    _checkAndQueueNewAchievements();
    return (coins: slot.coinReward, gems: slot.gemReward);
  }

  Future<int?> claimWeeklyAchievementsBonusChest({DateTime? now}) async {
    final wa = state.resolvedWeeklyAchievements(now);
    if (!wa.canClaimBonusChest) return null;

    final nextWa = wa.copyWith(bonusClaimed: true);
    const gems = WeeklyAchievementsState.bonusChestGems;
    final nextGems = (state.gems + gems).clamp(0, 9999999);

    state = state.copyWith(weeklyAchievements: nextWa, gems: nextGems);
    await Future.wait([
      _prefs.setString(_kWeeklyAchievements, jsonEncode(nextWa.toJson())),
      _prefs.setInt(_kGems, nextGems),
    ]);
    _checkAndQueueNewAchievements();
    return gems;
  }

  Future<({int coins, int gems})?> claimAchievement(String id) async {
    final def = AchievementCatalog.byId(id);
    if (def == null) return null;
    if (state.achievements.isClaimed(def.index)) return null;
    if (state.achievementProgress(def) < def.target) return null;

    final nextAch = state.achievements.copyWith(
      claimedMask: state.achievements.claimedMask | (1 << def.index),
    );
    final nextCoins = (state.coins + def.rewardCoins).clamp(0, 9999999);
    final nextTotalCoins = state.totalCoinsEarned + def.rewardCoins;
    final nextGems = (state.gems + def.rewardGems).clamp(0, 9999999);

    state = state.copyWith(
      achievements: nextAch,
      coins: nextCoins,
      totalCoinsEarned: nextTotalCoins,
      gems: nextGems,
    );
    await Future.wait([
      _prefs.setString(_kAchievements, jsonEncode(nextAch.toJson())),
      _prefs.setInt(_kCoins, nextCoins),
      _prefs.setInt(_kTotalCoinsEarned, nextTotalCoins),
      _prefs.setInt(_kGems, nextGems),
    ]);
    return (coins: def.rewardCoins, gems: def.rewardGems);
  }

  Future<void> setAnalyticsOptIn(bool enabled) async {
    state = state.copyWith(analyticsOptIn: enabled);
    await _prefs.setBool(_kAnalyticsOptIn, enabled);
    await AnalyticsService.instance.setCollectionEnabled(enabled);
  }

  Future<void> setRemindersEnabled(bool enabled) async {
    state = state.copyWith(remindersEnabled: enabled);
    await _prefs.setBool(_kRemindersEnabled, enabled);
    if (!enabled) {
      await NotificationService.instance.cancelPendingReminders();
    }
  }

  Future<void> setColorblindMode(bool enabled) async {
    state = state.copyWith(colorblindMode: enabled);
    await _prefs.setBool(_kColorblindMode, enabled);
  }

  /// Records a verified Play/Store transaction ID so duplicate purchase stream
  /// deliveries cannot grant items twice. Returns true iff newly recorded.
  Future<bool> recordProcessedPurchase(String purchaseId) async {
    if (purchaseId.isEmpty) return false;
    if (state.processedPurchaseIds.contains(purchaseId)) return false;
    final next = <String>{...state.processedPurchaseIds, purchaseId};
    state = state.copyWith(processedPurchaseIds: next);
    await _prefs.setStringList(_kProcessedPurchases, next.toList());
    return true;
  }
}

final storageProvider = NotifierProvider<StorageNotifier, PlayerProgressState>(
  StorageNotifier.new,
);
