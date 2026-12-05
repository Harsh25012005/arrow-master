import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Vector silhouette & illustration primitive in normalized unit-box coordinates
/// `(x, y) in [0.0, 1.0]^2` (top-left `(0, 0)` -> bottom-right `(1, 1)`).
sealed class ShapeOp {
  const ShapeOp();

  /// Returns `true` if normalized point `(x, y)` lies inside this primitive.
  bool contains(double x, double y);

  /// Adds this vector shape to [path] scaled inside [bounds].
  void addToPath(Path path, Rect bounds);
}

class CircleOp extends ShapeOp {
  const CircleOp(this.cx, this.cy, this.r);

  final double cx;
  final double cy;
  final double r;

  @override
  bool contains(double x, double y) {
    final dx = x - cx;
    final dy = y - cy;
    return dx * dx + dy * dy <= r * r + 1e-6;
  }

  @override
  void addToPath(Path path, Rect bounds) {
    final rx = r * bounds.width;
    final ry = r * bounds.height;
    path.addOval(
      Rect.fromCenter(
        center: Offset(
          bounds.left + cx * bounds.width,
          bounds.top + cy * bounds.height,
        ),
        width: rx * 2,
        height: ry * 2,
      ),
    );
  }
}

class EllipseOp extends ShapeOp {
  const EllipseOp(this.cx, this.cy, this.rx, this.ry, {this.angleRad = 0.0});

  final double cx;
  final double cy;
  final double rx;
  final double ry;
  final double angleRad;

  @override
  bool contains(double x, double y) {
    var dx = x - cx;
    var dy = y - cy;
    if (angleRad != 0.0) {
      final c = math.cos(-angleRad);
      final s = math.sin(-angleRad);
      final nx = dx * c - dy * s;
      final ny = dx * s + dy * c;
      dx = nx;
      dy = ny;
    }
    final ux = dx / (rx <= 1e-6 ? 1e-6 : rx);
    final uy = dy / (ry <= 1e-6 ? 1e-6 : ry);
    return ux * ux + uy * uy <= 1.0 + 1e-6;
  }

  @override
  void addToPath(Path path, Rect bounds) {
    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: rx * 2 * bounds.width,
      height: ry * 2 * bounds.height,
    );
    final p = Path()..addOval(rect);
    final m = Matrix4.identity()
      ..translateByDouble(
        bounds.left + cx * bounds.width,
        bounds.top + cy * bounds.height,
        0.0,
        1.0,
      )
      ..rotateZ(angleRad);
    path.addPath(p.transform(m.storage), Offset.zero);
  }
}

class RectOp extends ShapeOp {
  const RectOp(this.x, this.y, this.w, this.h, {this.angleRad = 0.0});

  final double x;
  final double y;
  final double w;
  final double h;
  final double angleRad;

  @override
  bool contains(double px, double py) {
    if (angleRad == 0.0) {
      return px >= x - 1e-6 &&
          px <= x + w + 1e-6 &&
          py >= y - 1e-6 &&
          py <= y + h + 1e-6;
    }
    final cx = x + w * 0.5;
    final cy = y + h * 0.5;
    final c = math.cos(-angleRad);
    final s = math.sin(-angleRad);
    final dx = px - cx;
    final dy = py - cy;
    final lx = dx * c - dy * s;
    final ly = dx * s + dy * c;
    return lx.abs() <= w * 0.5 + 1e-6 && ly.abs() <= h * 0.5 + 1e-6;
  }

  @override
  void addToPath(Path path, Rect bounds) {
    final rw = w * bounds.width;
    final rh = h * bounds.height;
    if (angleRad == 0.0) {
      path.addRect(
        Rect.fromLTWH(
          bounds.left + x * bounds.width,
          bounds.top + y * bounds.height,
          rw,
          rh,
        ),
      );
      return;
    }
    final p = Path()
      ..addRect(Rect.fromCenter(center: Offset.zero, width: rw, height: rh));
    final m = Matrix4.identity()
      ..translateByDouble(
        bounds.left + (x + w * 0.5) * bounds.width,
        bounds.top + (y + h * 0.5) * bounds.height,
        0.0,
        1.0,
      )
      ..rotateZ(angleRad);
    path.addPath(p.transform(m.storage), Offset.zero);
  }
}

class RRectOp extends ShapeOp {
  const RRectOp(this.x, this.y, this.w, this.h, this.radius);

  final double x;
  final double y;
  final double w;
  final double h;
  final double radius;

