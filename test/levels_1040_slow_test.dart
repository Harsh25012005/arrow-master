@Tags(['slow'])
library;

import 'package:arrow_master/features/game/data/level_repository.dart';
import 'package:arrow_master/features/game/data/world_catalog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'All 1,040 levels (26 Categories x 10 Items x 4 Levels) + Daily have zero empty spaces, pass harder curve, and print every 25th level',
    () {
      final windowSums = List<double>.filled(11, 0.0);
      final windowCounts = List<int>.filled(11, 0);
      final failures = <String>[];

      final rows = <String>[
        'Lv   | Category        | Item (S)         | Grid  | Dots | Gaps | Arrows | Waves | AvgCh | Traps | Free% | Score',
        '-----|-----------------|------------------|-------|------|------|--------|-------|-------|-------|-------|------',
      ];

      for (var lv = 1; lv <= CategoryCatalog.totalLevels; lv++) {
        final level = LevelRepository.instance.generateLevelSync(lv);
        final a = LevelRepository.instance.analyzeLevel(level);
        final cat = CategoryCatalog.categoryForLevel(lv);
        final item = CategoryCatalog.itemForLevel(lv);
        final stage = CategoryCatalog.itemStageForLevel(lv);
        final gaps = a.activeDotCount - a.coveredDotCount;

        if (level.levelNumber != lv) failures.add('Lv $lv: wrong levelNumber');
        if (!a.solvable) {
          failures.add('Lv $lv (${cat.name} / ${item.name}): not solvable');
        }
        if (!a.maskConnectedAndReachable) {
          failures.add('Lv $lv (${item.name}): disconnected mask');
        }
        if (a.hasOverlapsOrOutOfBounds) {
          failures.add('Lv $lv (${item.name}): overlap/OOB');
        }
        if (a.minSegmentLength < 2) {
          failures.add('Lv $lv (${item.name}): seg<2');
        }
        if (gaps != 0) {
          failures.add(
            'Lv $lv (${item.name} ${level.cols}x${level.rows}): $gaps empty dot(s) (${a.coveredDotCount}/${a.activeDotCount})',
          );
        }

        final isBoss = lv % 10 == 0;
        final isRelaxing = lv > 8 && (lv % 8 == 5) && !isBoss;
        if (lv > 3 && !isRelaxing) {
          final cap = lv <= 20
              ? 0.45
              : (lv <= 100 ? 0.30 : (lv <= 400 ? 0.20 : 0.12));
          if (a.initialFreeRatio > cap + 0.001) {
            failures.add(
              'Lv $lv (${item.name} ${level.cols}x${level.rows}, dots=${a.activeDotCount}, arrows=${level.arrows.length}, free=${a.initialFreeCount}, waves=${a.peelWaves}): free=${a.initialFreeRatio.toStringAsFixed(3)} > $cap',
            );
          }
        }

        final windowIdx = (lv - 1) ~/ 100;
        windowSums[windowIdx] += a.difficultyScore;
        windowCounts[windowIdx]++;

        if (lv == 1 || lv % 25 == 0 || lv == CategoryCatalog.totalLevels) {
          final freePct = (a.initialFreeRatio * 100).round();
          rows.add(
            '${lv.toString().padLeft(4)} | '
            '${cat.name.padRight(15).substring(0, 15)} | '
            '${'${item.name} ($stage)'.padRight(16).substring(0, 16)} | '
            '${'${level.cols}x${level.rows}'.padRight(5)} | '
            '${a.activeDotCount.toString().padLeft(4)} | '
            '${gaps.toString().padLeft(4)} | '
            '${level.arrows.length.toString().padLeft(6)} | '
            '${a.peelWaves.toString().padLeft(5)} | '
            '${a.averageFreeChoicesPerStep.toStringAsFixed(1).padLeft(5)} | '
            '${a.trapArrowCount.toString().padLeft(5)} | '
            '${'$freePct%'.padLeft(5)} | '
            '${a.difficultyScore.toStringAsFixed(1).padLeft(5)}',
          );
        }
      }

      // Also verify Daily Puzzle zero gaps
      final daily = LevelRepository.instance.generateLevelSync(
        1,
        isDaily: true,
        overrideDailySeed: 20261204,
      );
      final dailyA = LevelRepository.instance.analyzeLevel(daily);
      if (!dailyA.solvable || dailyA.coveredDotCount != dailyA.activeDotCount) {
        failures.add(
          'Daily Puzzle: solvable=${dailyA.solvable}, covered=${dailyA.coveredDotCount}/${dailyA.activeDotCount}',
        );
      }

      // ignore: avoid_print
      print('\n=== 1,040-LEVEL DIFFICULTY CURVE (EVERY 25TH LEVEL) ===');
      for (final r in rows) {
        // ignore: avoid_print
        print(r);
      }

      if (failures.isNotEmpty) {
        // ignore: avoid_print
        print('\n=== FAILURES (${failures.length}) ===');
        for (final f in failures.take(40)) {
          // ignore: avoid_print
          print('  $f');
        }
      }

      // Verify average difficulty score rises across every 100-level window.
      // ignore: avoid_print
      print('\n=== 100-LEVEL WINDOW AVERAGES ===');
      var prevAvg = -1.0;
      for (var w = 0; w < 10; w++) {
        final avg = windowSums[w] / windowCounts[w];
        final start = w * 100 + 1;
        final end = (w + 1) * 100;
        // ignore: avoid_print
        print('Levels $start..$end: avgScore=${avg.toStringAsFixed(2)}');
        if (w > 0) {
          expect(
            avg,
            greaterThan(prevAvg),
            reason:
                'Window $start..$end avg ($avg) did not exceed previous window ($prevAvg)',
          );
        }
        prevAvg = avg;
      }
      final tailAvg = windowSums[10] / windowCounts[10];
      // ignore: avoid_print
      print('Levels 1001..1040: avgScore=${tailAvg.toStringAsFixed(2)}');
      expect(
        tailAvg,
        greaterThan(prevAvg),
        reason:
            'Final window 1001..1040 avg ($tailAvg) did not exceed 901..1000 ($prevAvg)',
      );
      expect(
        failures,
        isEmpty,
        reason: '${failures.length} level(s) failed checks',
      );
    },
  );
}
