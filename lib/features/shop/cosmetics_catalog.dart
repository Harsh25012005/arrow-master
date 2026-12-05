import 'package:flutter/material.dart';

import '../../core/services/extras_store.dart';
import '../../core/theme/app_colors.dart';

/// Visual style an escaping arrow leaves behind it.
enum TrailStyle { none, sparkle, bubbles, rainbow, comet, hearts }

class TrailDef {
  const TrailDef({
    required this.id,
    required this.name,
    required this.style,
    required this.colors,
    this.coinCost = 0,
    this.starsRequired = 0,
  });

  final String id;
  final String name;
  final TrailStyle style;
  final List<Color> colors;

  /// Coins to buy it (0 = not sold for coins).
  final int coinCost;

  /// Stars (Shapes + Classic) needed to unlock it for free.
  final int starsRequired;

  bool get unlockedByStars => starsRequired > 0;
}

/// Pattern drawn on a board background.
enum BoardPattern { none, dots, grid, waves, stars }

class BoardBgDef {
  const BoardBgDef({
    required this.id,
    required this.name,
    required this.colors,
    this.pattern = BoardPattern.none,
    this.patternColor = const Color(0x14000000),
    this.coinCost = 0,
    this.starsRequired = 0,
  });

  final String id;
  final String name;

  /// Top-to-bottom gradient (kept light so every arrow theme stays readable).
  final List<Color> colors;
  final BoardPattern pattern;
  final Color patternColor;
  final int coinCost;
  final int starsRequired;

  bool get unlockedByStars => starsRequired > 0;
}

class BoosterDef {
  const BoosterDef({
    required this.kind,
    required this.name,
    required this.description,
    required this.icon,
    required this.coinCost,
  });

  final BoosterKind kind;
  final String name;
  final String description;
  final IconData icon;
  final int coinCost;
}

/// Arrow trails, board backgrounds and boosters (all earned in-game).
abstract final class CosmeticsCatalog {
  static const List<TrailDef> trails = <TrailDef>[
    TrailDef(
      id: 'none',
      name: 'No Trail',
      style: TrailStyle.none,
      colors: [AppColors.purpleMuted],
    ),
    TrailDef(
      id: 'sparkle',
      name: 'Sparkle',
      style: TrailStyle.sparkle,
      colors: [Color(0xFFFFD84A), Color(0xFFFFF3A8)],
      coinCost: 300,
    ),
    TrailDef(
      id: 'bubbles',
      name: 'Bubbles',
      style: TrailStyle.bubbles,
      colors: [Color(0xFF5BC8FF), Color(0xFFB8ECFF)],
      coinCost: 500,
    ),
    TrailDef(
      id: 'rainbow',
      name: 'Rainbow',
      style: TrailStyle.rainbow,
      colors: [
        Color(0xFFFF5A5F),
        Color(0xFFFFB13B),
        Color(0xFFFFE53B),
        Color(0xFF5BD66B),
        Color(0xFF4FA8FF),
        Color(0xFF9B6BFF),
      ],
      starsRequired: 60,
    ),
    TrailDef(
      id: 'comet',
      name: 'Comet',
      style: TrailStyle.comet,
      colors: [Color(0xFFFF7A2F), Color(0xFFFFD36B)],
      coinCost: 900,
    ),
    TrailDef(
      id: 'hearts',
      name: 'Hearts',
      style: TrailStyle.hearts,
      colors: [Color(0xFFFF5FA2), Color(0xFFFFB3D2)],
      starsRequired: 150,
    ),
  ];

  static const List<BoardBgDef> boards = <BoardBgDef>[
    BoardBgDef(
      id: 'plain',
      name: 'Plain',
      colors: [Color(0xFFFFFFFF), Color(0xFFFFFFFF)],
    ),
    BoardBgDef(
      id: 'mint',
      name: 'Mint Paper',
      colors: [Color(0xFFF2FFF8), Color(0xFFDDF7EA)],
      pattern: BoardPattern.dots,
      patternColor: Color(0x1A2CB658),
      coinCost: 400,
    ),
    BoardBgDef(
      id: 'lavender',
      name: 'Lavender Grid',
      colors: [Color(0xFFFAF6FF), Color(0xFFEDE3FF)],
      pattern: BoardPattern.grid,
      patternColor: Color(0x1A773AE5),
      coinCost: 600,
    ),
    BoardBgDef(
      id: 'sunset',
      name: 'Sunset',
      colors: [Color(0xFFFFF4E6), Color(0xFFFFE0EC)],
      pattern: BoardPattern.waves,
      patternColor: Color(0x1FFF8A5B),
      starsRequired: 30,
    ),
    BoardBgDef(
      id: 'sky',
      name: 'Sky Stars',
      colors: [Color(0xFFF0F8FF), Color(0xFFDDEEFF)],
      pattern: BoardPattern.stars,
      patternColor: Color(0x264FA8FF),
      coinCost: 1200,
    ),
    BoardBgDef(
      id: 'sand',
      name: 'Golden Sand',
      colors: [Color(0xFFFFFBEA), Color(0xFFFFF0C2)],
      pattern: BoardPattern.dots,
      patternColor: Color(0x1FE0A100),
      starsRequired: 100,
    ),
  ];

  static const List<BoosterDef> boosters = <BoosterDef>[
    BoosterDef(
      kind: BoosterKind.remove,
      name: 'Remove Arrow',
      description: 'Clear any 1 arrow, even a blocked one',
      icon: Icons.auto_fix_high_rounded,
      coinCost: 120,
    ),
    BoosterDef(
      kind: BoosterKind.shield,
      name: 'Shield',
      description: 'Your next wrong tap costs no heart',
      icon: Icons.shield_rounded,
      coinCost: 80,
    ),
    BoosterDef(
      kind: BoosterKind.path,
      name: 'Show Path',
      description: 'Highlights the next 3 safe moves',
      icon: Icons.route_rounded,
      coinCost: 100,
    ),
  ];

  static TrailDef trailById(String id) =>
      trails.firstWhere((t) => t.id == id, orElse: () => trails.first);

  static BoardBgDef boardById(String id) =>
      boards.firstWhere((b) => b.id == id, orElse: () => boards.first);

  static BoosterDef booster(BoosterKind k) =>
      boosters.firstWhere((b) => b.kind == k);
}
