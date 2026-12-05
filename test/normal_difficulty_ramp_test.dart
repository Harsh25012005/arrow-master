import 'package:arrow_master/features/game/data/level_repository.dart';
import 'package:arrow_master/features/game/models/arrow_puzzle_models.dart';
import 'package:flutter_test/flutter_test.dart';

/// Classic (Normal) rectangle levels must stay valid and get steadily harder:
/// each later window of levels averages a higher difficulty than the one
/// before, and boards grow.
void main() {
  test('Classic levels are valid and difficulty climbs window by window', () {
    final repo = LevelRepository.instance;
    const windows = <List<int>>[
      [1, 10],
      [41, 50],
      [91, 100],
      [191, 200],
      [491, 500],
    ];

    final avgScores = <double>[];
    final avgDots = <double>[];
    for (final w in windows) {
      var scoreSum = 0.0;
      var dotSum = 0;
      var count = 0;
      for (var lv = w[0]; lv <= w[1]; lv++) {
        final level = repo.generateLevelSync(lv, mode: GameMode.normal);
        final a = repo.analyzeLevel(level);
        expect(level.mode, GameMode.normal, reason: 'Lv $lv mode');
        expect(level.mask, isNull, reason: 'Lv $lv must be a full rectangle');
        expect(a.solvable, isTrue, reason: 'Lv $lv solvable');
        expect(a.hasOverlapsOrOutOfBounds, isFalse, reason: 'Lv $lv overlaps');
        expect(
          a.minSegmentLength,
          greaterThanOrEqualTo(2),
          reason: 'Lv $lv arrow length',
        );
        expect(a.coveredDotCount, a.activeDotCount, reason: 'Lv $lv gaps');
        scoreSum += a.difficultyScore;
        dotSum += a.activeDotCount;
        count++;
      }
      avgScores.add(scoreSum / count);
      avgDots.add(dotSum / count);
    }

    for (var i = 1; i < windows.length; i++) {
      expect(
        avgScores[i],
        greaterThan(avgScores[i - 1]),
        reason:
            'window ${windows[i]} should be harder than ${windows[i - 1]}'
            ' (${avgScores[i].toStringAsFixed(0)} vs '
            '${avgScores[i - 1].toStringAsFixed(0)})',
      );
      expect(
        avgDots[i],
        greaterThan(avgDots[i - 1]),
        reason: 'window ${windows[i]} should have bigger boards',
      );
    }
    // Lv91-100 must already be clearly harder than the first ten levels.
    expect(avgScores[2], greaterThan(avgScores[0] * 1.5));
  });
}
