import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'item_shapes_part1.dart';
import 'item_shapes_part2.dart';
import 'shape_dsl.dart';

export 'item_shapes_part1.dart' show ItemDef;
export 'shape_dsl.dart';

/// Legacy enum retained solely so fallback helpers continue compiling cleanly.
enum BoardShapeKind {
  rectangle('Rectangle'),
  circle('Circle'),
  diamond('Diamond'),
  heart('Heart'),
  star('Star'),
  plusCross('Cross'),
  triangle('Triangle'),
  hexagon('Hexagon'),
  donutRing('Donut'),
  hourglass('Hourglass'),
  arrowShape('Chevron'),
  spiralBand('Spiral'),
  checkerHoles('Lattice'),
  xShape('X-Cross'),
  house('Villa'),
  tree('Pine'),
  butterfly('Butterfly'),
  crown('Crown'),
  swissHoles('Atrium');

  const BoardShapeKind(this.label);
  final String label;
}

/// Binary grid mask telling which `(x, y)` dot intersections exist on a board.
class BoardMask {
  const BoardMask({
    required this.cols,
    required this.rows,
    required this.active,
    required this.dotCount,
  });

  final int cols;
  final int rows;
  final List<bool> active;
  final int dotCount;

  bool isActive(int x, int y) {
    if (x < 0 || x >= cols || y < 0 || y >= rows) return false;
    return active[y * cols + x];
  }

  /// Renders a solid, hole-free, aspect-preserving connected dot silhouette
  /// from an [ItemDef] onto `(cols, rows)`.
  factory BoardMask.fromItem({
    required int cols,
    required int rows,
    required ItemDef item,
  }) {
    final raw = ShapeDslRasterizer.rasterizeSolid(
      op: item.maskOp,
      cols: cols,
      rows: rows,
      aspectRatio: item.aspectRatio,
    );
    var count = 0;
    for (final v in raw) {
      if (v) count++;
    }
    if (count < 10) {
      final total = cols * rows;
      return BoardMask(
        cols: cols,
        rows: rows,
        active: List<bool>.filled(total, true),
        dotCount: total,
      );
    }
    return BoardMask(
      cols: cols,
      rows: rows,
      active: List<bool>.unmodifiable(raw),
      dotCount: count,
    );
  }

  /// Legacy deterministic generator (with zero interior cutout holes in 7B).
  factory BoardMask.generate({
    required int cols,
    required int rows,
    required BoardShapeKind kind,
    required int seed,
    int extraHoles = 0,
  }) {
    final total = cols * rows;
    final raw = List<bool>.filled(total, false);
    final cx = (cols - 1) / 2.0;
    final cy = (rows - 1) / 2.0;
    final rx = math.max(1.0, cols / 2.0);
    final ry = math.max(1.0, rows / 2.0);

    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < cols; x++) {
        final nx = cols <= 1 ? 0.0 : (x - cx) / rx;
        final ny = rows <= 1 ? 0.0 : (y - cy) / ry;
        raw[y * cols + x] = _sampleLegacyShape(kind, nx, ny);
      }
    }

    _keepLargestConnected(raw, cols, rows);
    _pruneIsolatedStubs(raw, cols, rows);

    var count = 0;
    for (final v in raw) {
      if (v) count++;
    }
    if (count < 10) {
      final full = List<bool>.filled(total, true);
      return BoardMask(cols: cols, rows: rows, active: full, dotCount: total);
    }
    return BoardMask(
      cols: cols,
      rows: rows,
      active: List<bool>.unmodifiable(raw),
      dotCount: count,
    );
  }

  static bool _sampleLegacyShape(BoardShapeKind kind, double nx, double ny) {
    switch (kind) {
      case BoardShapeKind.circle:
        return (nx * nx + ny * ny) <= 1.02;
      case BoardShapeKind.diamond:
        return (nx.abs() + ny.abs()) <= 1.14;
      case BoardShapeKind.heart:
        final hx = nx * 1.12;
        final hy = -ny * 1.08 + 0.14;
        final a = hx * hx + hy * hy - 0.86;
        return (a * a * a - hx * hx * hy * hy * hy) <= 0.06;
      case BoardShapeKind.star:
        final ang = math.atan2(ny, nx);
        final dist = math.sqrt(nx * nx + ny * ny);
        return dist <= 0.64 + 0.36 * math.cos(5.0 * ang - math.pi / 2);
      default:
        return true;
    }
  }

  static void _keepLargestConnected(List<bool> grid, int cols, int rows) {
    final total = cols * rows;
    final visited = List<bool>.filled(total, false);
    List<int> bestComp = const <int>[];
    const dirs = <(int, int)>[(1, 0), (-1, 0), (0, 1), (0, -1)];

    for (var i = 0; i < total; i++) {
      if (!grid[i] || visited[i]) continue;
      final comp = <int>[];
      final queue = Queue<int>()..add(i);
      visited[i] = true;
      while (queue.isNotEmpty) {
        final cur = queue.removeFirst();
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
            queue.add(ni);
          }
        }
      }
      if (comp.length > bestComp.length) bestComp = comp;
    }

    grid.fillRange(0, total, false);
    for (final idx in bestComp) {
      grid[idx] = true;
    }
  }

  static void _pruneIsolatedStubs(List<bool> grid, int cols, int rows) {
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
}

