import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'storage_service.dart';

/// In-game boosters bought with coins (or won on the Lucky Spin).
enum BoosterKind {
  /// Clears any one arrow, even a blocked one.
  remove,

  /// The next wrong tap doesn't cost a heart.
  shield,

  /// Highlights the next 3 safe moves.
  path,
}

/// Progress for the newer features (boosters, arrow trails, board
/// backgrounds, mastery crowns, shape album, calendar rewards, Lucky Spin,
/// Rush mode, seasonal events). Persisted as one JSON blob so it never
/// touches the older [PlayerProgressState] save format.
class ExtrasState {
  const ExtrasState({
    this.boosters = const <BoosterKind, int>{},
    this.ownedTrails = const <String>{'none'},
    this.equippedTrail = 'none',
    this.ownedBoards = const <String>{'plain'},
    this.equippedBoard = 'plain',
    this.masteredLevels = const <int>{},
    this.crownedItemKeys = const <String>{},
    this.albumPagesClaimed = const <int>{},
    this.calendarClaims = const <String>{},
    this.perfectMonths = const <String>{},
    this.lastFreeSpinDate,
    this.adSpinsDate,
    this.adSpinsUsed = 0,
    this.rushBest = 0,
    this.eventCleared = const <String, Set<int>>{},
    this.eventRewardClaimed = const <String>{},
  });

  final Map<BoosterKind, int> boosters;
  final Set<String> ownedTrails;
  final String equippedTrail;
  final Set<String> ownedBoards;
  final String equippedBoard;

  /// Shape (World) level numbers cleared with no hearts lost, no hints or
  /// boosters and no revive.
  final Set<int> masteredLevels;

  /// `category_item` keys of shapes whose crown reward was already paid.
  final Set<String> crownedItemKeys;

  /// Category indexes whose full album page reward was claimed.
  final Set<int> albumPagesClaimed;

  /// `yyyy-MM:days` Challenge-calendar milestone chests already opened.
  final Set<String> calendarClaims;

  /// `yyyy-MM` months where every day's Daily Puzzle was solved.
  final Set<String> perfectMonths;

  final String? lastFreeSpinDate;
  final String? adSpinsDate;
  final int adSpinsUsed;
  final int rushBest;

  /// Event id -> cleared event level numbers (1-based).
  final Map<String, Set<int>> eventCleared;
  final Set<String> eventRewardClaimed;

  static const int maxAdSpinsPerDay = 3;

  int boosterCount(BoosterKind k) => boosters[k] ?? 0;

  bool isMastered(int worldLevel) => masteredLevels.contains(worldLevel);

  bool get freeSpinAvailable => lastFreeSpinDate != PlayerProgressState.dateKey();

  int get adSpinsLeftToday => adSpinsDate == PlayerProgressState.dateKey()
      ? (maxAdSpinsPerDay - adSpinsUsed).clamp(0, maxAdSpinsPerDay)
      : maxAdSpinsPerDay;

  Set<int> clearedInEvent(String eventId) =>
      eventCleared[eventId] ?? const <int>{};

