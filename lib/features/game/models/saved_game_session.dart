import 'arrow_puzzle_models.dart';

/// Snapshot of a single in-progress puzzle board serialized as one compact JSON
/// string (`am_saved_board`) in [SharedPreferences] after every move and pause.
class SavedGameSession {
  const SavedGameSession({
    this.version = currentVersion,
    required this.levelNumber,
    required this.isDaily,
    this.mode = GameMode.normal,
    this.dailyDateKey,
    required this.seed,
    required this.cols,
    required this.rows,
    required this.difficultyName,
    required this.removedArrowIds,
    required this.moveScoreDeltas,
    required this.lives,
    required this.maxLives,
    required this.score,
    required this.keyCollected,
    required this.usedAnyHint,
    this.adRevivesUsed = 0,
    this.gemRevivesUsed = 0,
    this.totalHeartsLost = 0,
    this.hasRevived = false,
    this.adaptiveExtraHeart = false,
    this.adaptiveHelpShown = false,
    this.elapsedSeconds = 0,
  });

  static const int currentVersion = 1;

  final int version;
  final int levelNumber;
  final bool isDaily;
  final GameMode mode;
  final String? dailyDateKey;
  final int seed;
  final int cols;
  final int rows;
  final String difficultyName;
  final List<String> removedArrowIds;
  final List<int> moveScoreDeltas;
  final int lives;
  final int maxLives;
  final int score;
  final bool keyCollected;
  final bool usedAnyHint;
  final int adRevivesUsed;
  final int gemRevivesUsed;
  final int totalHeartsLost;
  final bool hasRevived;
  final bool adaptiveExtraHeart;
  final bool adaptiveHelpShown;
  final int elapsedSeconds;

  GameMode get resolvedMode => isDaily ? GameMode.daily : mode;

  bool matchesTarget({
    required int targetLevel,
    required GameMode targetMode,
    required String todayDateKey,
  }) {
    if (resolvedMode != targetMode) return false;
    if (targetMode == GameMode.daily) return dailyDateKey == todayDateKey;
    return levelNumber == targetLevel;
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'v': version,
    'lvl': levelNumber,
    'daily': isDaily,
    'mode': resolvedMode.name,
    if (dailyDateKey != null) 'dKey': dailyDateKey,
    'seed': seed,
    'cols': cols,
    'rows': rows,
    'diff': difficultyName,
    'rem': removedArrowIds,
    'deltas': moveScoreDeltas,
    'lives': lives,
    'maxLives': maxLives,
    'score': score,
    'keyCol': keyCollected,
    'hint': usedAnyHint,
    'adRev': adRevivesUsed,
    'gemRev': gemRevivesUsed,
    'lost': totalHeartsLost,
    'rev': hasRevived,
    'adHeart': adaptiveExtraHeart,
    'adHelp': adaptiveHelpShown,
    'sec': elapsedSeconds,
  };

  static SavedGameSession? tryFromJson(Map<String, dynamic> json) {
    try {
      final v = (json['v'] as num?)?.toInt();
      if (v != currentVersion) return null;

      final lvl = (json['lvl'] as num).toInt();
      final isDaily = json['daily'] as bool? ?? false;
      final modeStr = json['mode'] as String?;
      final parsedMode = isDaily
          ? GameMode.daily
          : switch (modeStr) {
              'world' => GameMode.world,
              'event' => GameMode.event,
              _ => GameMode.normal,
            };
      final dKey = json['dKey'] as String?;
      final seed = (json['seed'] as num).toInt();
      final cols = (json['cols'] as num).toInt();
      final rows = (json['rows'] as num).toInt();
      final diff = json['diff'] as String? ?? 'normal';
      final remRaw = json['rem'] as List<dynamic>? ?? const <dynamic>[];
      final deltasRaw = json['deltas'] as List<dynamic>? ?? const <dynamic>[];
      final lives = (json['lives'] as num).toInt();
      final maxLives = (json['maxLives'] as num).toInt();
      final score = (json['score'] as num).toInt();

      if (cols < 4 || rows < 4 || maxLives < 1 || lives < 0 || score < 0) {
        return null;
      }
      if (remRaw.length != deltasRaw.length) return null;
      if (isDaily && (dKey == null || dKey.isEmpty)) return null;

      return SavedGameSession(
        version: v!,
        levelNumber: lvl,
        isDaily: isDaily,
        mode: parsedMode,
        dailyDateKey: dKey,
        seed: seed,
        cols: cols,
        rows: rows,
        difficultyName: diff,
        removedArrowIds: remRaw
            .map((e) => e.toString())
            .toList(growable: false),
        moveScoreDeltas: deltasRaw
            .map((e) => (e as num).toInt())
            .toList(growable: false),
        lives: lives,
        maxLives: maxLives,
        score: score,
        keyCollected: json['keyCol'] as bool? ?? false,
        usedAnyHint: json['hint'] as bool? ?? false,
        adRevivesUsed: (json['adRev'] as num?)?.toInt() ?? 0,
        gemRevivesUsed: (json['gemRev'] as num?)?.toInt() ?? 0,
        totalHeartsLost: (json['lost'] as num?)?.toInt() ?? 0,
        hasRevived: json['rev'] as bool? ?? false,
        adaptiveExtraHeart: json['adHeart'] as bool? ?? false,
        adaptiveHelpShown: json['adHelp'] as bool? ?? false,
        elapsedSeconds: (json['sec'] as num?)?.toInt() ?? 0,
      );
    } catch (_) {
      return null;
    }
  }
}
