import 'dart:math' as math;

import 'package:arrow_master/features/game/data/world_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

({int cols, int rows}) _dimsForArea(double targetArea, double aspectRatio) {
  final safeAr = aspectRatio.clamp(0.60, 1.65);
  final rawCols = math.sqrt(targetArea * safeAr).round().clamp(6, 20);
  final rawRows = (rawCols / safeAr).round().clamp(7, 26);
  return (cols: rawCols, rows: rawRows);
}

void main() {
  test(
    'All 26 Categories x 10 Items (260 silhouettes) are solid, hole-free, 4-connected, and coverable by >=2-cell arrows at smallest & largest grid sizes',
    () {
      expect(CategoryCatalog.totalCategories, 26);
      expect(CategoryCatalog.itemsPerCategory, 10);
      expect(CategoryCatalog.levelsPerItem, 4);
      expect(CategoryCatalog.totalLevels, 1040);
      expect(CategoryCatalog.allItems.length, 260);

      final failures = <String>[];

      for (final cat in CategoryCatalog.allCategories) {
        expect(cat.items.length, 10, reason: 'Category ${cat.name} count');

        for (var idx = 0; idx < cat.items.length; idx++) {
          final item = cat.items[idx];
          final smallDims = (cat.index == 1 && idx == 0)
              ? (cols: 6, rows: 8)
              : _dimsForArea(72.0, item.aspectRatio);
          final largeDims = _dimsForArea(380.0, item.aspectRatio);

          for (final tagAndSize in [
            (tag: 'MIN', dims: smallDims),
            (tag: 'MAX', dims: largeDims),
          ]) {
            final cols = tagAndSize.dims.cols;
            final rows = tagAndSize.dims.rows;
            final mask = BoardMask.fromItem(cols: cols, rows: rows, item: item);

            final holes = ShapeDslRasterizer.countInteriorHoles(
              mask.active,
              cols,
              rows,
            );
            final connected = ShapeDslRasterizer.isSolidAndConnected(
              mask.active,
              cols,
              rows,
            );
            final cover = ShapeDslRasterizer.findMin2PathCover(
              mask.active,
              cols,
              rows,
            );

            // Check min 4-neighbor degree >= 1
            var stubCount = 0;
            for (var y = 0; y < rows; y++) {
              for (var x = 0; x < cols; x++) {
                if (!mask.isActive(x, y)) continue;
                var deg = 0;
                if (mask.isActive(x - 1, y)) deg++;
                if (mask.isActive(x + 1, y)) deg++;
                if (mask.isActive(x, y - 1)) deg++;
                if (mask.isActive(x, y + 1)) deg++;
                if (deg == 0) stubCount++;
              }
            }

            if (holes > 0 ||
                !connected ||
                stubCount > 0 ||
                cover == null ||
                mask.dotCount < 14) {
              failures.add(
                'Cat ${cat.index} (${cat.name}) #${idx + 1} ${item.name} [${tagAndSize.tag} ${cols}x$rows]: dots=${mask.dotCount}, holes=$holes, connected=$connected, stubs=$stubCount, cover=${cover != null}\n'
                '${ShapeDslRasterizer.toAscii(mask.active, cols, rows)}',
              );
            }

            // Print ASCII preview for first 2 items of every category (MIN & MAX)
            // plus all 10 items of Category 1 & 2 for visual verification.
            if (cat.index <= 2 || idx == 0) {
              // ignore: avoid_print
              print(
                '\n[Cat ${cat.index} ${cat.name} | ${item.name} | ${tagAndSize.tag} ${cols}x$rows | dots=${mask.dotCount}]\n'
                '${ShapeDslRasterizer.toAscii(mask.active, cols, rows)}',
              );
            }
          }
        }
      }

      if (failures.isNotEmpty) {
        // ignore: avoid_print
        print('\n=== SHAPE FAILURES (${failures.length}) ===');
        for (final f in failures.take(20)) {
          // ignore: avoid_print
          print(f);
        }
      }
      expect(
        failures,
        isEmpty,
        reason:
            '${failures.length} shape(s) failed solidity/connectivity/coverability',
      );
    },
  );
}