  @override
  bool contains(double px, double py) {
    if (px < x - 1e-6 ||
        px > x + w + 1e-6 ||
        py < y - 1e-6 ||
        py > y + h + 1e-6) {
      return false;
    }
    final r = math.min(radius, math.min(w, h) * 0.5);
    if (r <= 1e-6) return true;
    final left = x + r;
    final right = x + w - r;
    final top = y + r;
    final bottom = y + h - r;
    final cx = px < left ? left : (px > right ? right : px);
    final cy = py < top ? top : (py > bottom ? bottom : py);
    final dx = px - cx;
    final dy = py - cy;
    return dx * dx + dy * dy <= r * r + 1e-6;
  }

  @override
  void addToPath(Path path, Rect bounds) {
    final rr = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        bounds.left + x * bounds.width,
        bounds.top + y * bounds.height,
        w * bounds.width,
        h * bounds.height,
      ),
      Radius.circular(radius * math.min(bounds.width, bounds.height)),
    );
    path.addRRect(rr);
  }
}

class TriangleOp extends ShapeOp {
  const TriangleOp(this.x1, this.y1, this.x2, this.y2, this.x3, this.y3);

  final double x1;
  final double y1;
  final double x2;
  final double y2;
  final double x3;
  final double y3;

  static double _sign(
    double px,
    double py,
    double ax,
    double ay,
    double bx,
    double by,
  ) => (px - bx) * (ay - by) - (ax - bx) * (py - by);

  @override
  bool contains(double px, double py) {
    final d1 = _sign(px, py, x1, y1, x2, y2);
    final d2 = _sign(px, py, x2, y2, x3, y3);
    final d3 = _sign(px, py, x3, y3, x1, y1);
    final hasNeg = (d1 < -1e-6) || (d2 < -1e-6) || (d3 < -1e-6);
    final hasPos = (d1 > 1e-6) || (d2 > 1e-6) || (d3 > 1e-6);
    return !(hasNeg && hasPos);
  }

  @override
  void addToPath(Path path, Rect bounds) {
    path.moveTo(
      bounds.left + x1 * bounds.width,
      bounds.top + y1 * bounds.height,
    );
    path.lineTo(
      bounds.left + x2 * bounds.width,
      bounds.top + y2 * bounds.height,
    );
    path.lineTo(
      bounds.left + x3 * bounds.width,
      bounds.top + y3 * bounds.height,
    );
    path.close();
  }
}

class PolygonOp extends ShapeOp {
  const PolygonOp(this.points);

  final List<(double, double)> points;

  @override
  bool contains(double px, double py) {
    if (points.length < 3) return false;
    var inside = false;
    for (var i = 0, j = points.length - 1; i < points.length; j = i++) {
      final (xi, yi) = points[i];
      final (xj, yj) = points[j];
      final intersect =
          ((yi > py) != (yj > py)) &&
          (px <
              (xj - xi) *
                      (py - yi) /
                      ((yj - yi).abs() < 1e-9 ? 1e-9 : (yj - yi)) +
                  xi);
      if (intersect) inside = !inside;
    }
    return inside;
  }

  @override
  void addToPath(Path path, Rect bounds) {
    if (points.isEmpty) return;
    path.moveTo(
      bounds.left + points.first.$1 * bounds.width,
      bounds.top + points.first.$2 * bounds.height,
    );
    for (var i = 1; i < points.length; i++) {
      path.lineTo(
        bounds.left + points[i].$1 * bounds.width,
        bounds.top + points[i].$2 * bounds.height,
      );
    }
    path.close();
  }
}

/// Thick rounded segment from `(x1, y1)` to `(x2, y2)` with capsule radius `r`.
class CapsuleOp extends ShapeOp {
  const CapsuleOp(this.x1, this.y1, this.x2, this.y2, this.r);

  final double x1;
  final double y1;
  final double x2;
  final double y2;
  final double r;

  @override
  bool contains(double px, double py) {
    final dx = x2 - x1;
    final dy = y2 - y1;
    final len2 = dx * dx + dy * dy;
    var t = 0.0;
    if (len2 > 1e-9) {
      t = (((px - x1) * dx + (py - y1) * dy) / len2).clamp(0.0, 1.0);
    }
    final cx = x1 + dx * t;
    final cy = y1 + dy * t;
    final ex = px - cx;
    final ey = py - cy;
    return ex * ex + ey * ey <= r * r + 1e-6;
  }