  ExtrasState copyWith({
    Map<BoosterKind, int>? boosters,
    Set<String>? ownedTrails,
    String? equippedTrail,
    Set<String>? ownedBoards,
    String? equippedBoard,
    Set<int>? masteredLevels,
    Set<String>? crownedItemKeys,
    Set<int>? albumPagesClaimed,
    Set<String>? calendarClaims,
    Set<String>? perfectMonths,
    String? lastFreeSpinDate,
    String? adSpinsDate,
    int? adSpinsUsed,
    int? rushBest,
    Map<String, Set<int>>? eventCleared,
    Set<String>? eventRewardClaimed,
  }) {
    return ExtrasState(
      boosters: boosters ?? this.boosters,
      ownedTrails: ownedTrails ?? this.ownedTrails,
      equippedTrail: equippedTrail ?? this.equippedTrail,
      ownedBoards: ownedBoards ?? this.ownedBoards,
      equippedBoard: equippedBoard ?? this.equippedBoard,
      masteredLevels: masteredLevels ?? this.masteredLevels,
      crownedItemKeys: crownedItemKeys ?? this.crownedItemKeys,
      albumPagesClaimed: albumPagesClaimed ?? this.albumPagesClaimed,
      calendarClaims: calendarClaims ?? this.calendarClaims,
      perfectMonths: perfectMonths ?? this.perfectMonths,
      lastFreeSpinDate: lastFreeSpinDate ?? this.lastFreeSpinDate,
      adSpinsDate: adSpinsDate ?? this.adSpinsDate,
      adSpinsUsed: adSpinsUsed ?? this.adSpinsUsed,
      rushBest: rushBest ?? this.rushBest,
      eventCleared: eventCleared ?? this.eventCleared,
      eventRewardClaimed: eventRewardClaimed ?? this.eventRewardClaimed,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'boost': {for (final e in boosters.entries) e.key.name: e.value},
        'trails': ownedTrails.toList(),
        'trail': equippedTrail,
        'boards': ownedBoards.toList(),
        'board': equippedBoard,
        'mastered': masteredLevels.toList(),
        'crowned': crownedItemKeys.toList(),
        'album': albumPagesClaimed.toList(),
        'cal': calendarClaims.toList(),
        'perfect': perfectMonths.toList(),
        'freeSpin': lastFreeSpinDate,
        'adSpinDate': adSpinsDate,
        'adSpins': adSpinsUsed,
        'rush': rushBest,
        'events': {
          for (final e in eventCleared.entries) e.key: e.value.toList(),
        },
        'eventDone': eventRewardClaimed.toList(),
      };

  factory ExtrasState.fromJson(Map<String, dynamic> j) {
    Set<String> strs(String k, Set<String> fallback) {
      final v = j[k];
      return v is List ? v.whereType<String>().toSet() : fallback;
    }

    Set<int> ints(String k) {
      final v = j[k];
      return v is List
          ? v.whereType<num>().map((e) => e.toInt()).toSet()
          : <int>{};
    }

    final boostRaw = j['boost'];
    final boosters = <BoosterKind, int>{};
    if (boostRaw is Map) {
      for (final k in BoosterKind.values) {
        final v = boostRaw[k.name];
        if (v is num && v > 0) boosters[k] = v.toInt();
      }
    }
    final eventsRaw = j['events'];
    final events = <String, Set<int>>{};
    if (eventsRaw is Map) {
      for (final e in eventsRaw.entries) {
        if (e.key is String && e.value is List) {
          events[e.key as String] = (e.value as List)
              .whereType<num>()
              .map((n) => n.toInt())
              .toSet();
        }
      }
    }
    final trails = strs('trails', const <String>{'none'})..add('none');
    final boards = strs('boards', const <String>{'plain'})..add('plain');
    final trail = j['trail'] is String ? j['trail'] as String : 'none';
    final board = j['board'] is String ? j['board'] as String : 'plain';
    return ExtrasState(
      boosters: boosters,
      ownedTrails: trails,
      equippedTrail: trails.contains(trail) ? trail : 'none',
      ownedBoards: boards,
      equippedBoard: boards.contains(board) ? board : 'plain',
      masteredLevels: ints('mastered'),
      crownedItemKeys: strs('crowned', const <String>{}),
      albumPagesClaimed: ints('album'),
      calendarClaims: strs('cal', const <String>{}),
      perfectMonths: strs('perfect', const <String>{}),
      lastFreeSpinDate: j['freeSpin'] as String?,
      adSpinsDate: j['adSpinDate'] as String?,
      adSpinsUsed: (j['adSpins'] as num?)?.toInt() ?? 0,
      rushBest: (j['rush'] as num?)?.toInt() ?? 0,
      eventCleared: events,
      eventRewardClaimed: strs('eventDone', const <String>{}),
    );
  }
}

class ExtrasNotifier extends Notifier<ExtrasState> {
  static const String prefsKey = 'am_extras_v1';

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  ExtrasState build() {
    final raw = _prefs.getString(prefsKey);
    if (raw == null || raw.isEmpty) return const ExtrasState();
    try {
      return ExtrasState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const ExtrasState();
    }
  }

  Future<void> _save(ExtrasState next) async {
    state = next;
    await _prefs.setString(prefsKey, jsonEncode(next.toJson()));
  }