/// Chapter definition for one of the 26 Categories (10 Items x 4 Levels = 40).
class CategoryDef {
  const CategoryDef({
    required this.index,
    required this.name,
    required this.subtitle,
    required this.gradientTop,
    required this.gradientBottom,
    required this.items,
    required this.categorySalt,
  });

  final int index; // 1..26
  final String name;
  final String subtitle;
  final Color gradientTop;
  final Color gradientBottom;
  final List<ItemDef> items; // 10 items
  final int categorySalt;

  int get startLevel => (index - 1) * 40 + 1;
  int get endLevel => index * 40;
  int get maxStars => 120; // 40 levels * 3 stars
  int get levelsNeededToUnlockNext => 20; // 50% of 40 levels
}

/// Registry of all 26 Categories x 10 Items x 4 Levels = 1,040 campaign levels.
abstract final class CategoryCatalog {
  static const int totalCategories = 26;
  static const int itemsPerCategory = 10;
  static const int levelsPerItem = 4;
  static const int levelsPerCategory = itemsPerCategory * levelsPerItem; // 40
  static const int totalItems = totalCategories * itemsPerCategory; // 260
  static const int totalLevels = totalCategories * levelsPerCategory; // 1,040

  static const List<({String name, String subtitle, Color top, Color bottom})>
  _categoryMeta = [
    (
      name: 'Fruits',
      subtitle: 'Fresh orchard favorites',
      top: Color(0xFFFF5E62),
      bottom: Color(0xFFD62848),
    ),
    (
      name: 'Animals',
      subtitle: 'Playful furry & wild friends',
      top: Color(0xFFFF9A2E),
      bottom: Color(0xFFD96412),
    ),
    (
      name: 'Sea Life',
      subtitle: 'Dive beneath the turquoise waves',
      top: Color(0xFF28B5F4),
      bottom: Color(0xFF1272C9),
    ),
    (
      name: 'Insects & Bugs',
      subtitle: 'Garden flyers & tiny crawlers',
      top: Color(0xFF39C878),
      bottom: Color(0xFF198B4D),
    ),
    (
      name: 'Nature & Trees',
      subtitle: 'Canopy leaves, blooms & woods',
      top: Color(0xFF1CA86B),
      bottom: Color(0xFF0E6E47),
    ),
    (
      name: 'Weather & Sky',
      subtitle: 'Sunbeams, clouds & storm bolts',
      top: Color(0xFF42A5F5),
      bottom: Color(0xFF1E5ED1),
    ),
    (
      name: 'Sweet Treats',
      subtitle: 'Bakery scoops & sugary delights',
      top: Color(0xFFFC559A),
      bottom: Color(0xFFCA2368),
    ),
    (
      name: 'Food & Kitchen',
      subtitle: 'Savory classics & cozy mugs',
      top: Color(0xFFF58220),
      bottom: Color(0xFFC7520A),
    ),
    (
      name: 'Shapes & Gems',
      subtitle: 'Crisp crowns, shields & crystals',
      top: Color(0xFF8B5CF6),
      bottom: Color(0xFF5628D1),
    ),
    (
      name: 'Vehicles',
      subtitle: 'Wheels, wings & ocean sails',
      top: Color(0xFF2563EB),
      bottom: Color(0xFF1A3FA8),
    ),
    (
      name: 'Space & Sci-Fi',
      subtitle: 'Planets, rockets & alien saucers',
      top: Color(0xFF6366F1),
      bottom: Color(0xFF3730A3),
    ),
    (
      name: 'Music & Sound',
      subtitle: 'Strings, beats & vinyl grooves',
      top: Color(0xFFD946EF),
      bottom: Color(0xFF86198F),
    ),
    (
      name: 'Sports & Games',
      subtitle: 'Trophies, courts & champions',
      top: Color(0xFF10B981),
      bottom: Color(0xFF047857),
    ),
    (
      name: 'Home & Cozy',
      subtitle: 'Warm rooms & everyday comforts',
      top: Color(0xFFE07A3C),
      bottom: Color(0xFFA64B1B),
    ),
    (
      name: 'Fashion & Style',
      subtitle: 'Jackets, sneakers & shades',
      top: Color(0xFFEC4899),
      bottom: Color(0xFF9D174D),
    ),
    (
      name: 'Tools & Craft',
      subtitle: 'Workshop wrenches & magnets',
      top: Color(0xFF64748B),
      bottom: Color(0xFF334155),
    ),
    (
      name: 'School & Office',
      subtitle: 'Books, pencils & world globes',
      top: Color(0xFF0284C7),
      bottom: Color(0xFF075985),
    ),
    (
      name: 'Tech & Gadgets',
      subtitle: 'Screens, consoles & smart bots',
      top: Color(0xFF06B6D4),
      bottom: Color(0xFF0E7490),
    ),
    (
      name: 'Landmarks',
      subtitle: 'Castles, pyramids & lighthouses',
      top: Color(0xFFF59E0B),
      bottom: Color(0xFFB45309),
    ),
    (
      name: 'Birds & Wings',
      subtitle: 'Feathered flyers near & far',
      top: Color(0xFF38BDF8),
      bottom: Color(0xFF0369A1),
    ),
    (
      name: 'Veggies & Farm',
      subtitle: 'Garden harvest & pumpkins',
      top: Color(0xFF65A30D),
      bottom: Color(0xFF3F6212),
    ),
    (
      name: 'Fantasy & Magic',
      subtitle: 'Wands, potions & mystic hats',
      top: Color(0xFF9333EA),
      bottom: Color(0xFF581C87),
    ),
    (
      name: 'Ocean & Pirates',
      subtitle: 'Anchors, compasses & galleons',
      top: Color(0xFF0F766E),
      bottom: Color(0xFF134E4A),
    ),
    (
      name: 'Camping & Trail',
      subtitle: 'Peaks, campfires & pine trails',
      top: Color(0xFF16A34A),
      bottom: Color(0xFF14532D),
    ),
    (
      name: 'Celebration',
      subtitle: 'Gifts, balloons & festival cheer',
      top: Color(0xFFE11D48),
      bottom: Color(0xFF9F1239),
    ),
    (
      name: 'Myth & Crown',
      subtitle: 'Royal crests & zenith grand finale',
      top: Color(0xFF4F46E5),
      bottom: Color(0xFF312E81),
    ),
  ];