  @override
  void addToPath(Path path, Rect bounds) {
    final dx = x2 - x1;
    final dy = y2 - y1;
    final len = math.sqrt(dx * dx + dy * dy);
    final sub = Path();
    if (len < 1e-4) {
      sub.addOval(Rect.fromCircle(center: Offset(x1, y1), radius: r));
    } else {
      final ux = -dy / len * r;
      final uy = dx / len * r;
      final angle = math.atan2(dy, dx);
      sub
        ..moveTo(x1 + ux, y1 + uy)
        ..lineTo(x2 + ux, y2 + uy)
        ..arcTo(
          Rect.fromCircle(center: Offset(x2, y2), radius: r),
          angle + math.pi / 2,
          -math.pi,
          false,
        )
        ..lineTo(x1 - ux, y1 - uy)
        ..arcTo(
          Rect.fromCircle(center: Offset(x1, y1), radius: r),
          angle - math.pi / 2,
          -math.pi,
          false,
        )
        ..close();
    }
    final m = Matrix4.identity()
      ..translateByDouble(bounds.left, bounds.top, 0.0, 1.0)
      ..scaleByDouble(bounds.width, bounds.height, 1.0, 1.0);
    path.addPath(sub.transform(m.storage), Offset.zero);
  }
}

class UnionOp extends ShapeOp {
  const UnionOp(this.children);

  final List<ShapeOp> children;

  @override
  bool contains(double x, double y) {
    for (final c in children) {
      if (c.contains(x, y)) return true;
    }
    return false;
  }

  @override
  void addToPath(Path path, Rect bounds) {
    for (final c in children) {
      c.addToPath(path, bounds);
    }
  }
}

/// Subtracts outer edge notches [cuts] from [base]. Interior enclosed holes are
/// automatically filled solid during rasterization so boards never contain voids.
class CutoutMaskOp extends ShapeOp {
  const CutoutMaskOp(this.base, this.cuts);

  final ShapeOp base;
  final List<ShapeOp> cuts;

  @override
  bool contains(double x, double y) {
    if (!base.contains(x, y)) return false;
    for (final cut in cuts) {
      if (cut.contains(x, y)) return false;
    }
    return true;
  }

  @override
  void addToPath(Path path, Rect bounds) {
    var combined = Path();
    base.addToPath(combined, bounds);
    for (final cut in cuts) {
      final cutPath = Path();
      cut.addToPath(cutPath, bounds);
      combined = Path.combine(PathOperation.difference, combined, cutPath);
    }
    path.addPath(combined, Offset.zero);
  }
}

/// Colored visual layer of an Item vector illustration.
class ShapeLayer {
  const ShapeLayer({
    required this.op,
    required this.color,
    this.inMask = true,
    this.artOnly = false,
    this.boardOnly = false,
  });

  final ShapeOp op;
  final Color color;

  /// Part of the solid silhouette (board mask + card outline). `false` marks
  /// small decorative details (seeds, highlights) drawn inside the silhouette.
  final bool inMask;

  /// Drawn on cards as part of the silhouette, but ignored by the puzzle
  /// board mask (lets artwork be refined without changing any level).
  final bool artOnly;

  /// Used for the puzzle board mask only; never drawn on cards.
  final bool boardOnly;
}

