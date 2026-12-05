import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_animations.dart';
import '../../../core/theme/app_colors.dart';
import '../../shop/cosmetics_catalog.dart';
import '../../shop/shop_catalog.dart';
import '../data/world_catalog.dart';
import '../models/arrow_path_geometry.dart';
import '../models/arrow_puzzle_models.dart';

class _ExitingArrowAnim {
  _ExitingArrowAnim({
    required this.piece,
    required this.controller,
    required this.travelDistance,
  });

  final ArrowPiece piece;
  final AnimationController controller;
  final double travelDistance;
}

class _BlockedArrowAnim {
  _BlockedArrowAnim({required this.piece, required this.controller});

  final ArrowPiece piece;
  final AnimationController controller;
}

/// Interactive CustomPainter board featuring:
/// - Persistent `#C5CDD8` (`2px` radius) dot grid behind arrows
/// - Themed polyline snake arrows (`cellSize * 0.19`, rounded turns, triangle heads)
/// - Snake-trail escape (`Curves.easeIn`, `PathMetric.extractPath`, tangent-rotated head,
///   quick `80ms` pre-move scale pulse, NO fade-out, clipped only at screen/viewport edge,
///   independent multi-tap animations)
/// - Spring-lunge blocked animation (~0.3 cell toward blocker + spring back + red flash)
/// - Zoom/pan (`InteractiveViewer` `0.6x–3.0x`, `boundaryMargin: 120`, centered zoom-out,
///   250ms animated double-tap reset, exact inverse-matrix hit testing)
class PuzzleBoard extends StatefulWidget {
  const PuzzleBoard({
    super.key,
    required this.gameState,
    required this.onArrowAction,
    this.theme = const ArrowThemeDef(
      id: 'classic_navy',
      name: 'Classic Navy',
      coinCost: 0,
      primaryColor: AppColors.inkNavy,
    ),
    this.showDotGrid = true,
    this.showHintHighlight = true,
    this.resetZoomOnNewLevel = true,
    this.colorblindMode = false,
    this.onMotionSettled,
    this.revealItem,
    this.trail,
  });

  final GameState gameState;

  /// Shape whose full-colour art fills in behind the board as arrows clear
  /// (`null` = Classic board: a soft colour wash fills in instead).
  final ItemDef? revealItem;

  /// Equipped escape trail (`null` / `none` = no trail).
  final TrailDef? trail;
  final void Function(ArrowPiece piece, ArrowDirection? swipeDir) onArrowAction;
  final ArrowThemeDef theme;
  final bool showDotGrid;
  final bool showHintHighlight;
  final bool resetZoomOnNewLevel;
  final bool colorblindMode;
  final VoidCallback? onMotionSettled;

  @override
  State<PuzzleBoard> createState() => PuzzleBoardState();
}

