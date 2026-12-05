import 'dart:math' as math;

/// Cardinal arrow travel/pointing direction.
enum ArrowDirection {
  up(0, -1, 'up'),
  down(0, 1, 'down'),
  left(-1, 0, 'left'),
  right(1, 0, 'right');

  const ArrowDirection(this.dx, this.dy, this.wireName);

  final int dx;
  final int dy;
  final String wireName;

  static ArrowDirection fromString(String value) {
    return ArrowDirection.values.firstWhere(
      (d) => d.wireName == value.toLowerCase(),
      orElse: () => ArrowDirection.right,
    );
  }
}

/// Integer grid coordinate `(x = column, y = row)`.
class GridPoint {
  const GridPoint(this.x, this.y);

  final int x;
  final int y;

  @override
  bool operator ==(Object other) =>
      other is GridPoint && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);
}

/// A single orthogonal arrow piece on the puzzle board, defined by polyline
/// corner [waypoints] from tail to head plus its facing [direction].
class ArrowPiece {
  ArrowPiece({
    required this.id,
    required this.waypoints,
    required this.direction,
  }) : occupiedCells = _expandWaypoints(waypoints);

  factory ArrowPiece.fromJson(Map<String, dynamic> json) {
    final rawPts = json['points'] as List<dynamic>;
    final pts = rawPts
        .map((p) {
          final pair = p as List<dynamic>;
          return GridPoint((pair[0] as num).toInt(), (pair[1] as num).toInt());
        })
        .toList(growable: false);
    return ArrowPiece(
      id: json['id'] as String,
      waypoints: pts,
      direction: ArrowDirection.fromString(json['direction'] as String),
    );
  }

  final String id;
  final List<GridPoint> waypoints;
  final ArrowDirection direction;
  final List<GridPoint> occupiedCells;

  GridPoint get tail => waypoints.first;
  GridPoint get head => waypoints.last;

  static List<GridPoint> _expandWaypoints(List<GridPoint> pts) {
    if (pts.isEmpty) return const <GridPoint>[];
    final result = <GridPoint>[pts.first];
    for (var i = 1; i < pts.length; i++) {
      final prev = pts[i - 1];
      final next = pts[i];
      final sx = (next.x - prev.x).sign;
      final sy = (next.y - prev.y).sign;
      var cx = prev.x;
      var cy = prev.y;
      while (cx != next.x || cy != next.y) {
        if (cx != next.x) {
          cx += sx;
        } else if (cy != next.y) {
          cy += sy;
        }
        result.add(GridPoint(cx, cy));
      }
    }
    return List<GridPoint>.unmodifiable(result);
  }

  /// Minimum squared distance from a fractional grid point `(gx, gy)` to any
  /// segment of this arrow, used for forgiving touch hit-testing.
  double distanceSquaredToGridPos(double gx, double gy) {
    var best = double.infinity;
    for (var i = 0; i < waypoints.length - 1; i++) {
      final a = waypoints[i];
      final b = waypoints[i + 1];
      final d2 = _segmentDistSq(
        gx,
        gy,
        a.x.toDouble(),
        a.y.toDouble(),
        b.x.toDouble(),
        b.y.toDouble(),
      );
      if (d2 < best) best = d2;
    }
    if (waypoints.length == 1) {
      final p = waypoints.first;
      final dx = gx - p.x;
      final dy = gy - p.y;
      best = dx * dx + dy * dy;
    }
    return best;
  }

  static double _segmentDistSq(
    double px,
    double py,
    double ax,
    double ay,
    double bx,
    double by,
  ) {
    final abx = bx - ax;
    final aby = by - ay;
    final lenSq = abx * abx + aby * aby;
    if (lenSq == 0) {
      final dx = px - ax;
      final dy = py - ay;
      return dx * dx + dy * dy;
    }
    final t = (((px - ax) * abx + (py - ay) * aby) / lenSq).clamp(0.0, 1.0);
    final projX = ax + t * abx;
    final projY = ay + t * aby;
    final dx = px - projX;
    final dy = py - projY;
    return math.max(0.0, dx * dx + dy * dy);
  }
}

enum GameMode { normal, world, daily, event }

/// Complete puzzle board definition loaded from JSON or generated procedurally.
class ArrowLevel {
  const ArrowLevel({
    required this.levelNumber,
    required this.cols,
    required this.rows,
    required this.arrows,
    required this.coinReward,
    required this.baseScore,
    this.mode = GameMode.world,
    this.keyArrowId,
    this.mask,
  });