/// Solid aspect-preserving rasterizer turning a [ShapeOp] into a guaranteed
/// connected, hole-free, stub-pruned boolean dot mask on `(cols, rows)`.
abstract final class ShapeDslRasterizer {
  static List<bool> rasterizeSolid({
    required ShapeOp op,
    required int cols,
    required int rows,
    double aspectRatio = 1.0,
  }) {
    final total = cols * rows;
    final grid = List<bool>.filled(total, false);
    final gw = math.max(1.0, (cols - 1).toDouble());
    final gh = math.max(1.0, (rows - 1).toDouble());
    final safeAspect = aspectRatio.clamp(0.55, 1.85);
    final scale = math.min(gw / safeAspect, gh);
    final boxW = safeAspect * scale;
    final boxH = scale;
    final ox = (gw - boxW) * 0.5;
    final oy = (gh - boxH) * 0.5;

    // Shapes are authored inside ~[0.09..0.91]^2 so artwork strokes never
    // clip in UI cards; map the grid bounds cleanly to [0.09..0.91]^2 so
    // dot silhouettes extend edge-to-edge without an empty outer dot border.
    const cropMin = 0.09;
    const cropSpan = 0.82;

    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < cols; x++) {
        final nx = (x - ox) / boxW;
        final ny = (y - oy) / boxH;
        final cx = cropMin + nx * cropSpan;
        final cy = cropMin + ny * cropSpan;
        // Center check + 4-quadrant micro samples so thin stems preserve crisply
        var hits = op.contains(cx, cy) ? 2 : 0;
        const eps = 0.22;
        if (op.contains(cx + (eps / boxW) * cropSpan, cy)) hits++;
        if (op.contains(cx - (eps / boxW) * cropSpan, cy)) hits++;
        if (op.contains(cx, cy + (eps / boxH) * cropSpan)) hits++;
        if (op.contains(cx, cy - (eps / boxH) * cropSpan)) hits++;
        grid[y * cols + x] = hits >= 2;
      }
    }

    _fillInteriorHoles(grid, cols, rows);
    _keepLargestConnected(grid, cols, rows);
    _fillInteriorHoles(grid, cols, rows);
    _pruneStubsAndDeadEnds(grid, cols, rows);
    _keepLargestConnected(grid, cols, rows);
    _fillInteriorHoles(grid, cols, rows);
    _pruneIsolated(grid, cols, rows);
    return grid;
  }

  /// Flood-fills exterior empty cells from the border and sets any enclosed
  /// interior empty cell to `true` so masks are 100% solid without holes.
  static void _fillInteriorHoles(List<bool> grid, int cols, int rows) {
    final total = cols * rows;
    final exterior = List<bool>.filled(total, false);
    final q = Queue<int>();

    void pushIfEmpty(int x, int y) {
      if (x < 0 || x >= cols || y < 0 || y >= rows) return;
      final idx = y * cols + x;
      if (!grid[idx] && !exterior[idx]) {
        exterior[idx] = true;
        q.add(idx);
      }
    }

    for (var x = 0; x < cols; x++) {
      pushIfEmpty(x, 0);
      pushIfEmpty(x, rows - 1);
    }
    for (var y = 0; y < rows; y++) {
      pushIfEmpty(0, y);
      pushIfEmpty(cols - 1, y);
    }

    const dirs = <(int, int)>[(1, 0), (-1, 0), (0, 1), (0, -1)];
    while (q.isNotEmpty) {
      final cur = q.removeFirst();
      final cx = cur % cols;
      final cy = cur ~/ cols;
      for (final (dx, dy) in dirs) {
        pushIfEmpty(cx + dx, cy + dy);
      }
    }

    for (var i = 0; i < total; i++) {
      if (!grid[i] && !exterior[i]) {
        grid[i] = true;
      }
    }
  }

  static void _keepLargestConnected(List<bool> grid, int cols, int rows) {
    final total = cols * rows;
    final visited = List<bool>.filled(total, false);
    var best = const <int>[];
    const dirs = <(int, int)>[(1, 0), (-1, 0), (0, 1), (0, -1)];

    for (var i = 0; i < total; i++) {
      if (!grid[i] || visited[i]) continue;
      final comp = <int>[];
      final q = Queue<int>()..add(i);
      visited[i] = true;
      while (q.isNotEmpty) {
        final cur = q.removeFirst();
        comp.add(cur);
        final cx = cur % cols;
        final cy = cur ~/ cols;
        for (final (dx, dy) in dirs) {
          final nx = cx + dx;
          final ny = cy + dy;
          if (nx < 0 || nx >= cols || ny < 0 || ny >= rows) continue;
          final ni = ny * cols + nx;
          if (grid[ni] && !visited[ni]) {
            visited[ni] = true;
            q.add(ni);
          }
        }
      }
      if (comp.length > best.length) best = comp;
    }

    grid.fillRange(0, total, false);
    for (final i in best) {
      grid[i] = true;
    }
  }

  static void _pruneIsolated(List<bool> grid, int cols, int rows) {
    const dirs = <(int, int)>[(1, 0), (-1, 0), (0, 1), (0, -1)];
    var changed = true;
    while (changed) {
      changed = false;
      for (var y = 0; y < rows; y++) {
        for (var x = 0; x < cols; x++) {
          final idx = y * cols + x;
          if (!grid[idx]) continue;
          var deg = 0;
          for (final (dx, dy) in dirs) {
            final nx = x + dx;
            final ny = y + dy;
            if (nx >= 0 &&
                nx < cols &&
                ny >= 0 &&
                ny < rows &&
                grid[ny * cols + nx]) {
              deg++;
            }
          }
          if (deg == 0) {
            grid[idx] = false;
            changed = true;
          }
        }
      }
    }
  }

  /// Ensures no single hub cell holds 3+ degree-1 leaves (which mathematically
  /// cannot all be covered by non-branching >=2-cell arrow polylines).
  static void _pruneStubsAndDeadEnds(List<bool> grid, int cols, int rows) {
    const dirs = <(int, int)>[(1, 0), (-1, 0), (0, 1), (0, -1)];
    int degree(int x, int y) {
      var d = 0;
      for (final (dx, dy) in dirs) {
        final nx = x + dx;
        final ny = y + dy;
        if (nx >= 0 &&
            nx < cols &&
            ny >= 0 &&
            ny < rows &&
            grid[ny * cols + nx]) {
          d++;
        }
      }
      return d;
    }

    _pruneIsolated(grid, cols, rows);
    var changed = true;
    while (changed) {
      changed = false;
      for (var y = 0; y < rows; y++) {
        for (var x = 0; x < cols; x++) {
          final idx = y * cols + x;
          if (!grid[idx]) continue;
          final leaves = <int>[];
          for (final (dx, dy) in dirs) {
            final nx = x + dx;
            final ny = y + dy;
            if (nx >= 0 && nx < cols && ny >= 0 && ny < rows) {
              final ni = ny * cols + nx;
              if (grid[ni] && degree(nx, ny) == 1) {
                leaves.add(ni);
              }
            }
          }
          // If a junction has >= 2 degree-1 leaves AND >= 1 non-leaf neighbor,
          // check if any extra leaf beyond 1 (if connected to main body) or 2
          // (if isolated) would orphan; prune excess leaves above 2 (or above 1
          // only when hub has degree-2+ stem so main stem can link 1 leaf cleanly).
          final degTotal = degree(x, y);
          final maxAllowedLeaves = degTotal > leaves.length ? 2 : 2;
          if (leaves.length > maxAllowedLeaves) {
            grid[leaves.last] = false;
            changed = true;
          }
        }
      }
    }
    _pruneIsolated(grid, cols, rows);
  }

  /// Counts enclosed empty interior pockets (holes unreachable from board edge).
  static int countInteriorHoles(List<bool> grid, int cols, int rows) {
    final total = cols * rows;
    final exterior = List<bool>.filled(total, false);
    final q = Queue<int>();

    void pushIfEmpty(int x, int y) {
      if (x < 0 || x >= cols || y < 0 || y >= rows) return;
      final idx = y * cols + x;
      if (!grid[idx] && !exterior[idx]) {
        exterior[idx] = true;
        q.add(idx);
      }
    }

    for (var x = 0; x < cols; x++) {
      pushIfEmpty(x, 0);
      pushIfEmpty(x, rows - 1);
    }
    for (var y = 0; y < rows; y++) {
      pushIfEmpty(0, y);
      pushIfEmpty(cols - 1, y);
    }
    const dirs = <(int, int)>[(1, 0), (-1, 0), (0, 1), (0, -1)];
    while (q.isNotEmpty) {
      final cur = q.removeFirst();
      final cx = cur % cols;
      final cy = cur ~/ cols;
      for (final (dx, dy) in dirs) {
        pushIfEmpty(cx + dx, cy + dy);
      }
    }
    var holes = 0;
    for (var i = 0; i < total; i++) {
      if (!grid[i] && !exterior[i]) holes++;
    }
    return holes;
  }

  /// Returns `true` iff all active cells form a single 4-connected component
  /// with >= 2 cells and zero interior enclosed holes.
  static bool isSolidAndConnected(List<bool> grid, int cols, int rows) {
    if (countInteriorHoles(grid, cols, rows) > 0) return false;
    var activeCount = 0;
    var first = -1;
    for (var i = 0; i < grid.length; i++) {
      if (grid[i]) {
        activeCount++;
        if (first < 0) first = i;
      }
    }
    if (activeCount < 2 || first < 0) return false;

    final visited = List<bool>.filled(grid.length, false);
    final q = Queue<int>()..add(first);
    visited[first] = true;
    var reach = 0;
    const dirs = <(int, int)>[(1, 0), (-1, 0), (0, 1), (0, -1)];
    while (q.isNotEmpty) {
      final cur = q.removeFirst();
      reach++;
      final cx = cur % cols;
      final cy = cur ~/ cols;
      for (final (dx, dy) in dirs) {
        final nx = cx + dx;
        final ny = cy + dy;
        if (nx < 0 || nx >= cols || ny < 0 || ny >= rows) continue;
        final ni = ny * cols + nx;
        if (grid[ni] && !visited[ni]) {
          visited[ni] = true;
          q.add(ni);
        }
      }
    }
    return reach == activeCount;
  }

  /// Finds a vertex-disjoint partition of all active cells into >=2-cell
  /// orthogonal paths, proving every masked cell can be covered cleanly with
  /// >= 2-cell arrows (zero isolated stubs). Returns `null` if uncoverable.
  static List<List<int>>? findMin2PathCover(
    List<bool> grid,
    int cols,
    int rows,
  ) {
    if (!isSolidAndConnected(grid, cols, rows)) return null;
    final activeIndices = <int>[
      for (var i = 0; i < grid.length; i++)
        if (grid[i]) i,
    ];
    if (activeIndices.length < 2) return null;

    // Try multiple roots & BFS/DFS spanning trees for robust partitioning
    final roots = <int>[
      activeIndices.first,
      activeIndices[activeIndices.length ~/ 2],
      activeIndices.last,
    ];
    for (final root in roots) {
      for (final useBfs in const [false, true]) {
        final cover = _tryTreePathCover(
          grid: grid,
          cols: cols,
          rows: rows,
          root: root,
          useBfs: useBfs,
        );
        if (cover != null) return cover;
      }
    }
    return null;
  }

  static List<List<int>>? _tryTreePathCover({
    required List<bool> grid,
    required int cols,
    required int rows,
    required int root,
    required bool useBfs,
  }) {
    final total = cols * rows;
    final visited = List<bool>.filled(total, false);
    final children = List<List<int>>.generate(total, (_) => <int>[]);
    final postOrder = <int>[];
    const dirs = <(int, int)>[(1, 0), (-1, 0), (0, 1), (0, -1)];

    if (useBfs) {
      final q = Queue<int>()..add(root);
      visited[root] = true;
      final bfsOrder = <int>[];
      while (q.isNotEmpty) {
        final u = q.removeFirst();
        bfsOrder.add(u);
        final ux = u % cols;
        final uy = u ~/ cols;
        for (final (dx, dy) in dirs) {
          final nx = ux + dx;
          final ny = uy + dy;
          if (nx < 0 || nx >= cols || ny < 0 || ny >= rows) continue;
          final vi = ny * cols + nx;
          if (grid[vi] && !visited[vi]) {
            visited[vi] = true;
            children[u].add(vi);
            q.add(vi);
          }
        }
      }
      postOrder.addAll(bfsOrder.reversed);
    } else {
      final stack = <(int node, int dirIdx)>[(root, 0)];
      visited[root] = true;
      while (stack.isNotEmpty) {
        final (u, di) = stack.removeLast();
        if (di < 4) {
          stack.add((u, di + 1));
          final (dx, dy) = dirs[di];
          final nx = (u % cols) + dx;
          final ny = (u ~/ cols) + dy;
          if (nx >= 0 && nx < cols && ny >= 0 && ny < rows) {
            final vi = ny * cols + nx;
            if (grid[vi] && !visited[vi]) {
              visited[vi] = true;
              children[u].add(vi);
              stack.add((vi, 0));
            }
          }
        } else {
          postOrder.add(u);
        }
      }
    }

    final paths = <List<int>>[];
    // For each node:
    // state 0 = needs parent to absorb (singleton [u])
    // state 1 = flex singleton ([u], ALSO has adjacent child path in backupPath[u])
    // state 2 = already absorbed into child path at endPath[u]
    final state = List<int>.filled(total, 0);
    final backupPath = List<int>.filled(total, -1);
    final endPath = List<int>.filled(total, -1);

    for (final u in postOrder) {
      final mustSingles = <int>[];
      final flexSingles = <int>[];
      final closedChildren = <int>[];

      for (final v in children[u]) {
        if (state[v] == 0) {
          mustSingles.add(v);
        } else if (state[v] == 1) {
          flexSingles.add(v);
        } else {
          closedChildren.add(v);
        }
      }

      // First resolve flexSingles that aren't needed if >=2 mustSingles exist
      void flushFlex(int idx) {
        final v = flexSingles[idx];
        paths[backupPath[v]].add(v);
      }

      if (mustSingles.length >= 2) {
        // Pair first 2 mustSingles through u: [v0, u, v1]
        if (mustSingles.length > 2) return null;
        paths.add(<int>[mustSingles[0], u, mustSingles[1]]);
        state[u] = 2;
        for (var i = 0; i < flexSingles.length; i++) {
          flushFlex(i);
        }
      } else if (mustSingles.length == 1) {
        // Pair [v0, u] ending at u so parent could still attach if needed
        final pIdx = paths.length;
        paths.add(<int>[mustSingles[0], u]);
        state[u] = 2;
        endPath[u] = pIdx;
        for (var i = 0; i < flexSingles.length; i++) {
          flushFlex(i);
        }
      } else if (flexSingles.length >= 2) {
        // Pair 2 flex singles cleanly into [f0, u, f1] (length 3!)
        paths.add(<int>[flexSingles[0], u, flexSingles[1]]);
        state[u] = 2;
        for (var i = 2; i < flexSingles.length; i++) {
          flushFlex(i);
        }
      } else if (flexSingles.length == 1) {
        final pIdx = paths.length;
        paths.add(<int>[flexSingles[0], u]);
        state[u] = 2;
        endPath[u] = pIdx;
      } else {
        // All children were closed -> u can flex-attach to any child whose path
        // ended at v!
        var childChainIdx = -1;
        for (final v in closedChildren) {
          if (endPath[v] >= 0) {
            childChainIdx = endPath[v];
            break;
          }
        }
        if (u == root) {
          if (childChainIdx < 0) return null;
          paths[childChainIdx].add(u);
          state[u] = 2;
        } else if (childChainIdx >= 0) {
          state[u] = 1;
          backupPath[u] = childChainIdx;
        } else {
          state[u] = 0;
        }
      }
    }

    // Verify full disjoint coverage and length >= 2
    final covered = <int>{};
    for (final p in paths) {
      if (p.length < 2) return null;
      covered.addAll(p);
    }
    var activeTotal = 0;
    for (final a in grid) {
      if (a) activeTotal++;
    }
    return covered.length == activeTotal ? paths : null;
  }

  /// Renders a compact ASCII art preview of a boolean grid mask.
  static String toAscii(List<bool> grid, int cols, int rows) {
    final buf = StringBuffer();
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < cols; x++) {
        buf.write(grid[y * cols + x] ? '#' : '.');
      }
      if (y < rows - 1) buf.writeln();
    }
    return buf.toString();
  }
}