  // ---------------------------------------------------------------- boosters

  Future<void> addBooster(BoosterKind k, int amount) {
    final next = Map<BoosterKind, int>.from(state.boosters);
    next[k] = ((next[k] ?? 0) + amount).clamp(0, 999);
    return _save(state.copyWith(boosters: next));
  }

  /// Uses one [k] booster. Returns `false` when none are owned.
  Future<bool> consumeBooster(BoosterKind k) async {
    if (state.boosterCount(k) <= 0) return false;
    await addBooster(k, -1);
    return true;
  }

  // -------------------------------------------------------------- cosmetics

  Future<void> unlockTrail(String id) => _save(
        state.copyWith(ownedTrails: {...state.ownedTrails, id}),
      );

  Future<void> equipTrail(String id) async {
    if (!state.ownedTrails.contains(id)) return;
    await _save(state.copyWith(equippedTrail: id));
  }

  Future<void> unlockBoard(String id) => _save(
        state.copyWith(ownedBoards: {...state.ownedBoards, id}),
      );

  Future<void> equipBoard(String id) async {
    if (!state.ownedBoards.contains(id)) return;
    await _save(state.copyWith(equippedBoard: id));
  }

  // -------------------------------------------------------- mastery & album

  /// Records a mastered Shape level. Returns `true` the first time all four
  /// stages of [itemKey] become mastered (so the crown reward can be paid).
  Future<bool> recordMastery({
    required int worldLevel,
    required String itemKey,
    required List<int> itemLevels,
  }) async {
    final mastered = {...state.masteredLevels, worldLevel};
    final crownedNow = itemLevels.every(mastered.contains) &&
        !state.crownedItemKeys.contains(itemKey);
    await _save(
      state.copyWith(
        masteredLevels: mastered,
        crownedItemKeys: crownedNow
            ? {...state.crownedItemKeys, itemKey}
            : state.crownedItemKeys,
      ),
    );
    return crownedNow;
  }

  Future<void> markAlbumPageClaimed(int categoryIndex) => _save(
        state.copyWith(
          albumPagesClaimed: {...state.albumPagesClaimed, categoryIndex},
        ),
      );

  // ---------------------------------------------------------- calendar

  Future<void> markCalendarClaim(String claimKey) => _save(
        state.copyWith(calendarClaims: {...state.calendarClaims, claimKey}),
      );

  Future<void> markPerfectMonth(String monthKey) async {
    if (state.perfectMonths.contains(monthKey)) return;
    await _save(
      state.copyWith(perfectMonths: {...state.perfectMonths, monthKey}),
    );
  }

  // ------------------------------------------------------------ spin

  Future<void> markFreeSpinUsed() =>
      _save(state.copyWith(lastFreeSpinDate: PlayerProgressState.dateKey()));

  Future<void> markAdSpinUsed() {
    final today = PlayerProgressState.dateKey();
    final used = state.adSpinsDate == today ? state.adSpinsUsed : 0;
    return _save(state.copyWith(adSpinsDate: today, adSpinsUsed: used + 1));
  }

  // ------------------------------------------------------------ rush

  /// Saves [score] if it beats the best. Returns `true` on a new best.
  Future<bool> submitRushScore(int score) async {
    if (score <= state.rushBest) return false;
    await _save(state.copyWith(rushBest: score));
    return true;
  }

  // ----------------------------------------------------------- events

  Future<void> recordEventWin(String eventId, int levelNumber) {
    final next = Map<String, Set<int>>.from(state.eventCleared);
    next[eventId] = {...state.clearedInEvent(eventId), levelNumber};
    return _save(state.copyWith(eventCleared: next));
  }

  Future<void> markEventRewardClaimed(String eventId) => _save(
        state.copyWith(
          eventRewardClaimed: {...state.eventRewardClaimed, eventId},
        ),
      );

  /// Clears all progress, like "Reset progress" does for themes and coins.
  Future<void> resetProgress() => _save(const ExtrasState());
}

final extrasProvider = NotifierProvider<ExtrasNotifier, ExtrasState>(
  ExtrasNotifier.new,
);