  factory ArrowLevel.fromJson(Map<String, dynamic> json) {
    final rawArrows = json['arrows'] as List<dynamic>;
    final rawMask = json['mask'] as String?;
    List<bool>? parsedMask;
    if (rawMask != null && rawMask.isNotEmpty) {
      parsedMask = rawMask.codeUnits
          .map((c) => c == 49) // '1' -> true, '0' -> false
          .toList(growable: false);
    }
    final modeStr = json['mode'] as String?;
    final parsedMode = switch (modeStr) {
      'normal' => GameMode.normal,
      'daily' => GameMode.daily,
      'event' => GameMode.event,
      _ => parsedMask == null ? GameMode.normal : GameMode.world,
    };
    return ArrowLevel(
      levelNumber: (json['level'] as num).toInt(),
      cols: (json['cols'] as num).toInt(),
      rows: (json['rows'] as num).toInt(),
      coinReward: (json['coinReward'] as num?)?.toInt() ?? 15,
      baseScore: (json['baseScore'] as num?)?.toInt() ?? 15200,
      mode: parsedMode,
      keyArrowId: json['keyArrowId'] as String?,
      mask: parsedMask,
      arrows: rawArrows
          .map((e) => ArrowPiece.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'level': levelNumber,
    'cols': cols,
    'rows': rows,
    'coinReward': coinReward,
    'baseScore': baseScore,
    'mode': mode.name,
    if (keyArrowId != null) 'keyArrowId': keyArrowId,
    if (mask != null) 'mask': mask!.map((b) => b ? '1' : '0').join(),
    'arrows': arrows
        .map(
          (a) => <String, dynamic>{
            'id': a.id,
            'points': a.waypoints.map((p) => <int>[p.x, p.y]).toList(),
            'direction': a.direction.wireName,
          },
        )
        .toList(),
  };

  final int levelNumber;
  final int cols;
  final int rows;
  final List<ArrowPiece> arrows;
  final int coinReward;
  final int baseScore;
  final GameMode mode;
  final String? keyArrowId;
  final List<bool>? mask;

  bool isCellActive(int x, int y) {
    if (x < 0 || x >= cols || y < 0 || y >= rows) return false;
    final m = mask;
    if (m == null || m.length != cols * rows) return true;
    return m[y * cols + x];
  }

  int get activeDotCount {
    final m = mask;
    if (m == null || m.length != cols * rows) return cols * rows;
    var count = 0;
    for (final b in m) {
      if (b) count++;
    }
    return count;
  }

  ArrowPiece? get keyArrow {
    if (keyArrowId == null) return null;
    for (final a in arrows) {
      if (a.id == keyArrowId) return a;
    }
    return null;
  }

  GridPoint? get keyGridPoint {
    final arrow = keyArrow;
    if (arrow == null || arrow.occupiedCells.isEmpty) return null;
    return arrow.occupiedCells[arrow.occupiedCells.length ~/ 2];
  }

  ArrowLevel withoutKey() {
    if (keyArrowId == null) return this;
    return ArrowLevel(
      levelNumber: levelNumber,
      cols: cols,
      rows: rows,
      arrows: arrows,
      coinReward: coinReward,
      baseScore: baseScore,
      mode: mode,
      keyArrowId: null,
      mask: mask,
    );
  }
}

enum GameStatus { playing, won, failed }

/// Snapshot of an escaped arrow move for Undo restoration.
class GameMoveRecord {
  const GameMoveRecord({required this.arrow, required this.scoreDelta});

  final ArrowPiece arrow;
  final int scoreDelta;
}

/// Live game state managed by [GameController].
class GameState {
  const GameState({
    required this.level,
    required this.remainingArrows,
    required this.moveHistory,
    required this.lives,
    this.maxLives = 3,
    required this.score,
    required this.status,
    required this.isDailyChallenge,
    this.mode = GameMode.world,
    this.hintArrowId,
    this.blockedArrowId,
    this.blockedNonce = 0,
    this.heartLossNonce = 0,
    this.usedAnyHint = false,
    this.keyCollected = false,
    this.keyCollectNonce = 0,
    this.lastCollectedKeyPoint,
    this.adRevivesUsed = 0,
    this.gemRevivesUsed = 0,
    this.totalHeartsLost = 0,
    this.hasRevived = false,
    this.reviveNonce = 0,
    this.adaptiveExtraHeart = false,
    this.adaptiveHelpShown = false,
    this.shieldActive = false,
    this.pathHintIds = const <String>[],
    this.tutorial = false,
  });

  final ArrowLevel level;
  final List<ArrowPiece> remainingArrows;
  final List<GameMoveRecord> moveHistory;
  final int lives;
  final int maxLives;
  final int score;
  final GameStatus status;
  final bool isDailyChallenge;
  final GameMode mode;
  final String? hintArrowId;
  final String? blockedArrowId;
  final int blockedNonce;
  final int heartLossNonce;
  final bool usedAnyHint;
  final bool keyCollected;
  final int keyCollectNonce;
  final GridPoint? lastCollectedKeyPoint;
  final int adRevivesUsed;
  final int gemRevivesUsed;
  final int totalHeartsLost;
  final bool hasRevived;
  final int reviveNonce;
  final bool adaptiveExtraHeart;
  final bool adaptiveHelpShown;

  /// Shield booster is armed: the next wrong tap costs no heart.
  final bool shieldActive;

  /// "Show path" booster: the next safe arrows to tap, in order.
  final List<String> pathHintIds;

  /// Guided first level: coach tips are shown and wrong taps cost no heart.
  final bool tutorial;

  /// Returns true if the straight ray ahead of [arrow]'s head contains no
  /// cells occupied by any other remaining arrow.
  bool isArrowFree(ArrowPiece arrow) {
    final occupied = <GridPoint>{};
    for (final other in remainingArrows) {
      if (other.id == arrow.id) continue;
      occupied.addAll(other.occupiedCells);
    }

    var cx = arrow.head.x + arrow.direction.dx;
    var cy = arrow.head.y + arrow.direction.dy;
    while (cx >= 0 && cx < level.cols && cy >= 0 && cy < level.rows) {
      if (occupied.contains(GridPoint(cx, cy))) {
        return false;
      }
      cx += arrow.direction.dx;
      cy += arrow.direction.dy;
    }
    return true;
  }

  Set<String> get freeArrowIds => {
    for (final a in remainingArrows)
      if (isArrowFree(a)) a.id,
  };

  ArrowPiece? findFirstFreeArrow() {
    for (final arrow in remainingArrows) {
      if (isArrowFree(arrow)) return arrow;
    }
    return null;
  }

  ArrowPiece? findFirstBlockedArrow() {
    for (final arrow in remainingArrows) {
      if (!isArrowFree(arrow)) return arrow;
    }
    return null;
  }

  /// Stars earned upon winning based on total hearts lost (0 lost = 3 stars,
  /// 1 lost = 2 stars, 2+ lost = 1 star). Revived wins and 5-fail adaptive
  /// +1 heart levels are capped at most 2 stars (never 3 stars).
  int get earnedStars {
    final lost = math.max(totalHeartsLost, maxLives - lives);
    var stars = lost <= 0 ? 3 : (lost == 1 ? 2 : 1);
    if ((hasRevived || adaptiveExtraHeart) && stars > 2) {
      stars = 2;
    }
    return stars;
  }

  /// Coin reward scaled proportionally by earned stars.
  int coinRewardForLives(int survivingLives) {
    final base = level.coinReward;
    final lost = (maxLives - survivingLives).clamp(0, maxLives);
    if (lost == 0) return base;
    if (lost == 1) return (base * 2 / 3).round().clamp(5, base);
    return (base / 3).round().clamp(3, base);
  }

  int get earnedCoinReward => coinRewardForLives(lives);

  GameState copyWith({
    ArrowLevel? level,
    List<ArrowPiece>? remainingArrows,
    List<GameMoveRecord>? moveHistory,
    int? lives,
    int? maxLives,
    int? score,
    GameStatus? status,
    bool? isDailyChallenge,
    GameMode? mode,
    String? hintArrowId,
    bool clearHint = false,
    String? blockedArrowId,
    int? blockedNonce,
    int? heartLossNonce,
    bool? usedAnyHint,
    bool? keyCollected,
    int? keyCollectNonce,
    GridPoint? lastCollectedKeyPoint,
    int? adRevivesUsed,
    int? gemRevivesUsed,
    int? totalHeartsLost,
    bool? hasRevived,
    int? reviveNonce,
    bool? adaptiveExtraHeart,
    bool? adaptiveHelpShown,
    bool? shieldActive,
    List<String>? pathHintIds,
    bool? tutorial,
  }) {
    return GameState(
      level: level ?? this.level,
      remainingArrows: remainingArrows ?? this.remainingArrows,
      moveHistory: moveHistory ?? this.moveHistory,
      lives: lives ?? this.lives,
      maxLives: maxLives ?? this.maxLives,
      score: score ?? this.score,
      status: status ?? this.status,
      isDailyChallenge: isDailyChallenge ?? this.isDailyChallenge,
      mode: mode ?? this.mode,
      hintArrowId: clearHint ? null : (hintArrowId ?? this.hintArrowId),
      blockedArrowId: blockedArrowId ?? this.blockedArrowId,
      blockedNonce: blockedNonce ?? this.blockedNonce,
      heartLossNonce: heartLossNonce ?? this.heartLossNonce,
      usedAnyHint: usedAnyHint ?? this.usedAnyHint,
      keyCollected: keyCollected ?? this.keyCollected,
      keyCollectNonce: keyCollectNonce ?? this.keyCollectNonce,
      lastCollectedKeyPoint:
          lastCollectedKeyPoint ?? this.lastCollectedKeyPoint,
      adRevivesUsed: adRevivesUsed ?? this.adRevivesUsed,
      gemRevivesUsed: gemRevivesUsed ?? this.gemRevivesUsed,
      totalHeartsLost: totalHeartsLost ?? this.totalHeartsLost,
      hasRevived: hasRevived ?? this.hasRevived,
      reviveNonce: reviveNonce ?? this.reviveNonce,
      adaptiveExtraHeart: adaptiveExtraHeart ?? this.adaptiveExtraHeart,
      adaptiveHelpShown: adaptiveHelpShown ?? this.adaptiveHelpShown,
      shieldActive: shieldActive ?? this.shieldActive,
      pathHintIds: pathHintIds ?? this.pathHintIds,
      tutorial: tutorial ?? this.tutorial,
    );
  }
}