/// Renders an Item's vector layers into any box, fitted to the shape's real
/// bounds: a clean single-outline tinted silhouette when unfinished, or a
/// shaded, glossy cartoon illustration in full color.
class ItemVectorPainter extends CustomPainter {
  const ItemVectorPainter({
    required this.layers,
    required this.aspectRatio,
    required this.fullColor,
    this.mutedColor = const Color(0xFF9AA3B5),
    this.outlineColor = const Color(0xFF141B34),
  });

  final List<ShapeLayer> layers;
  final double aspectRatio;
  final bool fullColor;
  final Color mutedColor;
  final Color outlineColor;

  static final Map<int, _PreparedItemArt> _cache = <int, _PreparedItemArt>{};

  static _PreparedItemArt _prepare(List<ShapeLayer> layers, double aspect) {
    final key = Object.hash(identityHashCode(layers), aspect);
    final hit = _cache[key];
    if (hit != null) return hit;

    final safeAspect = aspect.clamp(0.55, 1.85);
    const unit = 100.0;
    final box = Rect.fromLTWH(0, 0, safeAspect * unit, unit);

    Path build(ShapeOp op) {
      final p = Path();
      op.addToPath(p, box);
      return p;
    }

    final drawn = [
      for (final l in layers)
        if (!l.boardOnly) l,
    ];
    Path? silhouette;
    for (final l in drawn) {
      if (!l.inMask) continue;
      final p = build(l.op);
      silhouette = silhouette == null
          ? p
          : Path.combine(PathOperation.union, silhouette, p);
    }
    silhouette ??= Path()..addRect(box);

    // Merge consecutive same-colored layers so overlapping pieces never show
    // inner seams, keeping the authored back-to-front order.
    final groups = <_ArtGroup>[];
    for (final l in drawn) {
      final p = build(l.op);
      if (groups.isNotEmpty &&
          groups.last.color == l.color &&
          groups.last.inMask == l.inMask) {
        groups.last.path = Path.combine(
          PathOperation.union,
          groups.last.path,
          p,
        );
      } else {
        groups.add(_ArtGroup(l.color, l.inMask, p));
      }
    }
    for (final g in groups) {
      if (!g.inMask) {
        g.path = Path.combine(PathOperation.intersect, g.path, silhouette);
      }
    }

    final b = silhouette.getBounds();
    final prepared = _PreparedItemArt(
      silhouette: silhouette,
      groups: groups,
      bounds: b.isEmpty ? box : b,
    );
    if (_cache.length > 400) _cache.clear();
    _cache[key] = prepared;
    return prepared;
  }