  static final List<List<ItemDef>> _allItemGroups = <List<ItemDef>>[
    ...buildItemsPart1(),
    ...buildItemsPart2(),
  ];

  static final List<CategoryDef> allCategories = List<CategoryDef>.unmodifiable(
    List<CategoryDef>.generate(totalCategories, (i) {
      final meta = _categoryMeta[i];
      return CategoryDef(
        index: i + 1,
        name: meta.name,
        subtitle: meta.subtitle,
        gradientTop: meta.top,
        gradientBottom: meta.bottom,
        items: List<ItemDef>.unmodifiable(_allItemGroups[i]),
        categorySalt: (i + 1) * 1009 + 73,
      );
    }),
  );

  static final List<ItemDef> allItems = List<ItemDef>.unmodifiable(
    allCategories.expand((c) => c.items),
  );

  static CategoryDef categoryForIndex(int categoryIndex) =>
      allCategories[(categoryIndex - 1).clamp(0, totalCategories - 1)];

  static CategoryDef categoryForLevel(int levelNumber) {
    final safe = levelNumber.clamp(1, totalLevels);
    final idx = ((safe - 1) ~/ levelsPerCategory) + 1;
    return categoryForIndex(idx);
  }

  static ItemDef itemForLevel(int levelNumber) {
    final safe = levelNumber.clamp(1, totalLevels);
    final cat = categoryForLevel(safe);
    final offsetInCat = (safe - 1) % levelsPerCategory;
    final itemIdx = (offsetInCat ~/ levelsPerItem).clamp(
      0,
      itemsPerCategory - 1,
    );
    return cat.items[itemIdx];
  }

  /// Stage within the 4-level item (`1..4`).
  static int itemStageForLevel(int levelNumber) {
    final safe = levelNumber.clamp(1, totalLevels);
    return ((safe - 1) % levelsPerItem) + 1;
  }

  /// Rotates daily puzzle silhouettes across all 260 items by date.
  static ItemDef itemForDaily([DateTime? dt]) {
    final now = dt ?? DateTime.now();
    final idx = (now.year * 37 + now.month * 31 + now.day * 7) % totalItems;
    return allItems[idx];
  }
}

/// Compatibility alias exposing campaign level/category constants.
abstract final class WorldCatalog {
  static const int totalCategories = CategoryCatalog.totalCategories;
  static const int totalLevels = CategoryCatalog.totalLevels;
}
