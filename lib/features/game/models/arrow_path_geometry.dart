import 'dart:math' as math;
import 'dart:ui' show Offset, Path, PathMetric;

import 'arrow_puzzle_models.dart';

/// Pure geometry helpers for building continuous rounded snake paths,
/// sampling a sliding `[startOffset, startOffset + bodyLength]` window along a
/// [PathMetric], and computing the arrowhead position + tangent rotation angle.
abstract final class ArrowPathGeometry {
  /// Builds a polyline [Path] with quadratic-bezier rounded 90-degree corners.
  static Path buildRoundedPolyline(List<Offset> pts, double cornerRadius) {
    final path = Path();
    if (pts.isEmpty) return path;
    path.moveTo(pts.first.dx, pts.first.dy);
    if (pts.length == 1) {
      path.lineTo(pts.first.dx, pts.first.dy);
      return path;
    }
    if (pts.length == 2) {
      path.lineTo(pts[1].dx, pts[1].dy);
      return path;
    }

    for (var i = 1; i < pts.length - 1; i++) {
      final p0 = pts[i - 1];
      final p1 = pts[i];
      final p2 = pts[i + 1];

      final vIn = p1 - p0;
      final vOut = p2 - p1;
      final lenIn = vIn.distance;
      final lenOut = vOut.distance;
      if (lenIn < 0.001 || lenOut < 0.001) continue;

      final uIn = vIn / lenIn;
      final uOut = vOut / lenOut;
      final r = math.min(cornerRadius, math.min(lenIn, lenOut) * 0.45);

      final before = p1 - uIn * r;
      final after = p1 + uOut * r;
      path.lineTo(before.dx, before.dy);
      path.quadraticBezierTo(p1.dx, p1.dy, after.dx, after.dy);
    }
    path.lineTo(pts.last.dx, pts.last.dy);
    return path;
  }

  /// Measures the total arc length of the continuous rounded path.
  static double pathLength(Path path) {
    final metrics = path.computeMetrics();
    var total = 0.0;
    for (final m in metrics) {
      total += m.length;
    }
    return total;
  }

  /// Appends a straight extension segment from `pts.last` along [direction] of
  /// length [exitExtension], producing one single continuous path for snake motion.
  static Path buildExtendedExitPath({
    required List<Offset> pts,
    required ArrowDirection direction,
    required double cornerRadius,
    required double exitExtension,
  }) {
    if (pts.isEmpty) return Path();
    final dirVec = Offset(direction.dx.toDouble(), direction.dy.toDouble());
    final extendedPts = <Offset>[...pts, pts.last + dirVec * exitExtension];
    return buildRoundedPolyline(extendedPts, cornerRadius);
  }

  /// Extracts the snake shaft window `[travelOffset, travelOffset + bodyLength]`
  /// along [extendedTrack] (trimming [headInset] from the tip so the stroke cap
  /// seats cleanly inside the triangle arrowhead) and returns the arrowhead tip
  /// anchor [headPos] plus tangent rotation [headAngle] in radians (`atan2(dy, dx)`).
  static ({Path? shaft, Offset headPos, double headAngle}) sampleWindowAndHead({
    required Path extendedTrack,
    required double travelOffset,
    required double bodyLength,
    double headInset = 0.0,
    double fallbackAngle = 0.0,
  }) {
    final metrics = extendedTrack.computeMetrics().toList();
    if (metrics.isEmpty) {
      return (shaft: null, headPos: Offset.zero, headAngle: fallbackAngle);
    }
    final PathMetric metric = metrics.first;
    final maxLen = metric.length;
    final start = travelOffset.clamp(0.0, maxLen);
    final end = (travelOffset + bodyLength).clamp(start, maxLen);

    final tangent = metric.getTangentForOffset(end);
    final headPos = tangent?.position ?? Offset.zero;
    final dirVec = tangent?.vector;
    final headAngle = (dirVec != null && dirVec.distanceSquared > 1e-6)
        ? math.atan2(dirVec.dy, dirVec.dx)
        : fallbackAngle;

    final shaftEnd = math.max(start, end - headInset);
    final shaft = shaftEnd > start + 0.25
        ? metric.extractPath(start, shaftEnd)
        : null;

    return (shaft: shaft, headPos: headPos, headAngle: headAngle);
  }

  /// Builds a filled triangle arrowhead pointing in [angleRadians] with
  /// softly rounded corners (no needle-sharp tip).
  static Path buildTriangleHead({
    required Offset headCenter,
    required double angleRadians,
    required double cellSize,
  }) {
    final dirVec = Offset(math.cos(angleRadians), math.sin(angleRadians));
    final perp = Offset(-dirVec.dy, dirVec.dx);
    final tip = headCenter + dirVec * (cellSize * 0.24);
    final baseCenter = headCenter - dirVec * (cellSize * 0.12);
    final halfWidth = cellSize * 0.20;

    final leftWing = baseCenter + perp * halfWidth;
    final rightWing = baseCenter - perp * halfWidth;

    return _roundedPolygon(
      <Offset>[tip, leftWing, rightWing],
      <double>[cellSize * 0.07, cellSize * 0.045, cellSize * 0.045],
    );
  }

  /// Closed polygon whose corners are rounded with quadratic curves: each
  /// corner is cut back by its radius along both edges and bridged through
  /// the original vertex.
  static Path _roundedPolygon(List<Offset> pts, List<double> radii) {
    final n = pts.length;
    final path = Path();
    for (var i = 0; i < n; i++) {
      final prev = pts[(i - 1 + n) % n];
      final cur = pts[i];
      final next = pts[(i + 1) % n];
      final toPrev = prev - cur;
      final toNext = next - cur;
      final r = math.min(
        radii[i],
        math.min(toPrev.distance, toNext.distance) * 0.45,
      );
      final a = cur + toPrev / toPrev.distance * r;
      final b = cur + toNext / toNext.distance * r;
      if (i == 0) {
        path.moveTo(a.dx, a.dy);
      } else {
        path.lineTo(a.dx, a.dy);
      }
      path.quadraticBezierTo(cur.dx, cur.dy, b.dx, b.dy);
    }
    return path..close();
  }
}