  static Color _shade(Color c, double amount) {
    final hsl = HSLColor.fromColor(c);
    return hsl
        .withLightness((hsl.lightness + amount).clamp(0.0, 1.0))
        .toColor();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final art = _prepare(layers, aspectRatio);
    final pad = math.min(size.width, size.height) * 0.10;
    final availW = math.max(1.0, size.width - pad * 2);
    final availH = math.max(1.0, size.height - pad * 2);
    final b = art.bounds;
    final scale = math.min(availW / b.width, availH / b.height);
    final dx = (size.width - b.width * scale) / 2 - b.left * scale;
    final dy = (size.height - b.height * scale) / 2 - b.top * scale;
    final m = Matrix4.identity()
      ..translateByDouble(dx, dy, 0, 1)
      ..scaleByDouble(scale, scale, 1, 1);
    final sil = art.silhouette.transform(m.storage);
    final minSide = math.min(b.width, b.height) * scale;

    if (!fullColor) {
      canvas.drawPath(
        sil,
        Paint()
          ..color = mutedColor
          ..style = PaintingStyle.fill,
      );
      canvas.drawPath(
        sil,
        Paint()
          ..color = mutedColor.withValues(
            alpha: (mutedColor.a + 0.25).clamp(0.0, 1.0),
          )
          ..style = PaintingStyle.stroke
          ..strokeWidth = (minSide * 0.035).clamp(1.0, 2.4)
          ..strokeJoin = StrokeJoin.round,
      );
      return;
    }

    final strokeW = (minSide * 0.06).clamp(1.6, 4.0);

    // Soft drop shadow.
    canvas.drawPath(
      sil.shift(Offset(0, strokeW * 0.9)),
      Paint()
        ..color = const Color(0x2E141B34)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, strokeW * 0.8),
    );
    // Dark cartoon outline behind the art.
    canvas.drawPath(
      sil,
      Paint()
        ..color = outlineColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );

    canvas.save();
    canvas.clipPath(sil);
    for (final g in art.groups) {
      final path = g.path.transform(m.storage);
      final gb = path.getBounds();
      if (gb.isEmpty) continue;
      final isSmallDetail = !g.inMask || gb.shortestSide < minSide * 0.18;
      final paint = Paint()..style = PaintingStyle.fill;
      if (isSmallDetail) {
        paint.color = g.color;
      } else {
        paint.shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_shade(g.color, 0.10), g.color, _shade(g.color, -0.10)],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(gb);
      }
      canvas.drawPath(path, paint);
      if (g.inMask) {
        // Thin darker edge so overlapping parts (leaf over fruit) read clearly.
        canvas.drawPath(
          path,
          Paint()
            ..color = _shade(g.color, -0.22).withValues(alpha: 0.55)
            ..style = PaintingStyle.stroke
            ..strokeWidth = (strokeW * 0.38).clamp(0.8, 1.6)
            ..strokeJoin = StrokeJoin.round,
        );
      }
    }
    // Top-left gloss.
    final sb = sil.getBounds();
    canvas.drawRect(
      sb,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: const [Color(0x40FFFFFF), Color(0x00FFFFFF)],
          stops: const [0.0, 0.45],
        ).createShader(sb),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant ItemVectorPainter oldDelegate) =>
      oldDelegate.layers != layers ||
      oldDelegate.aspectRatio != aspectRatio ||
      oldDelegate.fullColor != fullColor ||
      oldDelegate.mutedColor != mutedColor ||
      oldDelegate.outlineColor != outlineColor;
}

class _ArtGroup {
  _ArtGroup(this.color, this.inMask, this.path);

  final Color color;
  final bool inMask;
  Path path;
}

class _PreparedItemArt {
  const _PreparedItemArt({
    required this.silhouette,
    required this.groups,
    required this.bounds,
  });

  final Path silhouette;
  final List<_ArtGroup> groups;
  final Rect bounds;
}
