import '../../core/services/storage_service.dart';
import '../game/data/world_catalog.dart';
import '../game/models/arrow_puzzle_models.dart';

/// A shareable "beat my time" code for one exact board.
///
/// Format: `AM-<mode><level|date><difficulty>-<seconds>`
/// - `AM-C42N-083`        Classic level 42, Normal, 83 s
/// - `AM-S412E-145`       Shapes level 412, Easy, 145 s
/// - `AM-D20261206H-090`  Daily Puzzle of 2026-12-06, Hard, 90 s
///
/// Boards are generated deterministically from level + difficulty (+ date),
/// so the friend plays exactly the same arrows.
class FriendChallengeCode {
  const FriendChallengeCode({
    required this.mode,
    required this.level,
    required this.difficulty,
    required this.seconds,
    this.dailyDate,
  });

  final GameMode mode;
  final int level;
  final GameDifficulty difficulty;
  final int seconds;
  final DateTime? dailyDate;

  static const int maxSeconds = 9999;

  static String _diffChar(GameDifficulty d) => switch (d) {
    GameDifficulty.easy => 'E',
    GameDifficulty.hard => 'H',
    _ => 'N',
  };

  static GameDifficulty? _diffFrom(String c) => switch (c) {
    'E' => GameDifficulty.easy,
    'N' => GameDifficulty.normal,
    'H' => GameDifficulty.hard,
    _ => null,
  };

  /// Whether boards of [mode] can be shared (seasonal events can't).
  static bool supports(GameMode mode) => mode != GameMode.event;

  String encode() {
    final secs = seconds.clamp(1, maxSeconds).toString().padLeft(3, '0');
    final d = _diffChar(difficulty);
    return switch (mode) {
      GameMode.normal => 'AM-C$level$d-$secs',
      GameMode.world => 'AM-S$level$d-$secs',
      GameMode.daily =>
        'AM-D${PlayerProgressState.dateKey(dailyDate ?? DateTime.now()).replaceAll('-', '')}$d-$secs',
      GameMode.event => throw StateError('Event boards cannot be shared'),
    };
  }

  /// Parses a code typed by the player (spaces/case ignored). Returns `null`
  /// for anything malformed or out of range.
  static FriendChallengeCode? parse(String raw) {
    final code = raw.trim().toUpperCase().replaceAll(' ', '');
    final m = RegExp(
      r'^AM-([CSD])(\d{1,8})([ENH])-(\d{1,4})$',
    ).firstMatch(code);
    if (m == null) return null;
    final kind = m.group(1)!;
    final number = m.group(2)!;
    final diff = _diffFrom(m.group(3)!);
    final secs = int.parse(m.group(4)!);
    if (diff == null || secs < 1) return null;

    if (kind == 'D') {
      if (number.length != 8) return null;
      final y = int.parse(number.substring(0, 4));
      final mo = int.parse(number.substring(4, 6));
      final d = int.parse(number.substring(6, 8));
      if (mo < 1 || mo > 12 || d < 1 || d > 31) return null;
      final date = DateTime(y, mo, d);
      if (date.month != mo || date.isAfter(DateTime.now())) return null;
      return FriendChallengeCode(
        mode: GameMode.daily,
        level: 0,
        difficulty: diff,
        seconds: secs,
        dailyDate: date,
      );
    }
    final level = int.parse(number);
    if (level < 1 || level > CategoryCatalog.totalLevels) return null;
    return FriendChallengeCode(
      mode: kind == 'C' ? GameMode.normal : GameMode.world,
      level: level,
      difficulty: diff,
      seconds: secs,
    );
  }

  static String formatTime(int seconds) {
    final m = seconds ~/ 60;
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}