class PuzzleBoardState extends State<PuzzleBoard>
    with TickerProviderStateMixin {
  static const double _outerFitMargin = 20.0;
  static const double _minScale = 0.6;
  static const double _maxScale = 3.0;
  static const double _boundaryMargin = 120.0;

  final TransformationController _transformController =
      TransformationController();
  late final AnimationController _zoomResetController;
  late final AnimationController _hintPulseController;

  final Map<String, _ExitingArrowAnim> _exiting = <String, _ExitingArrowAnim>{};
  final Map<String, _BlockedArrowAnim> _blocked = <String, _BlockedArrowAnim>{};

  Animation<Matrix4>? _zoomResetAnim;
  bool _applyingClamp = false;

  Size _viewportSize = Size.zero;
  Size _boardSize = Size.zero;
  double _cellSize = 32.0;

  List<ArrowPiece> _prevRemaining = const <ArrowPiece>[];
  int _lastBlockedNonce = 0;

  int _lastEmptyTapMs = 0;
  Offset? _lastEmptyTapPos;

  bool get hasActiveMotion => _exiting.isNotEmpty || _blocked.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _prevRemaining = widget.gameState.remainingArrows;
    _lastBlockedNonce = widget.gameState.blockedNonce;

    _transformController.addListener(_onTransformChanged);

    _zoomResetController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 250),
        )..addListener(() {
          final anim = _zoomResetAnim;
          if (anim != null) {
            _applyingClamp = true;
            _transformController.value = anim.value;
            _applyingClamp = false;
          }
        });

    _hintPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  /// Resolves the live screen coordinate of grid point [pt] under the active
  /// pan/zoom transform for launching key fly animations accurately.
  Offset? globalPositionForGridPoint(GridPoint pt) {
    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize || _cellSize <= 0) {
      return null;
    }
    final scenePt = Offset(
      _cellSize + pt.x * _cellSize,
      _cellSize + pt.y * _cellSize,
    );
    final viewportLocal = MatrixUtils.transformPoint(
      _transformController.value,
      scenePt,
    );
    return renderBox.localToGlobal(viewportLocal);
  }

  void resetZoom({bool animate = true}) {
    if (_viewportSize == Size.zero || _boardSize == Size.zero) return;
    final target = _centerFitMatrix();
    if (!animate) {
      _zoomResetController.stop();
      _applyingClamp = true;
      _transformController.value = target;
      _applyingClamp = false;
      return;
    }
    _zoomResetController.duration = AppAnimations.simplified(
      context,
      const Duration(milliseconds: 250),
      reduced: const Duration(milliseconds: 140),
    );
    _zoomResetAnim =
        Matrix4Tween(
          begin: _transformController.value.clone(),
          end: target,
        ).animate(
          CurvedAnimation(
            parent: _zoomResetController,
            curve: Curves.easeOutCubic,
          ),
        );
    _zoomResetController.forward(from: 0);
  }

  double _computeTravelDistance(ArrowPiece piece) {
    final pts = piece.waypoints
        .map(
          (p) =>
              Offset(_cellSize + p.x * _cellSize, _cellSize + p.y * _cellSize),
        )
        .toList();
    final bodyLen = ArrowPathGeometry.pathLength(
      ArrowPathGeometry.buildRoundedPolyline(pts, _cellSize * 0.24),
    );
    final vw = _viewportSize == Size.zero ? 420.0 : _viewportSize.width;
    final vh = _viewportSize == Size.zero ? 760.0 : _viewportSize.height;
    final diag = math.sqrt(vw * vw + vh * vh);
    return diag + bodyLen + _cellSize * 2.0;
  }

  Duration _escapeDurationFor(double travelDistance) {
    final safeCell = _cellSize <= 1.0 ? 28.0 : _cellSize;
    final cells = travelDistance / safeCell;
    final rawSlideMs =
        ((cells / AppDurations.arrowEscapeCellsPerSecond) * 1000.0).round();
    final slideMs = rawSlideMs.clamp(
      AppDurations.arrowEscapeMin.inMilliseconds,
      AppDurations.arrowEscapeMax.inMilliseconds,
    );
    final totalMs = AppDurations.arrowPulse.inMilliseconds + slideMs;
    return AppAnimations.simplified(
      context,
      Duration(milliseconds: totalMs),
      reduced: const Duration(milliseconds: 520),
    );
  }

  @override
  void didUpdateWidget(covariant PuzzleBoard oldWidget) {
    super.didUpdateWidget(oldWidget);

    final currIds = widget.gameState.remainingArrows.map((a) => a.id).toSet();
    final prevIds = _prevRemaining.map((a) => a.id).toSet();

    final isNewLevelOrReset =
        oldWidget.gameState.level.levelNumber !=
            widget.gameState.level.levelNumber ||
        (widget.gameState.moveHistory.isEmpty &&
            oldWidget.gameState.moveHistory.isNotEmpty);

    if (isNewLevelOrReset) {
      _clearActiveAnimations();
      _prevRemaining = widget.gameState.remainingArrows;
      _lastBlockedNonce = widget.gameState.blockedNonce;
      if (widget.resetZoomOnNewLevel) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) resetZoom(animate: false);
        });
      }
      return;
    }

    // Undo restores piece -> cancel any active exiting animation for it.
    for (final id in currIds) {
      _exiting.remove(id)?.controller.dispose();
    }

    // Spawn independent snake escape animations (supporting rapid multi-tap).
    for (final prevArrow in _prevRemaining) {
      if (!currIds.contains(prevArrow.id) &&
          prevIds.contains(prevArrow.id) &&
          !_exiting.containsKey(prevArrow.id)) {
        final dist = _computeTravelDistance(prevArrow);
        final ctrl = AnimationController(
          vsync: this,
          duration: _escapeDurationFor(dist),
        );
        _exiting[prevArrow.id] = _ExitingArrowAnim(
          piece: prevArrow,
          controller: ctrl,
          travelDistance: dist,
        );
        ctrl.addStatusListener((status) {
          if (status == AnimationStatus.completed && mounted) {
            setState(() {
              _exiting.remove(prevArrow.id)?.controller.dispose();
            });
            if (!hasActiveMotion) widget.onMotionSettled?.call();
          }
        });
        ctrl.forward();
      }
    }
    _prevRemaining = widget.gameState.remainingArrows;

    // Trigger blocked lunge + spring back on newly blocked tap.
    if (widget.gameState.blockedNonce != _lastBlockedNonce) {
      _lastBlockedNonce = widget.gameState.blockedNonce;
      final blockedId = widget.gameState.blockedArrowId;
      if (blockedId != null) {
        ArrowPiece? blockedPiece;
        for (final a in widget.gameState.remainingArrows) {
          if (a.id == blockedId) {
            blockedPiece = a;
            break;
          }
        }
        if (blockedPiece != null) {
          _blocked.remove(blockedId)?.controller.dispose();
          final ctrl = AnimationController(
            vsync: this,
            duration: AppAnimations.simplified(
              context,
              AppDurations.arrowBlockedSpring,
              reduced: const Duration(milliseconds: 260),
            ),
          );
          _blocked[blockedId] = _BlockedArrowAnim(
            piece: blockedPiece,
            controller: ctrl,
          );
          ctrl.addStatusListener((status) {
            if (status == AnimationStatus.completed && mounted) {
              setState(() {
                _blocked.remove(blockedId)?.controller.dispose();
              });
              if (!hasActiveMotion) widget.onMotionSettled?.call();
            }
          });
          ctrl.forward();
        }
      }
    }
  }

  void _clearActiveAnimations() {
    for (final entry in _exiting.values) {
      entry.controller.dispose();
    }
    _exiting.clear();
    for (final entry in _blocked.values) {
      entry.controller.dispose();
    }
    _blocked.clear();
  }

  Matrix4 _centerFitMatrix() {
    final tx = (_viewportSize.width - _boardSize.width) / 2.0;
    final ty = (_viewportSize.height - _boardSize.height) / 2.0;
    return Matrix4.translationValues(tx, ty, 0.0);
  }

  void _onTransformChanged() {
    if (_applyingClamp ||
        _viewportSize == Size.zero ||
        _boardSize == Size.zero) {
      return;
    }
    final m = _transformController.value;
    final rawScale = m.getMaxScaleOnAxis();
    final s = rawScale.clamp(_minScale, _maxScale);
    final tx = m.getTranslation().x;
    final ty = m.getTranslation().y;

    final sw = _boardSize.width * s;
    final sh = _boardSize.height * s;
    final vw = _viewportSize.width;
    final vh = _viewportSize.height;

    final double clampedX;
    if (sw <= vw - 32.0) {
      clampedX = (vw - sw) / 2.0;
    } else {
      final slackX = math.min(96.0, vw * 0.25);
      clampedX = tx.clamp(vw - sw - slackX, slackX);
    }

    final double clampedY;
    if (sh <= vh - 32.0) {
      clampedY = (vh - sh) / 2.0;
    } else {
      final slackY = math.min(96.0, vh * 0.25);
      clampedY = ty.clamp(vh - sh - slackY, slackY);
    }

    if ((clampedX - tx).abs() > 0.25 ||
        (clampedY - ty).abs() > 0.25 ||
        (s - rawScale).abs() > 0.001) {
      _applyingClamp = true;
      _transformController.value = Matrix4(
        s,
        0.0,
        0.0,
        0.0,
        0.0,
        s,
        0.0,
        0.0,
        0.0,
        0.0,
        1.0,
        0.0,
        clampedX,
        clampedY,
        0.0,
        1.0,
      );
      _applyingClamp = false;
    }
  }

  void _syncLayoutMetrics(Size viewport) {
    final cols = widget.gameState.level.cols;
    final rows = widget.gameState.level.rows;
    final availW = math.max(120.0, viewport.width - _outerFitMargin * 2.0);
    final availH = math.max(120.0, viewport.height - _outerFitMargin * 2.0);
    final cell = math.min(availW / (cols + 1), availH / (rows + 1));
    final bw = (cols + 1) * cell;
    final bh = (rows + 1) * cell;
    final nextBoard = Size(bw, bh);

    final hadViewport = _viewportSize != Size.zero;
    final boardChanged =
        (_boardSize.width - nextBoard.width).abs() > 0.5 ||
        (_boardSize.height - nextBoard.height).abs() > 0.5 ||
        (viewport.width - _viewportSize.width).abs() > 0.5 ||
        (viewport.height - _viewportSize.height).abs() > 0.5;

    _viewportSize = viewport;
    _boardSize = nextBoard;
    _cellSize = cell;

    if (!hadViewport && boardChanged) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) resetZoom(animate: false);
      });
    } else if (boardChanged) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _onTransformChanged();
      });
    }
  }

  ArrowPiece? _hitTestArrow(Offset viewportLocalPos) {
    if (_cellSize <= 0) return null;
    try {
      final inverse = Matrix4.inverted(_transformController.value);
      final scenePos = MatrixUtils.transformPoint(inverse, viewportLocalPos);
      final gx = (scenePos.dx - _cellSize) / _cellSize;
      final gy = (scenePos.dy - _cellSize) / _cellSize;

      const maxDistSq = 0.40 * 0.40;
      ArrowPiece? closest;
      var bestDist = maxDistSq;
      for (final arrow in widget.gameState.remainingArrows) {
        final d2 = arrow.distanceSquaredToGridPos(gx, gy);
        if (d2 <= bestDist) {
          bestDist = d2;
          closest = arrow;
        }
      }
      return closest;
    } catch (_) {
      return null;
    }
  }

  void _handleTapUp(TapUpDetails details) {
    final hit = _hitTestArrow(details.localPosition);
    if (hit != null) {
      _lastEmptyTapMs = 0;
      _lastEmptyTapPos = null;
      widget.onArrowAction(hit, null);
      return;
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final prevPos = _lastEmptyTapPos;
    if (nowMs - _lastEmptyTapMs <= 300 &&
        prevPos != null &&
        (details.localPosition - prevPos).distance <= 38.0) {
      _lastEmptyTapMs = 0;
      _lastEmptyTapPos = null;
      resetZoom(animate: true);
    } else {
      _lastEmptyTapMs = nowMs;
      _lastEmptyTapPos = details.localPosition;
    }
  }

  @override
  void dispose() {
    _clearActiveAnimations();
    _transformController.removeListener(_onTransformChanged);
    _transformController.dispose();
    _zoomResetController.dispose();
    _hintPulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewport = Size(constraints.maxWidth, constraints.maxHeight);
        _syncLayoutMetrics(viewport);

        final repaint = Listenable.merge(<Listenable>[
          _hintPulseController,
          ..._exiting.values.map((e) => e.controller),
          ..._blocked.values.map((b) => b.controller),
        ]);

        // Only clip at the outer viewport/screen edge so escaping snakes leave
        // the board smoothly without board-edge clipping.
        return ClipRect(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTapUp: _handleTapUp,
            child: InteractiveViewer(
              transformationController: _transformController,
              minScale: _minScale,
              maxScale: _maxScale,
              boundaryMargin: const EdgeInsets.all(_boundaryMargin),
              constrained: false,
              panEnabled: true,
              scaleEnabled: true,
              clipBehavior: Clip.none,
              child: SizedBox(
                width: _boardSize.width,
                height: _boardSize.height,
                child: RepaintBoundary(
                  child: CustomPaint(
                    size: _boardSize,
                    painter: _ArrowBoardPainter(
                      gameState: widget.gameState,
                      exiting: _exiting.values.toList(growable: false),
                      blocked: Map<String, _BlockedArrowAnim>.from(_blocked),
                      hintPulse: _hintPulseController.value,
                      cellSize: _cellSize,
                      theme: widget.theme,
                      showDotGrid: widget.showDotGrid,
                      showHintHighlight: widget.showHintHighlight,
                      colorblindMode: widget.colorblindMode,
                      revealItem: widget.revealItem,
                      trail: widget.trail,
                      repaint: repaint,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ArrowBoardPainter extends CustomPainter {
  _ArrowBoardPainter({
    required this.gameState,
    required this.exiting,
    required this.blocked,
    required this.hintPulse,
    required this.cellSize,
    required this.theme,
    required this.showDotGrid,
    required this.showHintHighlight,
    this.colorblindMode = false,
    this.revealItem,
    this.trail,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final GameState gameState;
  final List<_ExitingArrowAnim> exiting;
  final Map<String, _BlockedArrowAnim> blocked;
  final double hintPulse;
  final double cellSize;
  final ArrowThemeDef theme;
  final bool showDotGrid;
  final bool showHintHighlight;
  final bool colorblindMode;
  final ItemDef? revealItem;
  final TrailDef? trail;

  Offset _dotPos(int gx, int gy) {
    return Offset(cellSize + gx * cellSize, cellSize + gy * cellSize);
  }

  Shader? _themeShaderForPoints(List<Offset> pts) {
    final gradColors = theme.gradientColors;
    if (gradColors == null || gradColors.length < 2 || pts.isEmpty) {
      return null;
    }
    var minX = double.infinity;
    var minY = double.infinity;
    var maxX = -double.infinity;
    var maxY = -double.infinity;
    for (final p in pts) {
      if (p.dx < minX) minX = p.dx;
      if (p.dy < minY) minY = p.dy;
      if (p.dx > maxX) maxX = p.dx;
      if (p.dy > maxY) maxY = p.dy;
    }
    final rect = Rect.fromLTRB(
      minX - cellSize * 0.2,
      minY - cellSize * 0.2,
      maxX + cellSize * 0.2,
      maxY + cellSize * 0.2,
    );
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: gradColors,
    ).createShader(rect);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cols = gameState.level.cols;
    final rows = gameState.level.rows;

    // 0. Colour fill reveal: the picture behind the board fills in as
    //    arrows are cleared.
    _drawColourReveal(canvas, cols, rows);

    // 1. Light grey-blue dot grid (#C5CDD8, r = 2px) ONLY on active masked cells.
    if (showDotGrid) {
      final dotPaint = Paint()
        ..color = AppColors.gridDot
        ..style = PaintingStyle.fill;
      for (var y = 0; y < rows; y++) {
        for (var x = 0; x < cols; x++) {
          if (gameState.level.isCellActive(x, y)) {
            canvas.drawCircle(_dotPos(x, y), 2.0, dotPaint);
          }
        }
      }
    }

    // 2. Remaining stationary or blocked-springing arrows.
    final activeHintId = showHintHighlight ? gameState.hintArrowId : null;
    final pathIds = gameState.pathHintIds;
    for (final arrow in gameState.remainingArrows) {
      final isHint = activeHintId == arrow.id || pathIds.contains(arrow.id);
      final blockedAnim = blocked[arrow.id];
      if (blockedAnim != null &&
          blockedAnim.controller.value > 0 &&
          blockedAnim.controller.value < 1) {
        _drawBlockedSpringArrow(
          canvas: canvas,
          piece: arrow,
          progress: blockedAnim.controller.value,
          glowHint: isHint,
        );
      } else {
        _drawStaticPolylineArrow(
          canvas: canvas,
          piece: arrow,
          glowHint: isHint,
        );
      }
    }

    // 3. Uncollected golden key anchored on its arrow's grid point.
    final keyPoint = gameState.level.keyGridPoint;
    if (keyPoint != null && !gameState.keyCollected) {
      var keyPos = _dotPos(keyPoint.x, keyPoint.y);
      final blockedAnim = blocked[gameState.level.keyArrowId];
      if (blockedAnim != null &&
          blockedAnim.controller.value > 0 &&
          blockedAnim.controller.value < 1) {
        final arrow = blockedAnim.piece;
        final lunge = _blockedLungeDistance(blockedAnim.controller.value);
        keyPos += Offset(
          arrow.direction.dx * lunge,
          arrow.direction.dy * lunge,
        );
      }
      _drawBoardKey(canvas, keyPos, cellSize * 0.44);
    }

    // 4. Escaping snake arrows (80ms scale pulse -> easeIn PathMetric slide off screen).
    for (final anim in exiting) {
      _drawExitingSnakeArrow(canvas, anim);
    }

    // 5. "Show path" booster: numbered badges on the next safe arrows.
    for (var i = 0; i < pathIds.length; i++) {
      final arrow = gameState.remainingArrows
          .where((a) => a.id == pathIds[i])
          .firstOrNull;
      if (arrow == null) continue;
      _drawPathBadge(canvas, arrow, i + 1);
    }
  }

  double _blockedLungeDistance(double t) {
    // Forward 0.30 cell in 200ms, then springs back over 250ms (450ms total).
    final lungeFrac =
        AppDurations.arrowBlockedLunge.inMilliseconds /
        AppDurations.arrowBlockedSpring.inMilliseconds;
    if (t < lungeFrac) {
      return Curves.easeOut.transform(t / lungeFrac) * (cellSize * 0.30);
    }
    final sp = ((t - lungeFrac) / (1.0 - lungeFrac)).clamp(0.0, 1.0);
    // Smooth spring overshoot & settle cleanly at 0 along trail.
    final springCurve = 1.0 - Curves.easeOutBack.transform(sp);
    return math.max(0.0, cellSize * 0.30 * springCurve);
  }

  void _drawBlockedSpringArrow({
    required Canvas canvas,
    required ArrowPiece piece,
    required double progress,
    required bool glowHint,
  }) {
    final pts = piece.waypoints.map((p) => _dotPos(p.x, p.y)).toList();
    if (pts.isEmpty) return;

    final basePath = ArrowPathGeometry.buildRoundedPolyline(
      pts,
      cellSize * 0.24,
    );
    final bodyLength = ArrowPathGeometry.pathLength(basePath);
    final extended = ArrowPathGeometry.buildExtendedExitPath(
      pts: pts,
      direction: piece.direction,
      cornerRadius: cellSize * 0.24,
      exitExtension: cellSize * 0.6,
    );

    final lunge = _blockedLungeDistance(progress);
    final sampled = ArrowPathGeometry.sampleWindowAndHead(
      extendedTrack: extended,
      travelOffset: lunge,
      bodyLength: bodyLength,
      headInset: cellSize * 0.06,
      fallbackAngle: math.atan2(
        piece.direction.dy.toDouble(),
        piece.direction.dx.toDouble(),
      ),
    );

    final flashT = (1.0 - progress).clamp(0.0, 1.0);
    final flashColor = Color.lerp(
      theme.primaryColor,
      AppColors.blockedRed,
      flashT < 0.7 ? 1.0 : (1.0 - (progress - 0.3) / 0.7).clamp(0.0, 1.0),
    )!;

    final strokeWidth = (cellSize * 0.19).clamp(3.2, 15.0);
    if (sampled.shaft != null) {
      if (glowHint) {
        _drawHintHalo(canvas, sampled.shaft!, strokeWidth);
      }
      if (colorblindMode) {
        _drawDashedHighlight(
          canvas,
          sampled.shaft!,
          strokeWidth + 4.5,
          AppColors.blockedRed.withValues(alpha: 0.85),
        );
      }
      final paint = Paint()
        ..color = flashColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(sampled.shaft!, paint);
    }

    final tri = ArrowPathGeometry.buildTriangleHead(
      headCenter: sampled.headPos,
      angleRadians: sampled.headAngle,
      cellSize: cellSize,
    );
    canvas.drawPath(
      tri,
      Paint()
        ..color = flashColor
        ..style = PaintingStyle.fill,
    );
    if (colorblindMode) {
      _drawBlockedXMarker(canvas, sampled.headPos, cellSize * 0.34);
    }
  }

  void _drawStaticPolylineArrow({
    required Canvas canvas,
    required ArrowPiece piece,
    required bool glowHint,
    Color? overrideColor,
  }) {
    final pts = piece.waypoints.map((p) => _dotPos(p.x, p.y)).toList();
    if (pts.isEmpty) return;

    final strokeWidth = (cellSize * 0.19).clamp(3.2, 15.0);
    final dirVec = Offset(
      piece.direction.dx.toDouble(),
      piece.direction.dy.toDouble(),
    );

    final shaftPts = List<Offset>.from(pts);
    if (shaftPts.length >= 2) {
      shaftPts[shaftPts.length - 1] = pts.last - dirVec * (cellSize * 0.06);
    }
    final shaftPath = ArrowPathGeometry.buildRoundedPolyline(
      shaftPts,
      cellSize * 0.24,
    );
    final shader = overrideColor == null ? _themeShaderForPoints(pts) : null;
    final fillCol = overrideColor ?? theme.primaryColor;

    if (glowHint) {
      _drawHintHalo(canvas, shaftPath, strokeWidth);
    }

    final shaftPaint = Paint()
      ..color = fillCol
      ..shader = shader
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(shaftPath, shaftPaint);

    final headAngle = math.atan2(dirVec.dy, dirVec.dx);
    final tri = ArrowPathGeometry.buildTriangleHead(
      headCenter: pts.last,
      angleRadians: headAngle,
      cellSize: cellSize,
    );
    if (glowHint) {
      canvas.drawPath(
        tri,
        Paint()
          ..color = AppColors.hintGlow.withValues(
            alpha: 0.34 + 0.22 * hintPulse,
          )
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6.0
          ..strokeJoin = StrokeJoin.round,
      );
    }
    canvas.drawPath(
      tri,
      Paint()
        ..color = fillCol
        ..shader = shader
        ..style = PaintingStyle.fill,
    );
  }

  void _drawExitingSnakeArrow(Canvas canvas, _ExitingArrowAnim anim) {
    final piece = anim.piece;
    final totalMs = math.max(
      1,
      anim.controller.duration?.inMilliseconds ?? 450,
    );
    final pulseFrac = (AppDurations.arrowPulse.inMilliseconds / totalMs).clamp(
      0.08,
      0.28,
    );
    final t = anim.controller.value;

    final pts = piece.waypoints.map((p) => _dotPos(p.x, p.y)).toList();
    if (pts.isEmpty) return;

    // Quick 80ms scale pulse right before snake movement starts.
    if (t < pulseFrac) {
      final p = t / pulseFrac;
      final scale = 1.0 + 0.12 * math.sin(p * math.pi);
      final center = _centroid(pts);
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.scale(scale);
      canvas.translate(-center.dx, -center.dy);
      _drawStaticPolylineArrow(canvas: canvas, piece: piece, glowHint: false);
      canvas.restore();
      return;
    }

    final slideT = AppCurves.arrowOut.transform(
      ((t - pulseFrac) / (1.0 - pulseFrac)).clamp(0.0, 1.0),
    );
    final basePath = ArrowPathGeometry.buildRoundedPolyline(
      pts,
      cellSize * 0.24,
    );
    final bodyLength = ArrowPathGeometry.pathLength(basePath);
    final extendedTrack = ArrowPathGeometry.buildExtendedExitPath(
      pts: pts,
      direction: piece.direction,
      cornerRadius: cellSize * 0.24,
      exitExtension: anim.travelDistance,
    );

    final travelOffset = slideT * anim.travelDistance;
    _drawTrail(canvas, extendedTrack, travelOffset, anim.controller.value);
    final sampled = ArrowPathGeometry.sampleWindowAndHead(
      extendedTrack: extendedTrack,
      travelOffset: travelOffset,
      bodyLength: bodyLength,
      headInset: cellSize * 0.06,
      fallbackAngle: math.atan2(
        piece.direction.dy.toDouble(),
        piece.direction.dx.toDouble(),
      ),
    );

    // No fade-out: solid snake travels cleanly off screen along PathMetric.
    final strokeWidth = (cellSize * 0.19).clamp(3.2, 15.0);
    final shaderRect =
        sampled.shaft?.getBounds().inflate(cellSize * 0.2) ??
        Rect.fromCircle(center: sampled.headPos, radius: cellSize * 0.6);
    final shader = theme.isGradient
        ? LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: theme.gradientColors!,
          ).createShader(shaderRect)
        : null;

    if (sampled.shaft != null) {
      final shaftPaint = Paint()
        ..color = theme.primaryColor
        ..shader = shader
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(sampled.shaft!, shaftPaint);
    }

    final tri = ArrowPathGeometry.buildTriangleHead(
      headCenter: sampled.headPos,
      angleRadians: sampled.headAngle,
      cellSize: cellSize,
    );
    canvas.drawPath(
      tri,
      Paint()
        ..color = theme.primaryColor
        ..shader = shader
        ..style = PaintingStyle.fill,
    );
  }

  void _drawHintHalo(Canvas canvas, Path path, double strokeWidth) {
    final glowPaint = Paint()
      ..color = AppColors.hintGlow.withValues(alpha: 0.26 + 0.22 * hintPulse)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth + 6.5 + 3.0 * hintPulse
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, glowPaint);
    if (colorblindMode) {
      _drawDashedHighlight(
        canvas,
        path,
        strokeWidth + 3.5,
        AppColors.goldKeyBottom.withValues(alpha: 0.65 + 0.35 * hintPulse),
      );
    }
  }

  void _drawDashedHighlight(
    Canvas canvas,
    Path path,
    double width,
    Color color,
  ) {
    final dashPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width * 0.5
      ..strokeCap = StrokeCap.round;
    final dashLen = math.max(4.0, cellSize * 0.22);
    final gapLen = math.max(3.0, cellSize * 0.18);
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        final end = math.min(metric.length, d + dashLen);
        canvas.drawPath(metric.extractPath(d, end), dashPaint);
        d += dashLen + gapLen;
      }
    }
  }

  void _drawBlockedXMarker(Canvas canvas, Offset center, double radius) {
    final bgPaint = Paint()
      ..color = AppColors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius * 0.9, bgPaint);
    final ringPaint = Paint()
      ..color = AppColors.blockedRed
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawCircle(center, radius * 0.9, ringPaint);
    final r = radius * 0.46;
    canvas.drawLine(center + Offset(-r, -r), center + Offset(r, r), ringPaint);
    canvas.drawLine(center + Offset(r, -r), center + Offset(-r, r), ringPaint);
  }

  Offset _centroid(List<Offset> pts) {
    var sx = 0.0;
    var sy = 0.0;
    for (final p in pts) {
      sx += p.dx;
      sy += p.dy;
    }
    return Offset(sx / pts.length, sy / pts.length);
  }

  void _drawBoardKey(Canvas canvas, Offset center, double radius) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-0.35);

    final haloPaint = Paint()
      ..color = AppColors.white.withValues(alpha: 0.92)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset.zero, radius * 0.95, haloPaint);

    final outlinePaint = Paint()
      ..color = const Color(0xFFB36300)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawCircle(Offset.zero, radius * 0.95, outlinePaint);

    final goldPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [AppColors.goldKeyTop, AppColors.goldKeyBottom],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: radius))
      ..style = PaintingStyle.fill;

    final bowCenter = Offset(-radius * 0.26, 0);
    final bowR = radius * 0.34;
    canvas.drawCircle(bowCenter, bowR, goldPaint);
    canvas.drawCircle(
      bowCenter,
      bowR,
      Paint()
        ..color = const Color(0xFF9C4E00)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    canvas.drawCircle(bowCenter, bowR * 0.40, Paint()..color = AppColors.white);

    final bladeRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        bowCenter.dx + bowR * 0.7,
        -radius * 0.11,
        radius * 0.85,
        radius * 0.22,
      ),
      const Radius.circular(2),
    );
    canvas.drawRRect(bladeRect, goldPaint);
    canvas.drawRRect(
      bladeRect,
      Paint()
        ..color = const Color(0xFF9C4E00)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );

    final teethPaint = Paint()
      ..color = AppColors.goldKeyBottom
      ..style = PaintingStyle.fill;
    canvas.drawRect(
      Rect.fromLTWH(radius * 0.24, radius * 0.08, radius * 0.14, radius * 0.22),
      teethPaint,
    );
    canvas.drawRect(
      Rect.fromLTWH(radius * 0.45, radius * 0.08, radius * 0.14, radius * 0.17),
      teethPaint,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ArrowBoardPainter oldDelegate) {
    return oldDelegate.gameState != gameState ||
        oldDelegate.exiting.length != exiting.length ||
        oldDelegate.blocked.length != blocked.length ||
        oldDelegate.theme.id != theme.id ||
        oldDelegate.cellSize != cellSize ||
        oldDelegate.showDotGrid != showDotGrid ||
        oldDelegate.showHintHighlight != showHintHighlight ||
        oldDelegate.colorblindMode != colorblindMode ||
        oldDelegate.revealItem != revealItem ||
        oldDelegate.trail?.id != trail?.id;
  }

  // ------------------------------------------------------------ reveal

  /// Per-board cache of the pattern built from the active dots.
  static final Expando<_RevealCells> _revealCache = Expando<_RevealCells>();

  /// Shape levels only. The pattern is built from the board's own active
  /// dots (rounded tiles that merge into one soft silhouette), so every arrow
  /// and arrowhead always sits inside it. Each tile takes the colour of the
  /// shape's picture at that spot and fades in as arrows are cleared.
  /// Classic boards get no background.
  void _drawColourReveal(Canvas canvas, int cols, int rows) {
    final item = revealItem;
    final level = gameState.level;
    final total = level.arrows.length;
    if (item == null || total == 0) return;
    final cleared = 1.0 - gameState.remainingArrows.length / total;

    final cells = _revealCache[level] ??= _RevealCells.build(level, item);
    final pad = cellSize * 0.12;
    final half = cellSize * 0.5 + pad;
    final radius = Radius.circular(cellSize * 0.42);

    // Soft silhouette: one path of overlapping rounded tiles (non-zero fill,
    // so overlaps never darken).
    final silhouette = Path();
    for (final c in cells.points) {
      silhouette.addRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: _dotPos(c.x, c.y),
            width: half * 2,
            height: half * 2,
          ),
          radius,
        ),
      );
    }
    canvas.drawPath(
      silhouette,
      Paint()..color = AppColors.purpleBorder.withValues(alpha: 0.13),
    );

    if (cleared <= 0) return;
    final alpha = (0.12 + cleared * 0.50).clamp(0.0, 0.62);
    // One merged path per colour (non-zero fill) so tiles never show seams.
    final byColor = <Color, Path>{};
    for (var i = 0; i < cells.points.length; i++) {
      final c = cells.points[i];
      (byColor[cells.colors[i]] ??= Path()).addRect(
        Rect.fromCenter(
          center: _dotPos(c.x, c.y),
          width: cellSize + 0.5,
          height: cellSize + 0.5,
        ),
      );
    }
    canvas.save();
    canvas.clipPath(silhouette);
    for (final e in byColor.entries) {
      canvas.drawPath(e.value, Paint()..color = e.key.withValues(alpha: alpha));
    }
    canvas.restore();
  }

  // ------------------------------------------------------------- trails

  void _drawTrail(Canvas canvas, Path track, double travelOffset, double t) {
    final def = trail;
    if (def == null || def.style == TrailStyle.none || travelOffset <= 0) {
      return;
    }
    final metrics = track.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final metric = metrics.first;
    final trailLen = cellSize * 3.2;
    final start = math.max(0.0, travelOffset - trailLen);
    final end = travelOffset;
    if (end - start < 1) return;
    final fadeOut = (1.0 - t).clamp(0.0, 1.0) * 0.6 + 0.4;
    const samples = 7;

    Offset? at(double d) => metric.getTangentForOffset(d)?.position;

    switch (def.style) {
      case TrailStyle.none:
        return;
      case TrailStyle.rainbow:
      case TrailStyle.comet:
        const segs = 8;
        for (var i = 0; i < segs; i++) {
          final a = start + (end - start) * i / segs;
          final b = start + (end - start) * (i + 1) / segs;
          final k = (i + 1) / segs; // 0 = oldest, 1 = newest
          final seg = metric.extractPath(a, b);
          final color = def.style == TrailStyle.rainbow
              ? def.colors[i % def.colors.length]
              : Color.lerp(def.colors.last, def.colors.first, k)!;
          final paint = Paint()
            ..color = color.withValues(alpha: (0.15 + 0.6 * k) * fadeOut)
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth =
                cellSize *
                (def.style == TrailStyle.comet ? 0.10 + 0.22 * k : 0.20);
          if (def.style == TrailStyle.comet) {
            paint.maskFilter = MaskFilter.blur(
              BlurStyle.normal,
              cellSize * 0.06,
            );
          }
          canvas.drawPath(seg, paint);
        }
      case TrailStyle.sparkle:
      case TrailStyle.bubbles:
      case TrailStyle.hearts:
        for (var i = 0; i < samples; i++) {
          final k = (i + 1) / samples;
          final p = at(start + (end - start) * i / (samples - 1));
          if (p == null) continue;
          // Small side wobble so particles don't sit in a straight line.
          final wobble =
              math.sin((i + travelOffset / cellSize) * 2.1) * cellSize * 0.14;
          final tan = metric
              .getTangentForOffset(start + (end - start) * i / (samples - 1))
              ?.vector;
          final normal = tan == null
              ? Offset.zero
              : Offset(-tan.dy, tan.dx) * wobble;
          final c = p + normal;
          final color = def.colors[i % def.colors.length].withValues(
            alpha: (0.2 + 0.7 * k) * fadeOut,
          );
          final r = cellSize * (0.05 + 0.08 * k);
          if (def.style == TrailStyle.sparkle) {
            _drawSparkle(canvas, c, r * 1.6, color);
          } else if (def.style == TrailStyle.bubbles) {
            canvas.drawCircle(
              c,
              r * 1.2,
              Paint()
                ..color = color
                ..style = PaintingStyle.stroke
                ..strokeWidth = math.max(1.0, cellSize * 0.035),
            );
          } else {
            _drawHeart(canvas, c, r * 1.5, color);
          }
        }
    }
  }

  void _drawSparkle(Canvas canvas, Offset c, double r, Color color) {
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final rad = i.isEven ? r : r * 0.35;
      final a = -math.pi / 2 + i * math.pi / 4;
      final pt = c + Offset(math.cos(a) * rad, math.sin(a) * rad);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    canvas.drawPath(path..close(), Paint()..color = color);
  }

  void _drawHeart(Canvas canvas, Offset c, double r, Color color) {
    final path = Path()
      ..moveTo(c.dx, c.dy + r * 0.8)
      ..cubicTo(
        c.dx - r * 1.4,
        c.dy - r * 0.2,
        c.dx - r * 0.5,
        c.dy - r * 1.2,
        c.dx,
        c.dy - r * 0.4,
      )
      ..cubicTo(
        c.dx + r * 0.5,
        c.dy - r * 1.2,
        c.dx + r * 1.4,
        c.dy - r * 0.2,
        c.dx,
        c.dy + r * 0.8,
      )
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  // -------------------------------------------------------- path badges

  void _drawPathBadge(Canvas canvas, ArrowPiece arrow, int number) {
    final cells = arrow.occupiedCells;
    final mid = cells[cells.length ~/ 2];
    final c = _dotPos(mid.x, mid.y);
    final r = cellSize * (0.30 + 0.03 * hintPulse);
    canvas.drawCircle(
      c + Offset(0, cellSize * 0.04),
      r,
      Paint()..color = const Color(0x33141B34),
    );
    canvas.drawCircle(c, r, Paint()..color = AppColors.pinkHintBtn);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.4, cellSize * 0.06),
    );
    final tp = TextPainter(
      text: TextSpan(
        text: '$number',
        style: TextStyle(
          color: Colors.white,
          fontSize: r * 1.2,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
  }
}

/// Active dots of a shape board and the picture colour at each one.
class _RevealCells {
  _RevealCells(this.points, this.colors);

  final List<GridPoint> points;
  final List<Color> colors;

  factory _RevealCells.build(ArrowLevel level, ItemDef item) {
    final cols = level.cols;
    final rows = level.rows;
    // Same mapping as ShapeDslRasterizer.rasterizeSolid (crop 0.09..0.91).
    final gw = math.max(1.0, (cols - 1).toDouble());
    final gh = math.max(1.0, (rows - 1).toDouble());
    final safeAspect = item.aspectRatio.clamp(0.55, 1.85);
    final scale = math.min(gw / safeAspect, gh);
    final boxW = safeAspect * scale;
    final boxH = scale;
    final ox = (gw - boxW) * 0.5;
    final oy = (gh - boxH) * 0.5;
    final solid = [
      for (final l in item.layers.reversed)
        if (l.inMask) l,
    ];

    Color colorAt(double ux, double uy) {
      for (final l in solid) {
        if (l.op.contains(ux, uy)) return l.color;
      }
      return item.primaryColor;
    }

    final points = <GridPoint>[];
    final colors = <Color>[];
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < cols; x++) {
        if (!level.isCellActive(x, y)) continue;
        final ux = 0.09 + (x - ox) / boxW * 0.82;
        final uy = 0.09 + (y - oy) / boxH * 0.82;
        var c = colorAt(ux, uy);
        // Edge dots just outside the drawn art: borrow a neighbour's colour.
        if (c == item.primaryColor) {
          const e = 0.035;
          for (final (dx, dy) in const [
            (e, 0.0),
            (-e, 0.0),
            (0.0, e),
            (0.0, -e),
          ]) {
            final n = colorAt(ux + dx, uy + dy);
            if (n != item.primaryColor) {
              c = n;
              break;
            }
          }
        }
        points.add(GridPoint(x, y));
        // Pastel tint keeps every arrow theme readable on top.
        colors.add(Color.lerp(c, Colors.white, 0.25)!);
      }
    }
    return _RevealCells(points, colors);
  }
}
