import 'package:flutter/material.dart';

import 'shape_dsl.dart';

/// Item metadata & vector silhouette definition (one of 260 concrete items).
class ItemDef {
  const ItemDef({
    required this.categoryIndex,
    required this.itemIndex,
    required this.name,
    required this.aspectRatio,
    required this.primaryColor,
    required this.accentColor,
    required this.layers,
  });

  final int categoryIndex; // 1..26
  final int itemIndex; // 0..9
  final String name;
  final double aspectRatio;
  final Color primaryColor;
  final Color accentColor;
  final List<ShapeLayer> layers;

  int get itemNumber => itemIndex + 1;
  int get startLevel => (categoryIndex - 1) * 40 + itemIndex * 4 + 1;
  int get endLevel => startLevel + 3;

  ShapeOp get maskOp {
    final ops = <ShapeOp>[
      for (final l in layers)
        if (l.inMask && !l.artOnly) l.op,
    ];
    return ops.length == 1 ? ops.first : UnionOp(ops);
  }
}

/// Color palette constants used by Categories 1–13 vector items.
const _cWhite = Color(0xFFFFFFFF);
const _cInk = Color(0xFF141B34);
const _cLeaf = Color(0xFF2CB658);
const _cStem = Color(0xFF7B4A21);
const _cGold = Color(0xFFFFC82C);
const _cAmber = Color(0xFFFF961F);
const _cRed = Color(0xFFE83A4E);
const _cPink = Color(0xFFFF66A6);
const _cCream = Color(0xFFFFF3DC);

/// Builds Categories 1..13 (130 distinct, chunky solid vector silhouettes).
List<List<ItemDef>> buildItemsPart1() => <List<ItemDef>>[
  // 1. Fruits (Lv 1..40)
  <ItemDef>[
    ItemDef(
      categoryIndex: 1,
      itemIndex: 0,
      name: 'Apple',
      aspectRatio: 0.95,
      primaryColor: _cRed,
      accentColor: _cLeaf,
      layers: const [
        ShapeLayer(op: CircleOp(0.37, 0.57, 0.30), color: _cRed),
        ShapeLayer(op: CircleOp(0.63, 0.57, 0.30), color: _cRed),
        ShapeLayer(op: EllipseOp(0.50, 0.68, 0.33, 0.24), color: _cRed),
        ShapeLayer(op: CapsuleOp(0.50, 0.36, 0.53, 0.14, 0.08), color: _cStem),
        ShapeLayer(
          op: EllipseOp(0.66, 0.22, 0.16, 0.09, angleRad: -0.45),
          color: _cLeaf,
        ),
        ShapeLayer(
          op: EllipseOp(0.32, 0.48, 0.06, 0.11, angleRad: 0.35),
          color: _cWhite,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 1,
      itemIndex: 1,
      name: 'Pear',
      aspectRatio: 0.80,
      primaryColor: Color(0xFF9CD428),
      accentColor: _cStem,
      layers: const [
        ShapeLayer(op: CircleOp(0.50, 0.66, 0.34), color: Color(0xFF9CD428)),
        ShapeLayer(op: CircleOp(0.50, 0.39, 0.23), color: Color(0xFF9CD428)),
        ShapeLayer(op: CapsuleOp(0.50, 0.26, 0.52, 0.11, 0.08), color: _cStem),
        ShapeLayer(
          op: EllipseOp(0.65, 0.19, 0.15, 0.09, angleRad: -0.4),
          color: _cLeaf,
        ),
        ShapeLayer(
          op: CircleOp(0.38, 0.62, 0.08),
          color: Color(0xFFD9F779),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 1,
      itemIndex: 2,
      name: 'Strawberry',
      aspectRatio: 0.88,
      primaryColor: Color(0xFFF02E4F),
      accentColor: _cLeaf,
      layers: const [
        ShapeLayer(
          op: PolygonOp([
            (0.16, 0.34),
            (0.84, 0.34),
            (0.76, 0.68),
            (0.50, 0.94),
            (0.24, 0.68),
          ]),
          color: Color(0xFFF02E4F),
        ),
        ShapeLayer(op: CircleOp(0.35, 0.43, 0.22), color: Color(0xFFF02E4F)),
        ShapeLayer(op: CircleOp(0.65, 0.43, 0.22), color: Color(0xFFF02E4F)),
        // Board keeps the original chunky leaf bar; cards draw a leafy crown.
        ShapeLayer(
          op: CapsuleOp(0.24, 0.26, 0.76, 0.26, 0.11),
          color: _cLeaf,
          boardOnly: true,
        ),
        ShapeLayer(op: CapsuleOp(0.50, 0.26, 0.50, 0.12, 0.09), color: _cLeaf),
        ShapeLayer(
          op: PolygonOp([
            (0.18, 0.30),
            (0.34, 0.24),
            (0.38, 0.16),
            (0.46, 0.24),
            (0.50, 0.20),
            (0.54, 0.24),
            (0.62, 0.16),
            (0.66, 0.24),
            (0.82, 0.30),
            (0.68, 0.36),
            (0.58, 0.32),
            (0.50, 0.40),
            (0.42, 0.32),
            (0.32, 0.36),
          ]),
          color: _cLeaf,
          artOnly: true,
        ),
        ShapeLayer(
          op: CircleOp(0.33, 0.50, 0.028),
          color: _cGold,
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.50, 0.50, 0.028),
          color: _cGold,
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.67, 0.50, 0.028),
          color: _cGold,
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.41, 0.62, 0.028),
          color: _cGold,
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.59, 0.62, 0.028),
          color: _cGold,
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.50, 0.75, 0.028),
          color: _cGold,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 1,
      itemIndex: 3,
      name: 'Cherry',
      aspectRatio: 1.0,
      primaryColor: Color(0xFFD91E43),
      accentColor: _cLeaf,
      layers: const [
        ShapeLayer(op: CircleOp(0.31, 0.70, 0.22), color: Color(0xFFD91E43)),
        ShapeLayer(op: CircleOp(0.69, 0.70, 0.22), color: Color(0xFFD91E43)),
        ShapeLayer(
          op: CapsuleOp(0.33, 0.56, 0.50, 0.20, 0.10),
          color: _cLeaf,
          boardOnly: true,
        ),
        ShapeLayer(
          op: CapsuleOp(0.67, 0.56, 0.50, 0.20, 0.10),
          color: _cLeaf,
          boardOnly: true,
        ),
        ShapeLayer(
          op: CapsuleOp(0.32, 0.52, 0.50, 0.20, 0.035),
          color: Color(0xFF3E8E3A),
          artOnly: true,
        ),
        ShapeLayer(
          op: CapsuleOp(0.68, 0.52, 0.50, 0.20, 0.035),
          color: Color(0xFF3E8E3A),
          artOnly: true,
        ),
        ShapeLayer(
          op: EllipseOp(0.68, 0.20, 0.18, 0.10, angleRad: -0.35),
          color: _cLeaf,
        ),
        ShapeLayer(
          op: CircleOp(0.24, 0.64, 0.06),
          color: _cWhite,
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.62, 0.64, 0.06),
          color: _cWhite,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 1,
      itemIndex: 4,
      name: 'Banana',
      aspectRatio: 1.12,
      primaryColor: Color(0xFFFFD83B),
      accentColor: _cStem,
      layers: const [
        ShapeLayer(
          op: CutoutMaskOp(EllipseOp(0.48, 0.54, 0.42, 0.34, angleRad: -0.35), [
            EllipseOp(0.34, 0.34, 0.34, 0.22, angleRad: -0.35),
          ]),
          color: Color(0xFFFFD83B),
        ),
        ShapeLayer(op: CapsuleOp(0.75, 0.20, 0.84, 0.14, 0.09), color: _cStem),
      ],
    ),
    ItemDef(
      categoryIndex: 1,
      itemIndex: 5,
      name: 'Pineapple',
      aspectRatio: 0.76,
      primaryColor: Color(0xFFF5A623),
      accentColor: _cLeaf,
      layers: const [
        ShapeLayer(
          op: TriangleOp(0.50, 0.06, 0.32, 0.38, 0.68, 0.38),
          color: _cLeaf,
        ),
        ShapeLayer(
          op: TriangleOp(0.24, 0.14, 0.34, 0.40, 0.52, 0.34),
          color: _cLeaf,
        ),
        ShapeLayer(
          op: TriangleOp(0.76, 0.14, 0.48, 0.34, 0.66, 0.40),
          color: _cLeaf,
        ),
        ShapeLayer(
          op: EllipseOp(0.50, 0.65, 0.33, 0.30),
          color: Color(0xFFF5A623),
        ),
        ShapeLayer(
          op: RectOp(0.365, 0.445, 0.07, 0.07, angleRad: 0.785),
          color: Color(0xFFD9770F),
          inMask: false,
        ),
        ShapeLayer(
          op: RectOp(0.565, 0.445, 0.07, 0.07, angleRad: 0.785),
          color: Color(0xFFD9770F),
          inMask: false,
        ),
        ShapeLayer(
          op: RectOp(0.265, 0.545, 0.07, 0.07, angleRad: 0.785),
          color: Color(0xFFD9770F),
          inMask: false,
        ),
        ShapeLayer(
          op: RectOp(0.465, 0.545, 0.07, 0.07, angleRad: 0.785),
          color: Color(0xFFD9770F),
          inMask: false,
        ),
        ShapeLayer(
          op: RectOp(0.665, 0.545, 0.07, 0.07, angleRad: 0.785),
          color: Color(0xFFD9770F),
          inMask: false,
        ),
        ShapeLayer(
          op: RectOp(0.365, 0.645, 0.07, 0.07, angleRad: 0.785),
          color: Color(0xFFD9770F),
          inMask: false,
        ),
        ShapeLayer(
          op: RectOp(0.565, 0.645, 0.07, 0.07, angleRad: 0.785),
          color: Color(0xFFD9770F),
          inMask: false,
        ),
        ShapeLayer(
          op: RectOp(0.265, 0.745, 0.07, 0.07, angleRad: 0.785),
          color: Color(0xFFD9770F),
          inMask: false,
        ),
        ShapeLayer(
          op: RectOp(0.465, 0.745, 0.07, 0.07, angleRad: 0.785),
          color: Color(0xFFD9770F),
          inMask: false,
        ),
        ShapeLayer(
          op: RectOp(0.665, 0.745, 0.07, 0.07, angleRad: 0.785),
          color: Color(0xFFD9770F),
          inMask: false,
        ),
        ShapeLayer(
          op: RectOp(0.365, 0.845, 0.07, 0.07, angleRad: 0.785),
          color: Color(0xFFD9770F),
          inMask: false,
        ),
        ShapeLayer(
          op: RectOp(0.565, 0.845, 0.07, 0.07, angleRad: 0.785),
          color: Color(0xFFD9770F),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 1,
      itemIndex: 6,
      name: 'Watermelon',
      aspectRatio: 1.25,
      primaryColor: _cRed,
      accentColor: _cLeaf,
      layers: const [
        ShapeLayer(
          op: CutoutMaskOp(CircleOp(0.50, 0.24, 0.62), [
            RectOp(0.0, 0.0, 1.0, 0.24),
          ]),
          color: _cLeaf,
          boardOnly: true,
        ),
        ShapeLayer(
          op: CutoutMaskOp(CircleOp(0.50, 0.24, 0.62), [
            RectOp(-1.0, -1.0, 3.0, 1.24),
          ]),
          color: _cLeaf,
          artOnly: true,
        ),
        ShapeLayer(
          op: CutoutMaskOp(CircleOp(0.50, 0.24, 0.555), [
            RectOp(-1.0, -1.0, 3.0, 1.24),
          ]),
          color: Color(0xFFD9F5C8),
          inMask: false,
        ),
        ShapeLayer(
          op: CutoutMaskOp(CircleOp(0.50, 0.24, 0.50), [
            RectOp(-1.0, -1.0, 3.0, 1.24),
          ]),
          color: Color(0xFFFF4B6E),
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.36, 0.44, 0.035),
          color: _cInk,
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.50, 0.54, 0.035),
          color: _cInk,
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.64, 0.44, 0.035),
          color: _cInk,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 1,
      itemIndex: 7,
      name: 'Orange',
      aspectRatio: 1.0,
      primaryColor: Color(0xFFFF8C1A),
      accentColor: _cLeaf,
      layers: const [
        ShapeLayer(op: CircleOp(0.50, 0.57, 0.37), color: Color(0xFFFF8C1A)),
        ShapeLayer(op: CapsuleOp(0.50, 0.25, 0.50, 0.12, 0.09), color: _cStem),
        ShapeLayer(
          op: EllipseOp(0.65, 0.18, 0.16, 0.09, angleRad: -0.3),
          color: _cLeaf,
        ),
        ShapeLayer(
          op: CircleOp(0.35, 0.44, 0.07),
          color: Color(0xFFFFC46B),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 1,
      itemIndex: 8,
      name: 'Lemon',
      aspectRatio: 1.20,
      primaryColor: Color(0xFFFFE135),
      accentColor: _cLeaf,
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.50, 0.52, 0.39, 0.30),
          color: Color(0xFFFFE135),
        ),
        ShapeLayer(op: CircleOp(0.14, 0.52, 0.13), color: Color(0xFFFFE135)),
        ShapeLayer(op: CircleOp(0.86, 0.52, 0.13), color: Color(0xFFFFE135)),
        ShapeLayer(
          op: EllipseOp(0.50, 0.42, 0.20, 0.06),
          color: Color(0xFFFFF49E),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 1,
      itemIndex: 9,
      name: 'Grapes',
      aspectRatio: 0.86,
      primaryColor: Color(0xFF7B3FF2),
      accentColor: _cLeaf,
      layers: const [
        ShapeLayer(op: CapsuleOp(0.50, 0.28, 0.52, 0.11, 0.08), color: _cStem),
        ShapeLayer(op: CircleOp(0.32, 0.38, 0.16), color: Color(0xFF7B3FF2)),
        ShapeLayer(op: CircleOp(0.50, 0.38, 0.16), color: Color(0xFF7B3FF2)),
        ShapeLayer(op: CircleOp(0.68, 0.38, 0.16), color: Color(0xFF7B3FF2)),
        ShapeLayer(op: CircleOp(0.40, 0.58, 0.16), color: Color(0xFF6B2EE2)),
        ShapeLayer(op: CircleOp(0.60, 0.58, 0.16), color: Color(0xFF6B2EE2)),
        ShapeLayer(op: CircleOp(0.50, 0.77, 0.16), color: Color(0xFF5D21CF)),
        ShapeLayer(
          op: CircleOp(0.46, 0.55, 0.045),
          color: Color(0xFFB596FF),
          inMask: false,
        ),
      ],
    ),
  ],

  // 2. Animals (Lv 41..80)
  <ItemDef>[
    ItemDef(
      categoryIndex: 2,
      itemIndex: 0,
      name: 'Cat',
      aspectRatio: 1.0,
      primaryColor: Color(0xFFFF9E3B),
      accentColor: _cPink,
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.50, 0.60, 0.38, 0.32),
          color: Color(0xFFFF9E3B),
        ),
        ShapeLayer(
          op: TriangleOp(0.16, 0.48, 0.22, 0.14, 0.42, 0.34),
          color: Color(0xFFFF9E3B),
        ),
        ShapeLayer(
          op: TriangleOp(0.84, 0.48, 0.78, 0.14, 0.58, 0.34),
          color: Color(0xFFFF9E3B),
        ),
        ShapeLayer(
          op: TriangleOp(0.22, 0.44, 0.26, 0.22, 0.37, 0.34),
          color: _cPink,
          inMask: false,
        ),
        ShapeLayer(
          op: TriangleOp(0.78, 0.44, 0.74, 0.22, 0.63, 0.34),
          color: _cPink,
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.37, 0.56, 0.055),
          color: _cInk,
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.63, 0.56, 0.055),
          color: _cInk,
          inMask: false,
        ),
        ShapeLayer(
          op: TriangleOp(0.45, 0.64, 0.55, 0.64, 0.50, 0.71),
          color: _cPink,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 2,
      itemIndex: 1,
      name: 'Dog',
      aspectRatio: 1.0,
      primaryColor: Color(0xFFC47A3C),
      accentColor: Color(0xFF7D441D),
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.50, 0.55, 0.34, 0.34),
          color: Color(0xFFC47A3C),
        ),
        ShapeLayer(
          op: EllipseOp(0.20, 0.55, 0.14, 0.28, angleRad: 0.22),
          color: Color(0xFF7D441D),
        ),
        ShapeLayer(
          op: EllipseOp(0.80, 0.55, 0.14, 0.28, angleRad: -0.22),
          color: Color(0xFF7D441D),
        ),
        ShapeLayer(
          op: EllipseOp(0.50, 0.67, 0.21, 0.16),
          color: _cCream,
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.38, 0.48, 0.055),
          color: _cInk,
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.62, 0.48, 0.055),
          color: _cInk,
          inMask: false,
        ),
        ShapeLayer(
          op: EllipseOp(0.50, 0.62, 0.08, 0.055),
          color: _cInk,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 2,
      itemIndex: 2,
      name: 'Rabbit',
      aspectRatio: 0.80,
      primaryColor: Color(0xFFE6ECF5),
      accentColor: _cPink,
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.50, 0.67, 0.36, 0.27),
          color: Color(0xFFE6ECF5),
        ),
        ShapeLayer(
          op: EllipseOp(0.34, 0.28, 0.14, 0.25),
          color: Color(0xFFE6ECF5),
        ),
        ShapeLayer(
          op: EllipseOp(0.66, 0.28, 0.14, 0.25),
          color: Color(0xFFE6ECF5),
        ),
        ShapeLayer(
          op: EllipseOp(0.34, 0.28, 0.07, 0.17),
          color: _cPink,
          inMask: false,
        ),
        ShapeLayer(
          op: EllipseOp(0.66, 0.28, 0.07, 0.17),
          color: _cPink,
          inMask: false,
        ),
        ShapeLayer(op: CircleOp(0.38, 0.62, 0.05), color: _cInk, inMask: false),
        ShapeLayer(op: CircleOp(0.62, 0.62, 0.05), color: _cInk, inMask: false),
        ShapeLayer(
          op: CircleOp(0.50, 0.70, 0.05),
          color: _cPink,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 2,
      itemIndex: 3,
      name: 'Bear',
      aspectRatio: 1.0,
      primaryColor: Color(0xFF9C5D2E),
      accentColor: _cCream,
      layers: const [
        ShapeLayer(op: CircleOp(0.50, 0.58, 0.36), color: Color(0xFF9C5D2E)),
        ShapeLayer(op: CircleOp(0.24, 0.26, 0.16), color: Color(0xFF9C5D2E)),
        ShapeLayer(op: CircleOp(0.76, 0.26, 0.16), color: Color(0xFF9C5D2E)),
        ShapeLayer(
          op: CircleOp(0.24, 0.26, 0.08),
          color: _cCream,
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.76, 0.26, 0.08),
          color: _cCream,
          inMask: false,
        ),
        ShapeLayer(
          op: EllipseOp(0.50, 0.67, 0.18, 0.14),
          color: _cCream,
          inMask: false,
        ),
        ShapeLayer(op: CircleOp(0.37, 0.51, 0.05), color: _cInk, inMask: false),
        ShapeLayer(op: CircleOp(0.63, 0.51, 0.05), color: _cInk, inMask: false),
        ShapeLayer(
          op: CircleOp(0.50, 0.62, 0.055),
          color: _cInk,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 2,
      itemIndex: 4,
      name: 'Owl',
      aspectRatio: 0.88,
      primaryColor: Color(0xFF8C5327),
      accentColor: _cGold,
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.50, 0.57, 0.37, 0.37),
          color: Color(0xFF8C5327),
        ),
        ShapeLayer(
          op: TriangleOp(0.20, 0.36, 0.22, 0.12, 0.42, 0.26),
          color: Color(0xFF8C5327),
        ),
        ShapeLayer(
          op: TriangleOp(0.80, 0.36, 0.78, 0.12, 0.58, 0.26),
          color: Color(0xFF8C5327),
        ),
        ShapeLayer(
          op: EllipseOp(0.50, 0.68, 0.22, 0.20),
          color: _cCream,
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.37, 0.43, 0.12),
          color: _cWhite,
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.63, 0.43, 0.12),
          color: _cWhite,
          inMask: false,
        ),
        ShapeLayer(op: CircleOp(0.37, 0.43, 0.05), color: _cInk, inMask: false),
        ShapeLayer(op: CircleOp(0.63, 0.43, 0.05), color: _cInk, inMask: false),
        ShapeLayer(
          op: TriangleOp(0.45, 0.48, 0.55, 0.48, 0.50, 0.58),
          color: _cGold,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 2,
      itemIndex: 5,
      name: 'Frog',
      aspectRatio: 1.12,
      primaryColor: Color(0xFF47C74B),
      accentColor: Color(0xFFB5F058),
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.50, 0.61, 0.41, 0.30),
          color: Color(0xFF47C74B),
        ),
        ShapeLayer(op: CircleOp(0.30, 0.30, 0.16), color: Color(0xFF47C74B)),
        ShapeLayer(op: CircleOp(0.70, 0.30, 0.16), color: Color(0xFF47C74B)),
        ShapeLayer(
          op: CircleOp(0.30, 0.30, 0.09),
          color: _cWhite,
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.70, 0.30, 0.09),
          color: _cWhite,
          inMask: false,
        ),
        ShapeLayer(op: CircleOp(0.30, 0.30, 0.04), color: _cInk, inMask: false),
        ShapeLayer(op: CircleOp(0.70, 0.30, 0.04), color: _cInk, inMask: false),
        ShapeLayer(
          op: EllipseOp(0.50, 0.72, 0.25, 0.13),
          color: Color(0xFFB5F058),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 2,
      itemIndex: 6,
      name: 'Turtle',
      aspectRatio: 1.25,
      primaryColor: Color(0xFF28965A),
      accentColor: Color(0xFF72CF69),
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.45, 0.52, 0.33, 0.26),
          color: Color(0xFF28965A),
        ),
        ShapeLayer(op: CircleOp(0.81, 0.46, 0.15), color: Color(0xFF72CF69)),
        ShapeLayer(
          op: CapsuleOp(0.28, 0.70, 0.24, 0.86, 0.10),
          color: Color(0xFF72CF69),
        ),
        ShapeLayer(
          op: CapsuleOp(0.62, 0.70, 0.66, 0.86, 0.10),
          color: Color(0xFF72CF69),
        ),
        ShapeLayer(op: CircleOp(0.84, 0.43, 0.04), color: _cInk, inMask: false),
      ],
    ),
    ItemDef(
      categoryIndex: 2,
      itemIndex: 7,
      name: 'Elephant',
      aspectRatio: 1.05,
      primaryColor: Color(0xFF6B93D6),
      accentColor: Color(0xFFA8C6F7),
      layers: const [
        ShapeLayer(op: CircleOp(0.52, 0.48, 0.30), color: Color(0xFF6B93D6)),
        ShapeLayer(
          op: EllipseOp(0.25, 0.48, 0.19, 0.28),
          color: Color(0xFFA8C6F7),
        ),
        ShapeLayer(
          op: CapsuleOp(0.68, 0.56, 0.80, 0.82, 0.12),
          color: Color(0xFF6B93D6),
        ),
        ShapeLayer(
          op: CapsuleOp(0.80, 0.82, 0.65, 0.86, 0.10),
          color: Color(0xFF6B93D6),
        ),
        ShapeLayer(op: CircleOp(0.58, 0.42, 0.05), color: _cInk, inMask: false),
      ],
    ),
    ItemDef(
      categoryIndex: 2,
      itemIndex: 8,
      name: 'Penguin',
      aspectRatio: 0.85,
      primaryColor: Color(0xFF24345A),
      accentColor: _cAmber,
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.50, 0.54, 0.34, 0.40),
          color: Color(0xFF24345A),
        ),
        ShapeLayer(
          op: CapsuleOp(0.22, 0.50, 0.14, 0.68, 0.11),
          color: Color(0xFF24345A),
        ),
        ShapeLayer(
          op: CapsuleOp(0.78, 0.50, 0.86, 0.68, 0.11),
          color: Color(0xFF24345A),
        ),
        ShapeLayer(
          op: EllipseOp(0.50, 0.61, 0.23, 0.27),
          color: _cWhite,
          inMask: false,
        ),
        ShapeLayer(
          op: TriangleOp(0.42, 0.42, 0.58, 0.42, 0.50, 0.54),
          color: _cAmber,
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.40, 0.34, 0.045),
          color: _cWhite,
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.60, 0.34, 0.045),
          color: _cWhite,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 2,
      itemIndex: 9,
      name: 'Fox',
      aspectRatio: 1.0,
      primaryColor: Color(0xFFF26419),
      accentColor: _cCream,
      layers: const [
        ShapeLayer(
          op: PolygonOp([
            (0.16, 0.44),
            (0.24, 0.14),
            (0.44, 0.34),
            (0.56, 0.34),
            (0.76, 0.14),
            (0.84, 0.44),
            (0.74, 0.72),
            (0.50, 0.90),
            (0.26, 0.72),
          ]),
          color: Color(0xFFF26419),
        ),
        ShapeLayer(
          op: TriangleOp(0.26, 0.72, 0.50, 0.90, 0.50, 0.62),
          color: _cCream,
          inMask: false,
        ),
        ShapeLayer(
          op: TriangleOp(0.74, 0.72, 0.50, 0.90, 0.50, 0.62),
          color: _cCream,
          inMask: false,
        ),
        ShapeLayer(op: CircleOp(0.38, 0.52, 0.05), color: _cInk, inMask: false),
        ShapeLayer(op: CircleOp(0.62, 0.52, 0.05), color: _cInk, inMask: false),
        ShapeLayer(op: CircleOp(0.50, 0.84, 0.05), color: _cInk, inMask: false),
      ],
    ),
  ],

  // 3. Sea Life (Lv 81..120)
  <ItemDef>[
    ItemDef(
      categoryIndex: 3,
      itemIndex: 0,
      name: 'Whale',
      aspectRatio: 1.25,
      primaryColor: Color(0xFF1E88E5),
      accentColor: Color(0xFF90CAF9),
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.43, 0.62, 0.36, 0.25),
          color: Color(0xFF1E88E5),
        ),
        ShapeLayer(
          op: CapsuleOp(0.70, 0.62, 0.86, 0.46, 0.11),
          color: Color(0xFF1E88E5),
        ),
        ShapeLayer(
          op: TriangleOp(0.84, 0.46, 0.72, 0.26, 0.96, 0.34),
          color: Color(0xFF1E88E5),
        ),
        ShapeLayer(
          op: EllipseOp(0.42, 0.74, 0.24, 0.11),
          color: Color(0xFFBBDEFB),
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.25, 0.58, 0.045),
          color: _cInk,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 3,
      itemIndex: 1,
      name: 'Fish',
      aspectRatio: 1.22,
      primaryColor: Color(0xFFFF7043),
      accentColor: _cGold,
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.42, 0.50, 0.32, 0.26),
          color: Color(0xFFFF7043),
        ),
        ShapeLayer(
          op: TriangleOp(0.66, 0.50, 0.92, 0.26, 0.92, 0.74),
          color: _cGold,
        ),
        ShapeLayer(
          op: TriangleOp(0.36, 0.28, 0.48, 0.14, 0.56, 0.30),
          color: _cGold,
        ),
        ShapeLayer(
          op: CircleOp(0.24, 0.46, 0.05),
          color: _cWhite,
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.24, 0.46, 0.025),
          color: _cInk,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 3,
      itemIndex: 2,
      name: 'Dolphin',
      aspectRatio: 1.25,
      primaryColor: Color(0xFF29B6F6),
      accentColor: Color(0xFFB3E5FC),
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.48, 0.54, 0.36, 0.22, angleRad: -0.20),
          color: Color(0xFF29B6F6),
        ),
        ShapeLayer(
          op: CapsuleOp(0.12, 0.62, 0.28, 0.56, 0.09),
          color: Color(0xFF29B6F6),
        ),
        ShapeLayer(
          op: TriangleOp(0.44, 0.38, 0.54, 0.14, 0.62, 0.38),
          color: Color(0xFF0288D1),
        ),
        ShapeLayer(
          op: TriangleOp(0.76, 0.46, 0.94, 0.28, 0.92, 0.60),
          color: Color(0xFF29B6F6),
        ),
        ShapeLayer(op: CircleOp(0.27, 0.50, 0.04), color: _cInk, inMask: false),
      ],
    ),
    ItemDef(
      categoryIndex: 3,
      itemIndex: 3,
      name: 'Octopus',
      aspectRatio: 1.0,
      primaryColor: Color(0xFFEC407A),
      accentColor: Color(0xFFFF80AB),
      layers: const [
        ShapeLayer(op: CircleOp(0.50, 0.38, 0.30), color: Color(0xFFEC407A)),
        ShapeLayer(
          op: CapsuleOp(0.32, 0.54, 0.18, 0.84, 0.11),
          color: Color(0xFFEC407A),
        ),
        ShapeLayer(
          op: CapsuleOp(0.44, 0.58, 0.40, 0.88, 0.11),
          color: Color(0xFFEC407A),
        ),
        ShapeLayer(
          op: CapsuleOp(0.56, 0.58, 0.60, 0.88, 0.11),
          color: Color(0xFFEC407A),
        ),
        ShapeLayer(
          op: CapsuleOp(0.68, 0.54, 0.82, 0.84, 0.11),
          color: Color(0xFFEC407A),
        ),
        ShapeLayer(
          op: CircleOp(0.39, 0.36, 0.06),
          color: _cWhite,
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.61, 0.36, 0.06),
          color: _cWhite,
          inMask: false,
        ),
        ShapeLayer(op: CircleOp(0.39, 0.36, 0.03), color: _cInk, inMask: false),
        ShapeLayer(op: CircleOp(0.61, 0.36, 0.03), color: _cInk, inMask: false),
      ],
    ),
    ItemDef(
      categoryIndex: 3,
      itemIndex: 4,
      name: 'Crab',
      aspectRatio: 1.25,
      primaryColor: Color(0xFFE53935),
      accentColor: Color(0xFFFF7043),
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.50, 0.64, 0.34, 0.22),
          color: Color(0xFFE53935),
        ),
        ShapeLayer(
          op: CapsuleOp(0.28, 0.50, 0.22, 0.28, 0.11),
          color: Color(0xFFE53935),
        ),
        ShapeLayer(
          op: CapsuleOp(0.72, 0.50, 0.78, 0.28, 0.11),
          color: Color(0xFFE53935),
        ),
        ShapeLayer(op: CircleOp(0.22, 0.26, 0.14), color: Color(0xFFFF7043)),
        ShapeLayer(op: CircleOp(0.78, 0.26, 0.14), color: Color(0xFFFF7043)),
        ShapeLayer(
          op: CircleOp(0.40, 0.58, 0.045),
          color: _cWhite,
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.60, 0.58, 0.045),
          color: _cWhite,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 3,
      itemIndex: 5,
      name: 'Shark',
      aspectRatio: 1.28,
      primaryColor: Color(0xFF546E7A),
      accentColor: Color(0xFFCFD8DC),
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.46, 0.58, 0.38, 0.22),
          color: Color(0xFF546E7A),
        ),
        ShapeLayer(
          op: TriangleOp(0.38, 0.42, 0.52, 0.12, 0.64, 0.42),
          color: Color(0xFF37474F),
        ),
        ShapeLayer(
          op: TriangleOp(0.76, 0.58, 0.95, 0.30, 0.92, 0.80),
          color: Color(0xFF546E7A),
        ),
        ShapeLayer(
          op: EllipseOp(0.44, 0.70, 0.24, 0.08),
          color: Color(0xFFCFD8DC),
          inMask: false,
        ),
        ShapeLayer(op: CircleOp(0.24, 0.52, 0.04), color: _cInk, inMask: false),
      ],
    ),
    ItemDef(
      categoryIndex: 3,
      itemIndex: 6,
      name: 'Starfish',
      aspectRatio: 1.0,
      primaryColor: Color(0xFFFF7043),
      accentColor: _cGold,
      layers: const [
        ShapeLayer(
          op: PolygonOp([
            (0.50, 0.08),
            (0.62, 0.34),
            (0.92, 0.38),
            (0.70, 0.58),
            (0.78, 0.88),
            (0.50, 0.72),
            (0.22, 0.88),
            (0.30, 0.58),
            (0.08, 0.38),
            (0.38, 0.34),
          ]),
          color: Color(0xFFFF7043),
        ),
        ShapeLayer(
          op: CircleOp(0.50, 0.50, 0.14),
          color: _cGold,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 3,
      itemIndex: 7,
      name: 'Seahorse',
      aspectRatio: 0.75,
      primaryColor: Color(0xFFFFB300),
      accentColor: Color(0xFFFFE082),
      layers: const [
        ShapeLayer(op: CircleOp(0.48, 0.26, 0.18), color: Color(0xFFFFB300)),
        ShapeLayer(
          op: CapsuleOp(0.32, 0.28, 0.16, 0.30, 0.10),
          color: Color(0xFFFFB300),
        ),
        ShapeLayer(
          op: EllipseOp(0.54, 0.54, 0.20, 0.22),
          color: Color(0xFFFFB300),
        ),
        ShapeLayer(
          op: CapsuleOp(0.54, 0.70, 0.44, 0.88, 0.11),
          color: Color(0xFFFFB300),
        ),
        ShapeLayer(
          op: CapsuleOp(0.44, 0.88, 0.32, 0.82, 0.10),
          color: Color(0xFFFFB300),
        ),
        ShapeLayer(op: CircleOp(0.44, 0.23, 0.04), color: _cInk, inMask: false),
      ],
    ),
    ItemDef(
      categoryIndex: 3,
      itemIndex: 8,
      name: 'Jellyfish',
      aspectRatio: 0.86,
      primaryColor: Color(0xFF9C27B0),
      accentColor: Color(0xFFE1BEE7),
      layers: const [
        ShapeLayer(
          op: CutoutMaskOp(CircleOp(0.50, 0.46, 0.38), [
            RectOp(0.0, 0.46, 1.0, 0.54),
          ]),
          color: Color(0xFF9C27B0),
        ),
        ShapeLayer(
          op: CapsuleOp(0.28, 0.44, 0.28, 0.86, 0.11),
          color: Color(0xFFAB47BC),
        ),
        ShapeLayer(
          op: CapsuleOp(0.50, 0.44, 0.50, 0.90, 0.11),
          color: Color(0xFFBA68C8),
        ),
        ShapeLayer(
          op: CapsuleOp(0.72, 0.44, 0.72, 0.86, 0.11),
          color: Color(0xFFAB47BC),
        ),
        ShapeLayer(
          op: CircleOp(0.38, 0.30, 0.055),
          color: Color(0xFFE1BEE7),
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.58, 0.26, 0.045),
          color: Color(0xFFE1BEE7),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 3,
      itemIndex: 9,
      name: 'Shell',
      aspectRatio: 1.05,
      primaryColor: Color(0xFFFFAB91),
      accentColor: _cCream,
      layers: const [
        ShapeLayer(
          op: PolygonOp([
            (0.12, 0.44),
            (0.24, 0.20),
            (0.50, 0.12),
            (0.76, 0.20),
            (0.88, 0.44),
            (0.72, 0.78),
            (0.62, 0.88),
            (0.38, 0.88),
            (0.28, 0.78),
          ]),
          color: Color(0xFFFFAB91),
        ),
        ShapeLayer(
          op: CapsuleOp(0.50, 0.78, 0.50, 0.24, 0.045),
          color: _cCream,
          inMask: false,
        ),
        ShapeLayer(
          op: CapsuleOp(0.50, 0.78, 0.30, 0.30, 0.04),
          color: _cCream,
          inMask: false,
        ),
        ShapeLayer(
          op: CapsuleOp(0.50, 0.78, 0.70, 0.30, 0.04),
          color: _cCream,
          inMask: false,
        ),
      ],
    ),
  ],

  // 4. Insects & Bugs (Lv 121..160)
  <ItemDef>[
    ItemDef(
      categoryIndex: 4,
      itemIndex: 0,
      name: 'Butterfly',
      aspectRatio: 1.15,
      primaryColor: Color(0xFF9C4DF4),
      accentColor: _cGold,
      layers: const [
        ShapeLayer(op: CircleOp(0.28, 0.35, 0.22), color: Color(0xFF9C4DF4)),
        ShapeLayer(op: CircleOp(0.72, 0.35, 0.22), color: Color(0xFF9C4DF4)),
        ShapeLayer(op: CircleOp(0.32, 0.68, 0.20), color: Color(0xFFBA68C8)),
        ShapeLayer(op: CircleOp(0.68, 0.68, 0.20), color: Color(0xFFBA68C8)),
        ShapeLayer(op: CapsuleOp(0.50, 0.20, 0.50, 0.82, 0.11), color: _cInk),
        ShapeLayer(
          op: CircleOp(0.28, 0.35, 0.08),
          color: _cGold,
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.72, 0.35, 0.08),
          color: _cGold,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 4,
      itemIndex: 1,
      name: 'Ladybug',
      aspectRatio: 0.92,
      primaryColor: _cRed,
      accentColor: _cInk,
      layers: const [
        ShapeLayer(op: CircleOp(0.50, 0.56, 0.35), color: _cRed),
        ShapeLayer(op: CircleOp(0.50, 0.24, 0.18), color: _cInk),
        ShapeLayer(op: CircleOp(0.36, 0.48, 0.07), color: _cInk, inMask: false),
        ShapeLayer(op: CircleOp(0.64, 0.48, 0.07), color: _cInk, inMask: false),
        ShapeLayer(op: CircleOp(0.40, 0.68, 0.07), color: _cInk, inMask: false),
        ShapeLayer(op: CircleOp(0.60, 0.68, 0.07), color: _cInk, inMask: false),
      ],
    ),
    ItemDef(
      categoryIndex: 4,
      itemIndex: 2,
      name: 'Bee',
      aspectRatio: 1.05,
      primaryColor: _cGold,
      accentColor: _cInk,
      layers: const [
        ShapeLayer(op: CircleOp(0.34, 0.26, 0.16), color: Color(0xFFB3E5FC)),
        ShapeLayer(op: CircleOp(0.66, 0.26, 0.16), color: Color(0xFFB3E5FC)),
        ShapeLayer(op: EllipseOp(0.50, 0.58, 0.34, 0.27), color: _cGold),
        ShapeLayer(
          op: RectOp(0.38, 0.36, 0.08, 0.44),
          color: _cInk,
          inMask: false,
        ),
        ShapeLayer(
          op: RectOp(0.56, 0.36, 0.08, 0.44),
          color: _cInk,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 4,
      itemIndex: 3,
      name: 'Snail',
      aspectRatio: 1.22,
      primaryColor: Color(0xFFFFA726),
      accentColor: Color(0xFFA1887F),
      layers: const [
        ShapeLayer(op: CircleOp(0.42, 0.44, 0.30), color: Color(0xFFFFA726)),
        ShapeLayer(
          op: CapsuleOp(0.20, 0.72, 0.80, 0.72, 0.13),
          color: Color(0xFFA1887F),
        ),
        ShapeLayer(
          op: CapsuleOp(0.74, 0.64, 0.78, 0.38, 0.11),
          color: Color(0xFFA1887F),
        ),
        ShapeLayer(
          op: CircleOp(0.42, 0.44, 0.13),
          color: Color(0xFFFFE082),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 4,
      itemIndex: 4,
      name: 'Dragonfly',
      aspectRatio: 1.15,
      primaryColor: Color(0xFF00BCD4),
      accentColor: Color(0xFF80DEEA),
      layers: const [
        ShapeLayer(
          op: CapsuleOp(0.14, 0.34, 0.86, 0.34, 0.12),
          color: Color(0xFF80DEEA),
        ),
        ShapeLayer(
          op: CapsuleOp(0.20, 0.54, 0.80, 0.54, 0.11),
          color: Color(0xFF80DEEA),
        ),
        ShapeLayer(
          op: CapsuleOp(0.50, 0.16, 0.50, 0.88, 0.11),
          color: Color(0xFF00838F),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 4,
      itemIndex: 5,
      name: 'Ant',
      aspectRatio: 1.0,
      primaryColor: Color(0xFFD84315),
      accentColor: Color(0xFFFF8A65),
      layers: const [
        ShapeLayer(op: CircleOp(0.50, 0.24, 0.16), color: Color(0xFFD84315)),
        ShapeLayer(op: CircleOp(0.50, 0.50, 0.17), color: Color(0xFFD84315)),
        ShapeLayer(
          op: EllipseOp(0.50, 0.76, 0.23, 0.18),
          color: Color(0xFFBF360C),
        ),
        ShapeLayer(
          op: CapsuleOp(0.22, 0.50, 0.78, 0.50, 0.10),
          color: Color(0xFFBF360C),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 4,
      itemIndex: 6,
      name: 'Caterpillar',
      aspectRatio: 1.30,
      primaryColor: Color(0xFF66BB6A),
      accentColor: Color(0xFFFFCA28),
      layers: const [
        ShapeLayer(op: CircleOp(0.22, 0.48, 0.18), color: Color(0xFF66BB6A)),
        ShapeLayer(op: CircleOp(0.42, 0.58, 0.17), color: Color(0xFF43A047)),
        ShapeLayer(op: CircleOp(0.62, 0.48, 0.17), color: Color(0xFF66BB6A)),
        ShapeLayer(op: CircleOp(0.80, 0.56, 0.16), color: Color(0xFF43A047)),
        ShapeLayer(op: CircleOp(0.18, 0.44, 0.04), color: _cInk, inMask: false),
      ],
    ),
    ItemDef(
      categoryIndex: 4,
      itemIndex: 7,
      name: 'Beetle',
      aspectRatio: 0.90,
      primaryColor: Color(0xFF3949AB),
      accentColor: Color(0xFF9FA8DA),
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.50, 0.58, 0.34, 0.32),
          color: Color(0xFF3949AB),
        ),
        ShapeLayer(op: CircleOp(0.50, 0.26, 0.18), color: Color(0xFF283593)),
        ShapeLayer(
          op: RectOp(0.47, 0.38, 0.06, 0.50),
          color: Color(0xFF9FA8DA),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 4,
      itemIndex: 8,
      name: 'Moth',
      aspectRatio: 1.15,
      primaryColor: Color(0xFFFFB74D),
      accentColor: Color(0xFF8D6E63),
      layers: const [
        ShapeLayer(
          op: TriangleOp(0.50, 0.50, 0.12, 0.22, 0.18, 0.68),
          color: Color(0xFFFFB74D),
        ),
        ShapeLayer(
          op: TriangleOp(0.50, 0.50, 0.88, 0.22, 0.82, 0.68),
          color: Color(0xFFFFB74D),
        ),
        ShapeLayer(
          op: CapsuleOp(0.50, 0.22, 0.50, 0.82, 0.12),
          color: Color(0xFF8D6E63),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 4,
      itemIndex: 9,
      name: 'Firefly',
      aspectRatio: 1.0,
      primaryColor: Color(0xFF37474F),
      accentColor: Color(0xFFFFEE58),
      layers: const [
        ShapeLayer(op: CircleOp(0.50, 0.24, 0.16), color: Color(0xFF37474F)),
        ShapeLayer(
          op: EllipseOp(0.50, 0.48, 0.22, 0.20),
          color: Color(0xFF37474F),
        ),
        ShapeLayer(
          op: EllipseOp(0.50, 0.72, 0.26, 0.22),
          color: Color(0xFFFFEE58),
        ),
        ShapeLayer(
          op: EllipseOp(0.24, 0.44, 0.16, 0.11, angleRad: -0.4),
          color: Color(0xFFB3E5FC),
        ),
        ShapeLayer(
          op: EllipseOp(0.76, 0.44, 0.16, 0.11, angleRad: 0.4),
          color: Color(0xFFB3E5FC),
        ),
      ],
    ),
  ],

  // 5. Nature & Trees (Lv 161..200)
  <ItemDef>[
    ItemDef(
      categoryIndex: 5,
      itemIndex: 0,
      name: 'Pine Tree',
      aspectRatio: 0.82,
      primaryColor: Color(0xFF1F9D55),
      accentColor: _cStem,
      layers: const [
        ShapeLayer(
          op: TriangleOp(0.50, 0.08, 0.24, 0.40, 0.76, 0.40),
          color: Color(0xFF2CB658),
        ),
        ShapeLayer(
          op: TriangleOp(0.50, 0.26, 0.18, 0.60, 0.82, 0.60),
          color: Color(0xFF1F9D55),
        ),
        ShapeLayer(
          op: TriangleOp(0.50, 0.44, 0.12, 0.76, 0.88, 0.76),
          color: Color(0xFF157F42),
        ),
        ShapeLayer(op: RRectOp(0.38, 0.72, 0.24, 0.22, 0.04), color: _cStem),
      ],
    ),
    ItemDef(
      categoryIndex: 5,
      itemIndex: 1,
      name: 'Oak Tree',
      aspectRatio: 0.88,
      primaryColor: Color(0xFF38A169),
      accentColor: _cStem,
      layers: const [
        ShapeLayer(op: CircleOp(0.50, 0.34, 0.26), color: Color(0xFF38A169)),
        ShapeLayer(op: CircleOp(0.30, 0.48, 0.22), color: Color(0xFF2F855A)),
        ShapeLayer(op: CircleOp(0.70, 0.48, 0.22), color: Color(0xFF2F855A)),
        ShapeLayer(op: RRectOp(0.38, 0.60, 0.24, 0.32, 0.04), color: _cStem),
      ],
    ),
    ItemDef(
      categoryIndex: 5,
      itemIndex: 2,
      name: 'Leaf',
      aspectRatio: 0.90,
      primaryColor: Color(0xFF2ECC71),
      accentColor: Color(0xFF1E8449),
      layers: const [
        ShapeLayer(
          op: PolygonOp([
            (0.50, 0.10),
            (0.86, 0.42),
            (0.76, 0.74),
            (0.50, 0.82),
            (0.24, 0.74),
            (0.14, 0.42),
          ]),
          color: Color(0xFF2ECC71),
        ),
        ShapeLayer(
          op: CapsuleOp(0.50, 0.76, 0.50, 0.94, 0.11),
          color: Color(0xFF1E8449),
        ),
        ShapeLayer(
          op: CapsuleOp(0.50, 0.76, 0.50, 0.24, 0.04),
          color: Color(0xFFA9DFBF),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 5,
      itemIndex: 3,
      name: 'Mushroom',
      aspectRatio: 0.94,
      primaryColor: _cRed,
      accentColor: _cCream,
      layers: const [
        ShapeLayer(
          op: CutoutMaskOp(EllipseOp(0.50, 0.52, 0.42, 0.38), [
            RectOp(0.0, 0.54, 1.0, 0.46),
          ]),
          color: _cRed,
        ),
        ShapeLayer(op: RRectOp(0.35, 0.50, 0.30, 0.42, 0.10), color: _cCream),
        ShapeLayer(
          op: CircleOp(0.36, 0.34, 0.065),
          color: _cWhite,
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.64, 0.36, 0.075),
          color: _cWhite,
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.52, 0.24, 0.055),
          color: _cWhite,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 5,
      itemIndex: 4,
      name: 'Flower',
      aspectRatio: 1.0,
      primaryColor: _cPink,
      accentColor: _cGold,
      layers: const [
        ShapeLayer(op: CircleOp(0.50, 0.26, 0.18), color: _cPink),
        ShapeLayer(op: CircleOp(0.74, 0.46, 0.18), color: _cPink),
        ShapeLayer(op: CircleOp(0.65, 0.74, 0.18), color: _cPink),
        ShapeLayer(op: CircleOp(0.35, 0.74, 0.18), color: _cPink),
        ShapeLayer(op: CircleOp(0.26, 0.46, 0.18), color: _cPink),
        ShapeLayer(op: CircleOp(0.50, 0.52, 0.18), color: _cGold),
      ],
    ),
    ItemDef(
      categoryIndex: 5,
      itemIndex: 5,
      name: 'Cactus',
      aspectRatio: 0.88,
      primaryColor: Color(0xFF27AE60),
      accentColor: Color(0xFF7DCEA0),
      layers: const [
        ShapeLayer(
          op: CapsuleOp(0.50, 0.18, 0.50, 0.88, 0.15),
          color: Color(0xFF27AE60),
        ),
        ShapeLayer(
          op: CapsuleOp(0.22, 0.38, 0.22, 0.58, 0.11),
          color: Color(0xFF27AE60),
        ),
        ShapeLayer(
          op: CapsuleOp(0.22, 0.58, 0.42, 0.58, 0.11),
          color: Color(0xFF27AE60),
        ),
        ShapeLayer(
          op: CapsuleOp(0.78, 0.30, 0.78, 0.52, 0.11),
          color: Color(0xFF27AE60),
        ),
        ShapeLayer(
          op: CapsuleOp(0.58, 0.52, 0.78, 0.52, 0.11),
          color: Color(0xFF27AE60),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 5,
      itemIndex: 6,
      name: 'Clover',
      aspectRatio: 1.0,
      primaryColor: Color(0xFF16A34A),
      accentColor: Color(0xFF4ADE80),
      layers: const [
        ShapeLayer(op: CircleOp(0.34, 0.34, 0.22), color: Color(0xFF16A34A)),
        ShapeLayer(op: CircleOp(0.66, 0.34, 0.22), color: Color(0xFF16A34A)),
        ShapeLayer(op: CircleOp(0.34, 0.64, 0.22), color: Color(0xFF16A34A)),
        ShapeLayer(op: CircleOp(0.66, 0.64, 0.22), color: Color(0xFF16A34A)),
        ShapeLayer(
          op: CapsuleOp(0.50, 0.64, 0.54, 0.90, 0.10),
          color: Color(0xFF15803D),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 5,
      itemIndex: 7,
      name: 'Acorn',
      aspectRatio: 0.85,
      primaryColor: Color(0xFFBD7838),
      accentColor: Color(0xFF6B3E17),
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.50, 0.60, 0.30, 0.30),
          color: Color(0xFFBD7838),
        ),
        ShapeLayer(
          op: RRectOp(0.16, 0.24, 0.68, 0.24, 0.12),
          color: Color(0xFF6B3E17),
        ),
        ShapeLayer(
          op: CapsuleOp(0.50, 0.24, 0.52, 0.10, 0.09),
          color: Color(0xFF6B3E17),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 5,
      itemIndex: 8,
      name: 'Tulip',
      aspectRatio: 0.80,
      primaryColor: Color(0xFFE91E63),
      accentColor: _cLeaf,
      layers: const [
        ShapeLayer(
          op: PolygonOp([
            (0.22, 0.16),
            (0.36, 0.34),
            (0.50, 0.14),
            (0.64, 0.34),
            (0.78, 0.16),
            (0.78, 0.48),
            (0.60, 0.60),
            (0.40, 0.60),
            (0.22, 0.48),
          ]),
          color: Color(0xFFE91E63),
        ),
        ShapeLayer(op: CapsuleOp(0.50, 0.56, 0.50, 0.90, 0.11), color: _cLeaf),
        ShapeLayer(
          op: EllipseOp(0.68, 0.74, 0.17, 0.09, angleRad: -0.4),
          color: _cLeaf,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 5,
      itemIndex: 9,
      name: 'Palm Tree',
      aspectRatio: 0.92,
      primaryColor: Color(0xFF22C55E),
      accentColor: Color(0xFF8D5524),
      layers: const [
        ShapeLayer(
          op: CapsuleOp(0.50, 0.34, 0.52, 0.88, 0.12),
          color: Color(0xFF8D5524),
        ),
        ShapeLayer(
          op: EllipseOp(0.28, 0.32, 0.22, 0.11, angleRad: -0.35),
          color: Color(0xFF22C55E),
        ),
        ShapeLayer(
          op: EllipseOp(0.72, 0.32, 0.22, 0.11, angleRad: 0.35),
          color: Color(0xFF22C55E),
        ),
        ShapeLayer(
          op: EllipseOp(0.50, 0.20, 0.22, 0.12),
          color: Color(0xFF16A34A),
        ),
      ],
    ),
  ],

  // 6. Weather & Sky (Lv 201..240)
  <ItemDef>[
    ItemDef(
      categoryIndex: 6,
      itemIndex: 0,
      name: 'Sun',
      aspectRatio: 1.0,
      primaryColor: Color(0xFFFFCA28),
      accentColor: Color(0xFFFF8F00),
      layers: const [
        ShapeLayer(op: CircleOp(0.50, 0.50, 0.29), color: Color(0xFFFFCA28)),
        ShapeLayer(
          op: TriangleOp(0.38, 0.26, 0.50, 0.08, 0.62, 0.26),
          color: Color(0xFFFF8F00),
        ),
        ShapeLayer(
          op: TriangleOp(0.38, 0.74, 0.50, 0.92, 0.62, 0.74),
          color: Color(0xFFFF8F00),
        ),
        ShapeLayer(
          op: TriangleOp(0.26, 0.38, 0.08, 0.50, 0.26, 0.62),
          color: Color(0xFFFF8F00),
        ),
        ShapeLayer(
          op: TriangleOp(0.74, 0.38, 0.92, 0.50, 0.74, 0.62),
          color: Color(0xFFFF8F00),
        ),
        ShapeLayer(
          op: CircleOp(0.50, 0.50, 0.23),
          color: Color(0xFFFFCA28),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 6,
      itemIndex: 1,
      name: 'Cloud',
      aspectRatio: 1.25,
      primaryColor: Color(0xFF7EC8FF),
      accentColor: _cWhite,
      layers: const [
        ShapeLayer(op: CircleOp(0.30, 0.58, 0.22), color: Color(0xFF7EC8FF)),
        ShapeLayer(op: CircleOp(0.50, 0.44, 0.28), color: Color(0xFF7EC8FF)),
        ShapeLayer(op: CircleOp(0.72, 0.58, 0.22), color: Color(0xFF7EC8FF)),
        ShapeLayer(
          op: RectOp(0.28, 0.52, 0.44, 0.28),
          color: Color(0xFF7EC8FF),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 6,
      itemIndex: 2,
      name: 'Moon',
      aspectRatio: 0.92,
      primaryColor: Color(0xFFFFD54F),
      accentColor: Color(0xFFFFB300),
      layers: const [
        ShapeLayer(
          op: CutoutMaskOp(CircleOp(0.56, 0.50, 0.39), [
            CircleOp(0.76, 0.44, 0.29),
          ]),
          color: Color(0xFFFFD54F),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 6,
      itemIndex: 3,
      name: 'Lightning',
      aspectRatio: 0.88,
      primaryColor: Color(0xFFFFD600),
      accentColor: Color(0xFFFFAB00),
      layers: const [
        ShapeLayer(
          op: PolygonOp([
            (0.62, 0.08),
            (0.18, 0.55),
            (0.46, 0.55),
            (0.32, 0.92),
            (0.84, 0.40),
            (0.54, 0.40),
          ]),
          color: Color(0xFFFFD600),
        ),
        ShapeLayer(
          op: CapsuleOp(0.52, 0.24, 0.44, 0.72, 0.11),
          color: Color(0xFFFFD600),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 6,
      itemIndex: 4,
      name: 'Raindrop',
      aspectRatio: 0.82,
      primaryColor: Color(0xFF29B6F6),
      accentColor: Color(0xFFB3E5FC),
      layers: const [
        ShapeLayer(op: CircleOp(0.50, 0.62, 0.30), color: Color(0xFF29B6F6)),
        ShapeLayer(
          op: TriangleOp(0.50, 0.10, 0.22, 0.58, 0.78, 0.58),
          color: Color(0xFF29B6F6),
        ),
        ShapeLayer(
          op: EllipseOp(0.38, 0.60, 0.06, 0.12, angleRad: 0.2),
          color: _cWhite,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 6,
      itemIndex: 5,
      name: 'Snowman',
      aspectRatio: 0.82,
      primaryColor: Color(0xFFE1F5FE),
      accentColor: _cRed,
      layers: const [
        ShapeLayer(op: CircleOp(0.50, 0.70, 0.24), color: Color(0xFFE1F5FE)),
        ShapeLayer(op: CircleOp(0.50, 0.38, 0.19), color: Color(0xFFE1F5FE)),
        ShapeLayer(op: RectOp(0.30, 0.18, 0.40, 0.10), color: _cInk),
        ShapeLayer(op: RectOp(0.36, 0.08, 0.28, 0.14), color: _cInk),
        ShapeLayer(
          op: RectOp(0.32, 0.50, 0.36, 0.07),
          color: _cRed,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 6,
      itemIndex: 6,
      name: 'Tornado',
      aspectRatio: 0.90,
      primaryColor: Color(0xFF78909C),
      accentColor: Color(0xFFB0BEC5),
      layers: const [
        ShapeLayer(
          op: RRectOp(0.14, 0.14, 0.72, 0.18, 0.08),
          color: Color(0xFF78909C),
        ),
        ShapeLayer(
          op: RRectOp(0.22, 0.34, 0.56, 0.18, 0.08),
          color: Color(0xFF90A4AE),
        ),
        ShapeLayer(
          op: RRectOp(0.30, 0.54, 0.40, 0.18, 0.08),
          color: Color(0xFF78909C),
        ),
        ShapeLayer(
          op: RRectOp(0.38, 0.72, 0.24, 0.18, 0.08),
          color: Color(0xFF607D8B),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 6,
      itemIndex: 7,
      name: 'Rainbow',
      aspectRatio: 1.25,
      primaryColor: _cRed,
      accentColor: _cGold,
      layers: const [
        ShapeLayer(
          op: CutoutMaskOp(CircleOp(0.50, 0.80, 0.62), [
            RectOp(0.0, 0.80, 1.0, 0.25),
          ]),
          color: _cRed,
        ),
        ShapeLayer(
          op: CutoutMaskOp(CircleOp(0.50, 0.80, 0.45), [
            RectOp(0.0, 0.80, 1.0, 0.25),
          ]),
          color: _cGold,
          inMask: false,
        ),
        ShapeLayer(
          op: CutoutMaskOp(CircleOp(0.50, 0.80, 0.28), [
            RectOp(0.0, 0.80, 1.0, 0.25),
          ]),
          color: Color(0xFF29B6F6),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 6,
      itemIndex: 8,
      name: 'Umbrella',
      aspectRatio: 0.96,
      primaryColor: Color(0xFFEF5350),
      accentColor: Color(0xFF5C6BC0),
      layers: const [
        ShapeLayer(
          op: CutoutMaskOp(EllipseOp(0.50, 0.50, 0.42, 0.36), [
            RectOp(0.0, 0.50, 1.0, 0.50),
          ]),
          color: Color(0xFFEF5350),
        ),
        ShapeLayer(op: CapsuleOp(0.50, 0.44, 0.50, 0.86, 0.11), color: _cStem),
        ShapeLayer(op: CapsuleOp(0.50, 0.86, 0.66, 0.86, 0.10), color: _cStem),
      ],
    ),
    ItemDef(
      categoryIndex: 6,
      itemIndex: 9,
      name: 'Comet',
      aspectRatio: 1.15,
      primaryColor: Color(0xFF42A5F5),
      accentColor: _cGold,
      layers: const [
        ShapeLayer(op: CircleOp(0.28, 0.68, 0.22), color: _cGold),
        ShapeLayer(
          op: TriangleOp(0.22, 0.52, 0.88, 0.14, 0.44, 0.80),
          color: Color(0xFF42A5F5),
        ),
        ShapeLayer(
          op: CircleOp(0.28, 0.68, 0.16),
          color: _cGold,
          inMask: false,
        ),
      ],
    ),
  ],

  // 7. Sweet Treats (Lv 241..280)
  <ItemDef>[
    ItemDef(
      categoryIndex: 7,
      itemIndex: 0,
      name: 'Ice Cream',
      aspectRatio: 0.78,
      primaryColor: _cPink,
      accentColor: Color(0xFFE0A458),
      layers: const [
        ShapeLayer(op: CircleOp(0.50, 0.32, 0.28), color: _cPink),
        ShapeLayer(
          op: TriangleOp(0.24, 0.44, 0.76, 0.44, 0.50, 0.92),
          color: Color(0xFFE0A458),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 7,
      itemIndex: 1,
      name: 'Cupcake',
      aspectRatio: 0.90,
      primaryColor: Color(0xFFFF75B5),
      accentColor: Color(0xFF7B4A21),
      layers: const [
        ShapeLayer(op: CircleOp(0.34, 0.42, 0.20), color: Color(0xFFFF75B5)),
        ShapeLayer(op: CircleOp(0.66, 0.42, 0.20), color: Color(0xFFFF75B5)),
        ShapeLayer(op: CircleOp(0.50, 0.28, 0.20), color: Color(0xFFFF9ECE)),
        ShapeLayer(
          op: PolygonOp([
            (0.20, 0.50),
            (0.80, 0.50),
            (0.68, 0.88),
            (0.32, 0.88),
          ]),
          color: Color(0xFF7B4A21),
        ),
        ShapeLayer(op: CircleOp(0.50, 0.12, 0.06), color: _cRed, inMask: false),
      ],
    ),
    ItemDef(
      categoryIndex: 7,
      itemIndex: 2,
      name: 'Lollipop',
      aspectRatio: 0.80,
      primaryColor: Color(0xFFF43F5E),
      accentColor: _cWhite,
      layers: const [
        ShapeLayer(op: CircleOp(0.50, 0.36, 0.28), color: Color(0xFFF43F5E)),
        ShapeLayer(op: CapsuleOp(0.50, 0.56, 0.50, 0.90, 0.11), color: _cWhite),
        ShapeLayer(
          op: CircleOp(0.50, 0.36, 0.14),
          color: _cGold,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 7,
      itemIndex: 3,
      name: 'Candy Cane',
      aspectRatio: 0.80,
      primaryColor: _cRed,
      accentColor: _cWhite,
      layers: const [
        ShapeLayer(op: CapsuleOp(0.36, 0.32, 0.36, 0.86, 0.13), color: _cRed),
        ShapeLayer(op: CapsuleOp(0.36, 0.30, 0.64, 0.30, 0.13), color: _cWhite),
        ShapeLayer(op: CapsuleOp(0.64, 0.30, 0.64, 0.44, 0.13), color: _cRed),
      ],
    ),
    ItemDef(
      categoryIndex: 7,
      itemIndex: 4,
      name: 'Cake Slice',
      aspectRatio: 1.05,
      primaryColor: _cCream,
      accentColor: _cRed,
      layers: const [
        ShapeLayer(
          op: PolygonOp([
            (0.14, 0.52),
            (0.82, 0.28),
            (0.86, 0.82),
            (0.14, 0.82),
          ]),
          color: _cCream,
        ),
        ShapeLayer(
          op: RectOp(0.14, 0.54, 0.72, 0.10),
          color: _cRed,
          inMask: false,
        ),
        ShapeLayer(op: CircleOp(0.62, 0.22, 0.08), color: _cRed, inMask: false),
      ],
    ),
    ItemDef(
      categoryIndex: 7,
      itemIndex: 5,
      name: 'Popsicle',
      aspectRatio: 0.75,
      primaryColor: Color(0xFFFB7185),
      accentColor: Color(0xFFE0A458),
      layers: const [
        ShapeLayer(
          op: RRectOp(0.24, 0.10, 0.52, 0.56, 0.24),
          color: Color(0xFFFB7185),
        ),
        ShapeLayer(
          op: CapsuleOp(0.50, 0.62, 0.50, 0.90, 0.11),
          color: Color(0xFFE0A458),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 7,
      itemIndex: 6,
      name: 'Cookie',
      aspectRatio: 1.0,
      primaryColor: Color(0xFFD99B52),
      accentColor: Color(0xFF5D3A1A),
      layers: const [
        ShapeLayer(op: CircleOp(0.50, 0.50, 0.38), color: Color(0xFFD99B52)),
        ShapeLayer(
          op: CircleOp(0.36, 0.38, 0.065),
          color: Color(0xFF5D3A1A),
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.62, 0.42, 0.06),
          color: Color(0xFF5D3A1A),
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.46, 0.64, 0.065),
          color: Color(0xFF5D3A1A),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 7,
      itemIndex: 7,
      name: 'Muffin',
      aspectRatio: 0.92,
      primaryColor: Color(0xFFC27B38),
      accentColor: Color(0xFF4F46E5),
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.50, 0.36, 0.36, 0.24),
          color: Color(0xFFC27B38),
        ),
        ShapeLayer(
          op: PolygonOp([
            (0.20, 0.46),
            (0.80, 0.46),
            (0.70, 0.88),
            (0.30, 0.88),
          ]),
          color: Color(0xFF818CF8),
        ),
        ShapeLayer(
          op: CircleOp(0.38, 0.32, 0.055),
          color: Color(0xFF312E81),
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.62, 0.36, 0.055),
          color: Color(0xFF312E81),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 7,
      itemIndex: 8,
      name: 'Pie Slice',
      aspectRatio: 1.10,
      primaryColor: Color(0xFFF59E0B),
      accentColor: _cRed,
      layers: const [
        ShapeLayer(
          op: TriangleOp(0.14, 0.50, 0.86, 0.20, 0.86, 0.80),
          color: Color(0xFFF59E0B),
        ),
        ShapeLayer(
          op: TriangleOp(0.24, 0.50, 0.78, 0.30, 0.78, 0.70),
          color: _cRed,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 7,
      itemIndex: 9,
      name: 'Chocolate',
      aspectRatio: 0.82,
      primaryColor: Color(0xFF6D3B1B),
      accentColor: _cGold,
      layers: const [
        ShapeLayer(
          op: RRectOp(0.22, 0.12, 0.56, 0.76, 0.08),
          color: Color(0xFF6D3B1B),
        ),
        ShapeLayer(
          op: RRectOp(0.20, 0.46, 0.60, 0.44, 0.06),
          color: _cRed,
          inMask: false,
        ),
      ],
    ),
  ],

  // 8. Food & Kitchen (Lv 281..320)
  <ItemDef>[
    ItemDef(
      categoryIndex: 8,
      itemIndex: 0,
      name: 'Burger',
      aspectRatio: 1.05,
      primaryColor: Color(0xFFF59E0B),
      accentColor: Color(0xFF7B4A21),
      layers: const [
        ShapeLayer(
          op: CutoutMaskOp(EllipseOp(0.50, 0.48, 0.38, 0.34), [
            RectOp(0.0, 0.48, 1.0, 0.52),
          ]),
          color: Color(0xFFF59E0B),
        ),
        ShapeLayer(
          op: RRectOp(0.12, 0.44, 0.76, 0.24, 0.08),
          color: Color(0xFF7B4A21),
        ),
        ShapeLayer(
          op: RRectOp(0.14, 0.64, 0.72, 0.20, 0.08),
          color: Color(0xFFF59E0B),
        ),
        ShapeLayer(
          op: RectOp(0.14, 0.48, 0.72, 0.06),
          color: _cLeaf,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 8,
      itemIndex: 1,
      name: 'Pizza Slice',
      aspectRatio: 0.92,
      primaryColor: _cGold,
      accentColor: _cRed,
      layers: const [
        ShapeLayer(
          op: RRectOp(0.16, 0.14, 0.68, 0.16, 0.08),
          color: Color(0xFFD97706),
        ),
        ShapeLayer(
          op: TriangleOp(0.18, 0.26, 0.82, 0.26, 0.50, 0.90),
          color: _cGold,
        ),
        ShapeLayer(
          op: CircleOp(0.44, 0.44, 0.075),
          color: _cRed,
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.58, 0.54, 0.065),
          color: _cRed,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 8,
      itemIndex: 2,
      name: 'Fries',
      aspectRatio: 0.88,
      primaryColor: _cRed,
      accentColor: _cGold,
      layers: const [
        ShapeLayer(op: RRectOp(0.24, 0.14, 0.52, 0.34, 0.06), color: _cGold),
        ShapeLayer(
          op: PolygonOp([
            (0.20, 0.42),
            (0.80, 0.42),
            (0.72, 0.88),
            (0.28, 0.88),
          ]),
          color: _cRed,
        ),
        ShapeLayer(
          op: RectOp(0.36, 0.14, 0.04, 0.26),
          color: Color(0xFFD97706),
          inMask: false,
        ),
        ShapeLayer(
          op: RectOp(0.58, 0.14, 0.04, 0.26),
          color: Color(0xFFD97706),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 8,
      itemIndex: 3,
      name: 'Coffee Mug',
      aspectRatio: 1.08,
      primaryColor: Color(0xFF0EA5E9),
      accentColor: Color(0xFF7B4A21),
      layers: const [
        ShapeLayer(
          op: RRectOp(0.18, 0.24, 0.50, 0.64, 0.10),
          color: Color(0xFF0EA5E9),
        ),
        ShapeLayer(
          op: CapsuleOp(0.66, 0.38, 0.82, 0.38, 0.11),
          color: Color(0xFF0284C7),
        ),
        ShapeLayer(
          op: CapsuleOp(0.82, 0.38, 0.82, 0.68, 0.11),
          color: Color(0xFF0284C7),
        ),
        ShapeLayer(
          op: CapsuleOp(0.66, 0.68, 0.82, 0.68, 0.11),
          color: Color(0xFF0284C7),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 8,
      itemIndex: 4,
      name: 'Teapot',
      aspectRatio: 1.15,
      primaryColor: Color(0xFF10B981),
      accentColor: _cGold,
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.48, 0.58, 0.30, 0.28),
          color: Color(0xFF10B981),
        ),
        ShapeLayer(op: CircleOp(0.48, 0.26, 0.11), color: _cGold),
        ShapeLayer(
          op: CapsuleOp(0.74, 0.56, 0.88, 0.38, 0.10),
          color: Color(0xFF059669),
        ),
        ShapeLayer(
          op: CapsuleOp(0.22, 0.48, 0.14, 0.66, 0.10),
          color: Color(0xFF059669),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 8,
      itemIndex: 5,
      name: 'Spoon',
      aspectRatio: 0.72,
      primaryColor: Color(0xFF94A3B8),
      accentColor: Color(0xFFCBD5E1),
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.50, 0.28, 0.24, 0.20),
          color: Color(0xFF94A3B8),
        ),
        ShapeLayer(
          op: CapsuleOp(0.50, 0.42, 0.50, 0.88, 0.11),
          color: Color(0xFFCBD5E1),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 8,
      itemIndex: 6,
      name: 'Fork',
      aspectRatio: 0.72,
      primaryColor: Color(0xFF94A3B8),
      accentColor: Color(0xFF64748B),
      layers: const [
        ShapeLayer(
          op: RRectOp(0.28, 0.12, 0.44, 0.28, 0.08),
          color: Color(0xFF94A3B8),
        ),
        ShapeLayer(
          op: CapsuleOp(0.50, 0.36, 0.50, 0.88, 0.11),
          color: Color(0xFF64748B),
        ),
        ShapeLayer(
          op: RectOp(0.40, 0.12, 0.06, 0.20),
          color: _cWhite,
          inMask: false,
        ),
        ShapeLayer(
          op: RectOp(0.54, 0.12, 0.06, 0.20),
          color: _cWhite,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 8,
      itemIndex: 7,
      name: 'Frying Pan',
      aspectRatio: 1.15,
      primaryColor: Color(0xFF334155),
      accentColor: _cGold,
      layers: const [
        ShapeLayer(op: CircleOp(0.38, 0.50, 0.28), color: Color(0xFF334155)),
        ShapeLayer(
          op: CapsuleOp(0.60, 0.50, 0.88, 0.50, 0.11),
          color: Color(0xFF64748B),
        ),
        ShapeLayer(
          op: CircleOp(0.38, 0.50, 0.16),
          color: _cWhite,
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.38, 0.50, 0.08),
          color: _cGold,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 8,
      itemIndex: 8,
      name: 'Milk Bottle',
      aspectRatio: 0.72,
      primaryColor: Color(0xFFE2E8F0),
      accentColor: Color(0xFF38BDF8),
      layers: const [
        ShapeLayer(
          op: RRectOp(0.26, 0.38, 0.48, 0.50, 0.10),
          color: Color(0xFFE2E8F0),
        ),
        ShapeLayer(
          op: RRectOp(0.34, 0.12, 0.32, 0.30, 0.08),
          color: Color(0xFF38BDF8),
        ),
        ShapeLayer(
          op: RectOp(0.26, 0.54, 0.48, 0.18),
          color: Color(0xFF38BDF8),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 8,
      itemIndex: 9,
      name: 'Croissant',
      aspectRatio: 1.25,
      primaryColor: Color(0xFFF59E0B),
      accentColor: Color(0xFFB45309),
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.50, 0.46, 0.36, 0.24),
          color: Color(0xFFF59E0B),
        ),
        ShapeLayer(op: CircleOp(0.22, 0.62, 0.15), color: Color(0xFFD97706)),
        ShapeLayer(op: CircleOp(0.78, 0.62, 0.15), color: Color(0xFFD97706)),
      ],
    ),
  ],

  // 9. Shapes & Gems (Lv 321..360)
  <ItemDef>[
    ItemDef(
      categoryIndex: 9,
      itemIndex: 0,
      name: 'Heart',
      aspectRatio: 1.0,
      primaryColor: Color(0xFFF43F5E),
      accentColor: Color(0xFFFDA4AF),
      layers: const [
        ShapeLayer(op: CircleOp(0.33, 0.36, 0.23), color: Color(0xFFF43F5E)),
        ShapeLayer(op: CircleOp(0.67, 0.36, 0.23), color: Color(0xFFF43F5E)),
        ShapeLayer(
          op: TriangleOp(0.12, 0.44, 0.88, 0.44, 0.50, 0.88),
          color: Color(0xFFF43F5E),
        ),
        ShapeLayer(
          op: CircleOp(0.30, 0.32, 0.07),
          color: _cWhite,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 9,
      itemIndex: 1,
      name: 'Star',
      aspectRatio: 1.0,
      primaryColor: _cGold,
      accentColor: _cAmber,
      layers: const [
        ShapeLayer(
          op: PolygonOp([
            (0.50, 0.08),
            (0.62, 0.34),
            (0.92, 0.38),
            (0.70, 0.58),
            (0.78, 0.88),
            (0.50, 0.72),
            (0.22, 0.88),
            (0.30, 0.58),
            (0.08, 0.38),
            (0.38, 0.34),
          ]),
          color: _cGold,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 9,
      itemIndex: 2,
      name: 'Diamond',
      aspectRatio: 1.0,
      primaryColor: Color(0xFF06B6D4),
      accentColor: Color(0xFFA5F3FC),
      layers: const [
        ShapeLayer(
          op: PolygonOp([
            (0.24, 0.20),
            (0.76, 0.20),
            (0.90, 0.42),
            (0.50, 0.88),
            (0.10, 0.42),
          ]),
          color: Color(0xFF06B6D4),
        ),
        ShapeLayer(
          op: TriangleOp(0.30, 0.42, 0.70, 0.42, 0.50, 0.88),
          color: Color(0xFF67E8F9),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 9,
      itemIndex: 3,
      name: 'Hexagon',
      aspectRatio: 1.0,
      primaryColor: Color(0xFF8B5CF6),
      accentColor: Color(0xFFC4B5FD),
      layers: const [
        ShapeLayer(
          op: PolygonOp([
            (0.50, 0.10),
            (0.86, 0.30),
            (0.86, 0.70),
            (0.50, 0.90),
            (0.14, 0.70),
            (0.14, 0.30),
          ]),
          color: Color(0xFF8B5CF6),
        ),
        ShapeLayer(
          op: PolygonOp([
            (0.50, 0.26),
            (0.70, 0.38),
            (0.70, 0.62),
            (0.50, 0.74),
            (0.30, 0.62),
            (0.30, 0.38),
          ]),
          color: Color(0xFFC4B5FD),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 9,
      itemIndex: 4,
      name: 'Shield',
      aspectRatio: 0.88,
      primaryColor: Color(0xFF2563EB),
      accentColor: _cGold,
      layers: const [
        ShapeLayer(
          op: PolygonOp([
            (0.16, 0.14),
            (0.84, 0.14),
            (0.82, 0.56),
            (0.50, 0.90),
            (0.18, 0.56),
          ]),
          color: Color(0xFF2563EB),
        ),
        ShapeLayer(
          op: TriangleOp(0.34, 0.32, 0.66, 0.32, 0.50, 0.66),
          color: _cGold,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 9,
      itemIndex: 5,
      name: 'Crown',
      aspectRatio: 1.15,
      primaryColor: _cGold,
      accentColor: Color(0xFF9333EA),
      layers: const [
        ShapeLayer(
          op: PolygonOp([
            (0.14, 0.80),
            (0.12, 0.26),
            (0.34, 0.48),
            (0.50, 0.16),
            (0.66, 0.48),
            (0.88, 0.26),
            (0.86, 0.80),
          ]),
          color: _cGold,
        ),
        ShapeLayer(
          op: CircleOp(0.50, 0.64, 0.065),
          color: _cRed,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 9,
      itemIndex: 6,
      name: 'Arrow',
      aspectRatio: 1.0,
      primaryColor: Color(0xFF10B981),
      accentColor: Color(0xFF6EE7B7),
      layers: const [
        ShapeLayer(
          op: TriangleOp(0.50, 0.10, 0.14, 0.52, 0.86, 0.52),
          color: Color(0xFF10B981),
        ),
        ShapeLayer(
          op: RRectOp(0.34, 0.44, 0.32, 0.44, 0.06),
          color: Color(0xFF059669),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 9,
      itemIndex: 7,
      name: 'Bell',
      aspectRatio: 0.94,
      primaryColor: _cGold,
      accentColor: _cAmber,
      layers: const [
        ShapeLayer(op: EllipseOp(0.50, 0.42, 0.26, 0.28), color: _cGold),
        ShapeLayer(
          op: PolygonOp([
            (0.24, 0.44),
            (0.76, 0.44),
            (0.88, 0.72),
            (0.12, 0.72),
          ]),
          color: _cGold,
        ),
        ShapeLayer(op: CircleOp(0.50, 0.78, 0.12), color: _cAmber),
      ],
    ),
    ItemDef(
      categoryIndex: 9,
      itemIndex: 8,
      name: 'Hourglass',
      aspectRatio: 0.82,
      primaryColor: Color(0xFFA855F7),
      accentColor: _cGold,
      layers: const [
        ShapeLayer(
          op: TriangleOp(0.16, 0.14, 0.84, 0.14, 0.50, 0.52),
          color: Color(0xFFA855F7),
        ),
        ShapeLayer(
          op: TriangleOp(0.50, 0.48, 0.16, 0.86, 0.84, 0.86),
          color: Color(0xFFA855F7),
        ),
        ShapeLayer(op: RRectOp(0.14, 0.10, 0.72, 0.12, 0.04), color: _cGold),
        ShapeLayer(op: RRectOp(0.14, 0.78, 0.72, 0.12, 0.04), color: _cGold),
      ],
    ),
    ItemDef(
      categoryIndex: 9,
      itemIndex: 9,
      name: 'Crystal',
      aspectRatio: 0.76,
      primaryColor: Color(0xFFEC4899),
      accentColor: Color(0xFFFBCFE8),
      layers: const [
        ShapeLayer(
          op: PolygonOp([
            (0.50, 0.08),
            (0.82, 0.34),
            (0.76, 0.76),
            (0.50, 0.92),
            (0.24, 0.76),
            (0.18, 0.34),
          ]),
          color: Color(0xFFEC4899),
        ),
        ShapeLayer(
          op: PolygonOp([
            (0.50, 0.18),
            (0.68, 0.38),
            (0.50, 0.76),
            (0.32, 0.38),
          ]),
          color: Color(0xFFFBCFE8),
          inMask: false,
        ),
      ],
    ),
  ],

  // 10. Vehicles (Lv 361..400)
  <ItemDef>[
    ItemDef(
      categoryIndex: 10,
      itemIndex: 0,
      name: 'Car',
      aspectRatio: 1.25,
      primaryColor: _cRed,
      accentColor: Color(0xFF93C5FD),
      layers: const [
        ShapeLayer(op: RRectOp(0.12, 0.42, 0.76, 0.32, 0.10), color: _cRed),
        ShapeLayer(
          op: PolygonOp([
            (0.24, 0.46),
            (0.34, 0.22),
            (0.66, 0.22),
            (0.76, 0.46),
          ]),
          color: _cRed,
        ),
        ShapeLayer(op: CircleOp(0.28, 0.74, 0.13), color: _cInk),
        ShapeLayer(op: CircleOp(0.72, 0.74, 0.13), color: _cInk),
        ShapeLayer(
          op: RectOp(0.32, 0.28, 0.36, 0.14),
          color: Color(0xFF93C5FD),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 10,
      itemIndex: 1,
      name: 'Truck',
      aspectRatio: 1.25,
      primaryColor: Color(0xFF0284C7),
      accentColor: _cGold,
      layers: const [
        ShapeLayer(
          op: RRectOp(0.10, 0.26, 0.54, 0.48, 0.08),
          color: Color(0xFF0284C7),
        ),
        ShapeLayer(op: RRectOp(0.56, 0.40, 0.32, 0.34, 0.08), color: _cGold),
        ShapeLayer(op: CircleOp(0.26, 0.74, 0.13), color: _cInk),
        ShapeLayer(op: CircleOp(0.74, 0.74, 0.13), color: _cInk),
      ],
    ),
    ItemDef(
      categoryIndex: 10,
      itemIndex: 2,
      name: 'Bus',
      aspectRatio: 1.25,
      primaryColor: _cGold,
      accentColor: _cAmber,
      layers: const [
        ShapeLayer(op: RRectOp(0.10, 0.24, 0.80, 0.50, 0.10), color: _cGold),
        ShapeLayer(op: CircleOp(0.28, 0.74, 0.13), color: _cInk),
        ShapeLayer(op: CircleOp(0.72, 0.74, 0.13), color: _cInk),
        ShapeLayer(
          op: RectOp(0.18, 0.32, 0.20, 0.16),
          color: Color(0xFF93C5FD),
          inMask: false,
        ),
        ShapeLayer(
          op: RectOp(0.42, 0.32, 0.20, 0.16),
          color: Color(0xFF93C5FD),
          inMask: false,
        ),
        ShapeLayer(
          op: RectOp(0.66, 0.32, 0.16, 0.16),
          color: Color(0xFF93C5FD),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 10,
      itemIndex: 3,
      name: 'Train',
      aspectRatio: 0.90,
      primaryColor: Color(0xFF16A34A),
      accentColor: _cRed,
      layers: const [
        ShapeLayer(
          op: RRectOp(0.20, 0.16, 0.60, 0.64, 0.14),
          color: Color(0xFF16A34A),
        ),
        ShapeLayer(
          op: RRectOp(0.28, 0.26, 0.44, 0.22, 0.06),
          color: Color(0xFFBAE6FD),
          inMask: false,
        ),
        ShapeLayer(op: CircleOp(0.32, 0.80, 0.11), color: _cInk),
        ShapeLayer(op: CircleOp(0.68, 0.80, 0.11), color: _cInk),
      ],
    ),
    ItemDef(
      categoryIndex: 10,
      itemIndex: 4,
      name: 'Airplane',
      aspectRatio: 1.15,
      primaryColor: Color(0xFF3B82F6),
      accentColor: Color(0xFF93C5FD),
      layers: const [
        ShapeLayer(
          op: CapsuleOp(0.50, 0.14, 0.50, 0.86, 0.13),
          color: Color(0xFF3B82F6),
        ),
        ShapeLayer(
          op: TriangleOp(0.50, 0.28, 0.10, 0.58, 0.90, 0.58),
          color: Color(0xFF60A5FA),
        ),
        ShapeLayer(
          op: TriangleOp(0.50, 0.68, 0.28, 0.88, 0.72, 0.88),
          color: Color(0xFF2563EB),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 10,
      itemIndex: 5,
      name: 'Rocket',
      aspectRatio: 0.80,
      primaryColor: _cWhite,
      accentColor: _cRed,
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.50, 0.44, 0.22, 0.34),
          color: Color(0xFFE2E8F0),
        ),
        ShapeLayer(
          op: TriangleOp(0.50, 0.08, 0.30, 0.34, 0.70, 0.34),
          color: _cRed,
        ),
        ShapeLayer(
          op: TriangleOp(0.28, 0.50, 0.12, 0.78, 0.36, 0.74),
          color: _cRed,
        ),
        ShapeLayer(
          op: TriangleOp(0.72, 0.50, 0.88, 0.78, 0.64, 0.74),
          color: _cRed,
        ),
        ShapeLayer(
          op: TriangleOp(0.36, 0.74, 0.64, 0.74, 0.50, 0.94),
          color: _cGold,
        ),
        ShapeLayer(
          op: CircleOp(0.50, 0.44, 0.10),
          color: Color(0xFF38BDF8),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 10,
      itemIndex: 6,
      name: 'Sailboat',
      aspectRatio: 1.0,
      primaryColor: _cWhite,
      accentColor: _cRed,
      layers: const [
        ShapeLayer(
          op: PolygonOp([
            (0.12, 0.64),
            (0.88, 0.64),
            (0.72, 0.88),
            (0.28, 0.88),
          ]),
          color: _cRed,
        ),
        ShapeLayer(op: CapsuleOp(0.48, 0.14, 0.48, 0.68, 0.10), color: _cStem),
        ShapeLayer(
          op: TriangleOp(0.50, 0.12, 0.20, 0.58, 0.50, 0.58),
          color: _cCream,
        ),
        ShapeLayer(
          op: TriangleOp(0.52, 0.20, 0.82, 0.58, 0.52, 0.58),
          color: Color(0xFF93C5FD),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 10,
      itemIndex: 7,
      name: 'Submarine',
      aspectRatio: 1.25,
      primaryColor: _cGold,
      accentColor: Color(0xFF0284C7),
      layers: const [
        ShapeLayer(op: EllipseOp(0.50, 0.58, 0.38, 0.24), color: _cGold),
        ShapeLayer(
          op: RRectOp(0.38, 0.20, 0.24, 0.22, 0.08),
          color: Color(0xFFF59E0B),
        ),
        ShapeLayer(
          op: CircleOp(0.34, 0.58, 0.075),
          color: Color(0xFF38BDF8),
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.56, 0.58, 0.075),
          color: Color(0xFF38BDF8),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 10,
      itemIndex: 8,
      name: 'Helicopter',
      aspectRatio: 1.22,
      primaryColor: Color(0xFF10B981),
      accentColor: Color(0xFF38BDF8),
      layers: const [
        ShapeLayer(op: RRectOp(0.14, 0.16, 0.72, 0.14, 0.06), color: _cInk),
        ShapeLayer(op: CapsuleOp(0.50, 0.24, 0.50, 0.46, 0.10), color: _cInk),
        ShapeLayer(
          op: EllipseOp(0.44, 0.54, 0.28, 0.22),
          color: Color(0xFF10B981),
        ),
        ShapeLayer(
          op: CapsuleOp(0.66, 0.54, 0.88, 0.50, 0.11),
          color: Color(0xFF059669),
        ),
        ShapeLayer(op: RRectOp(0.24, 0.74, 0.48, 0.12, 0.05), color: _cInk),
      ],
    ),
    ItemDef(
      categoryIndex: 10,
      itemIndex: 9,
      name: 'Scooter',
      aspectRatio: 1.15,
      primaryColor: Color(0xFFF43F5E),
      accentColor: _cInk,
      layers: const [
        ShapeLayer(
          op: CapsuleOp(0.68, 0.18, 0.68, 0.72, 0.11),
          color: Color(0xFFF43F5E),
        ),
        ShapeLayer(
          op: CapsuleOp(0.26, 0.72, 0.70, 0.72, 0.11),
          color: Color(0xFFF43F5E),
        ),
        ShapeLayer(op: CircleOp(0.26, 0.76, 0.13), color: _cInk),
        ShapeLayer(op: CircleOp(0.74, 0.76, 0.13), color: _cInk),
      ],
    ),
  ],

  // 11. Space & Sci-Fi (Lv 401..440)
  <ItemDef>[
    ItemDef(
      categoryIndex: 11,
      itemIndex: 0,
      name: 'Saturn',
      aspectRatio: 1.25,
      primaryColor: Color(0xFFF59E0B),
      accentColor: Color(0xFFA855F7),
      layers: const [
        ShapeLayer(op: CircleOp(0.50, 0.50, 0.28), color: Color(0xFFF59E0B)),
        ShapeLayer(
          op: EllipseOp(0.50, 0.52, 0.45, 0.15, angleRad: -0.35),
          color: Color(0xFFA855F7),
        ),
        ShapeLayer(
          op: CircleOp(0.50, 0.50, 0.26),
          color: Color(0xFFF59E0B),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 11,
      itemIndex: 1,
      name: 'UFO',
      aspectRatio: 1.25,
      primaryColor: Color(0xFF94A3B8),
      accentColor: Color(0xFF22D3EE),
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.50, 0.58, 0.42, 0.20),
          color: Color(0xFF94A3B8),
        ),
        ShapeLayer(op: CircleOp(0.50, 0.40, 0.22), color: Color(0xFF22D3EE)),
        ShapeLayer(
          op: CircleOp(0.26, 0.60, 0.055),
          color: _cGold,
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.50, 0.62, 0.055),
          color: _cGold,
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.74, 0.60, 0.055),
          color: _cGold,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 11,
      itemIndex: 2,
      name: 'Helmet',
      aspectRatio: 1.0,
      primaryColor: Color(0xFFE2E8F0),
      accentColor: Color(0xFF38BDF8),
      layers: const [
        ShapeLayer(
          op: RRectOp(0.18, 0.16, 0.64, 0.70, 0.28),
          color: Color(0xFFE2E8F0),
        ),
        ShapeLayer(
          op: RRectOp(0.28, 0.30, 0.44, 0.32, 0.14),
          color: Color(0xFF38BDF8),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 11,
      itemIndex: 3,
      name: 'Satellite',
      aspectRatio: 1.20,
      primaryColor: Color(0xFF60A5FA),
      accentColor: _cGold,
      layers: const [
        ShapeLayer(
          op: RRectOp(0.10, 0.34, 0.26, 0.32, 0.04),
          color: Color(0xFF2563EB),
        ),
        ShapeLayer(
          op: RRectOp(0.64, 0.34, 0.26, 0.32, 0.04),
          color: Color(0xFF2563EB),
        ),
        ShapeLayer(
          op: RRectOp(0.32, 0.28, 0.36, 0.44, 0.10),
          color: Color(0xFF94A3B8),
        ),
        ShapeLayer(op: CircleOp(0.50, 0.78, 0.10), color: _cGold),
      ],
    ),
    ItemDef(
      categoryIndex: 11,
      itemIndex: 4,
      name: 'Telescope',
      aspectRatio: 1.15,
      primaryColor: Color(0xFF6366F1),
      accentColor: _cInk,
      layers: const [
        ShapeLayer(
          op: CapsuleOp(0.20, 0.32, 0.78, 0.56, 0.15),
          color: Color(0xFF6366F1),
        ),
        ShapeLayer(op: CapsuleOp(0.50, 0.46, 0.32, 0.88, 0.10), color: _cInk),
        ShapeLayer(op: CapsuleOp(0.50, 0.46, 0.68, 0.88, 0.10), color: _cInk),
      ],
    ),
    ItemDef(
      categoryIndex: 11,
      itemIndex: 5,
      name: 'Alien',
      aspectRatio: 0.90,
      primaryColor: Color(0xFF84CC16),
      accentColor: _cInk,
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.50, 0.42, 0.34, 0.30),
          color: Color(0xFF84CC16),
        ),
        ShapeLayer(
          op: TriangleOp(0.22, 0.54, 0.78, 0.54, 0.50, 0.90),
          color: Color(0xFF84CC16),
        ),
        ShapeLayer(
          op: EllipseOp(0.35, 0.48, 0.09, 0.13, angleRad: -0.35),
          color: _cInk,
          inMask: false,
        ),
        ShapeLayer(
          op: EllipseOp(0.65, 0.48, 0.09, 0.13, angleRad: 0.35),
          color: _cInk,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 11,
      itemIndex: 6,
      name: 'Crater Moon',
      aspectRatio: 1.0,
      primaryColor: Color(0xFFCBD5E1),
      accentColor: Color(0xFF64748B),
      layers: const [
        ShapeLayer(op: CircleOp(0.50, 0.50, 0.38), color: Color(0xFFCBD5E1)),
        ShapeLayer(
          op: CircleOp(0.36, 0.36, 0.10),
          color: Color(0xFF94A3B8),
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.66, 0.56, 0.12),
          color: Color(0xFF94A3B8),
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.42, 0.70, 0.07),
          color: Color(0xFF94A3B8),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 11,
      itemIndex: 7,
      name: 'Starship',
      aspectRatio: 0.96,
      primaryColor: Color(0xFF38BDF8),
      accentColor: Color(0xFFF43F5E),
      layers: const [
        ShapeLayer(
          op: PolygonOp([
            (0.50, 0.10),
            (0.86, 0.82),
            (0.50, 0.66),
            (0.14, 0.82),
          ]),
          color: Color(0xFF38BDF8),
        ),
        ShapeLayer(
          op: CircleOp(0.50, 0.44, 0.11),
          color: Color(0xFFF43F5E),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 11,
      itemIndex: 8,
      name: 'Ray Gun',
      aspectRatio: 1.15,
      primaryColor: Color(0xFFF97316),
      accentColor: Color(0xFF06B6D4),
      layers: const [
        ShapeLayer(
          op: RRectOp(0.14, 0.28, 0.68, 0.28, 0.12),
          color: Color(0xFFF97316),
        ),
        ShapeLayer(
          op: CapsuleOp(0.30, 0.50, 0.22, 0.84, 0.12),
          color: Color(0xFF06B6D4),
        ),
        ShapeLayer(op: CircleOp(0.84, 0.42, 0.12), color: _cGold),
      ],
    ),
    ItemDef(
      categoryIndex: 11,
      itemIndex: 9,
      name: 'Meteor',
      aspectRatio: 1.0,
      primaryColor: Color(0xFFF97316),
      accentColor: Color(0xFF78350F),
      layers: const [
        ShapeLayer(op: CircleOp(0.34, 0.66, 0.24), color: Color(0xFF78350F)),
        ShapeLayer(
          op: TriangleOp(0.20, 0.50, 0.88, 0.12, 0.50, 0.82),
          color: Color(0xFFF97316),
        ),
      ],
    ),
  ],

  // 12. Music & Sound (Lv 441..480)
  <ItemDef>[
    ItemDef(
      categoryIndex: 12,
      itemIndex: 0,
      name: 'Guitar',
      aspectRatio: 0.80,
      primaryColor: Color(0xFFE07A22),
      accentColor: Color(0xFF7B4A21),
      layers: const [
        ShapeLayer(op: CircleOp(0.50, 0.72, 0.24), color: Color(0xFFE07A22)),
        ShapeLayer(op: CircleOp(0.50, 0.48, 0.18), color: Color(0xFFE07A22)),
        ShapeLayer(
          op: CapsuleOp(0.50, 0.40, 0.50, 0.12, 0.10),
          color: Color(0xFF7B4A21),
        ),
        ShapeLayer(op: CircleOp(0.50, 0.64, 0.08), color: _cInk, inMask: false),
      ],
    ),
    ItemDef(
      categoryIndex: 12,
      itemIndex: 1,
      name: 'Music Note',
      aspectRatio: 0.90,
      primaryColor: Color(0xFFEC4899),
      accentColor: Color(0xFFA855F7),
      layers: const [
        ShapeLayer(op: CircleOp(0.28, 0.74, 0.18), color: Color(0xFFEC4899)),
        ShapeLayer(op: CircleOp(0.72, 0.68, 0.18), color: Color(0xFFEC4899)),
        ShapeLayer(
          op: CapsuleOp(0.36, 0.68, 0.36, 0.22, 0.10),
          color: Color(0xFFA855F7),
        ),
        ShapeLayer(
          op: CapsuleOp(0.80, 0.62, 0.80, 0.18, 0.10),
          color: Color(0xFFA855F7),
        ),
        ShapeLayer(
          op: CapsuleOp(0.36, 0.22, 0.80, 0.18, 0.11),
          color: Color(0xFFA855F7),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 12,
      itemIndex: 2,
      name: 'Headphones',
      aspectRatio: 1.0,
      primaryColor: Color(0xFF3B82F6),
      accentColor: _cInk,
      layers: const [
        ShapeLayer(
          op: CutoutMaskOp(CircleOp(0.50, 0.52, 0.36), [
            RectOp(0.0, 0.60, 1.0, 0.40),
          ]),
          color: Color(0xFF3B82F6),
        ),
        ShapeLayer(op: RRectOp(0.14, 0.48, 0.22, 0.34, 0.10), color: _cInk),
        ShapeLayer(op: RRectOp(0.64, 0.48, 0.22, 0.34, 0.10), color: _cInk),
      ],
    ),
    ItemDef(
      categoryIndex: 12,
      itemIndex: 3,
      name: 'Microphone',
      aspectRatio: 0.78,
      primaryColor: Color(0xFF64748B),
      accentColor: _cInk,
      layers: const [
        ShapeLayer(op: CircleOp(0.50, 0.28, 0.20), color: Color(0xFF94A3B8)),
        ShapeLayer(op: RRectOp(0.36, 0.42, 0.28, 0.44, 0.10), color: _cInk),
      ],
    ),
    ItemDef(
      categoryIndex: 12,
      itemIndex: 4,
      name: 'Drum',
      aspectRatio: 1.15,
      primaryColor: _cRed,
      accentColor: _cCream,
      layers: const [
        ShapeLayer(op: RRectOp(0.14, 0.30, 0.72, 0.54, 0.12), color: _cRed),
        ShapeLayer(op: EllipseOp(0.50, 0.32, 0.36, 0.14), color: _cCream),
      ],
    ),
    ItemDef(
      categoryIndex: 12,
      itemIndex: 5,
      name: 'Trumpet',
      aspectRatio: 1.25,
      primaryColor: _cGold,
      accentColor: _cAmber,
      layers: const [
        ShapeLayer(op: CapsuleOp(0.16, 0.46, 0.68, 0.46, 0.12), color: _cGold),
        ShapeLayer(
          op: TriangleOp(0.54, 0.46, 0.88, 0.18, 0.88, 0.74),
          color: _cAmber,
        ),
        ShapeLayer(op: RRectOp(0.32, 0.52, 0.30, 0.22, 0.08), color: _cGold),
      ],
    ),
    ItemDef(
      categoryIndex: 12,
      itemIndex: 6,
      name: 'Saxophone',
      aspectRatio: 0.84,
      primaryColor: _cGold,
      accentColor: _cAmber,
      layers: const [
        ShapeLayer(op: CapsuleOp(0.34, 0.16, 0.44, 0.72, 0.11), color: _cGold),
        ShapeLayer(op: CapsuleOp(0.44, 0.72, 0.68, 0.72, 0.12), color: _cGold),
        ShapeLayer(
          op: TriangleOp(0.56, 0.70, 0.80, 0.46, 0.86, 0.74),
          color: _cAmber,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 12,
      itemIndex: 7,
      name: 'Speaker',
      aspectRatio: 0.82,
      primaryColor: Color(0xFF1E293B),
      accentColor: Color(0xFF38BDF8),
      layers: const [
        ShapeLayer(
          op: RRectOp(0.20, 0.12, 0.60, 0.76, 0.10),
          color: Color(0xFF1E293B),
        ),
        ShapeLayer(
          op: CircleOp(0.50, 0.30, 0.10),
          color: Color(0xFF38BDF8),
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.50, 0.62, 0.18),
          color: Color(0xFF38BDF8),
          inMask: false,
        ),
        ShapeLayer(op: CircleOp(0.50, 0.62, 0.08), color: _cInk, inMask: false),
      ],
    ),
    ItemDef(
      categoryIndex: 12,
      itemIndex: 8,
      name: 'Piano',
      aspectRatio: 1.15,
      primaryColor: _cInk,
      accentColor: _cWhite,
      layers: const [
        ShapeLayer(op: RRectOp(0.14, 0.22, 0.72, 0.58, 0.10), color: _cInk),
        ShapeLayer(
          op: RectOp(0.20, 0.48, 0.60, 0.24),
          color: _cWhite,
          inMask: false,
        ),
        ShapeLayer(
          op: RectOp(0.28, 0.48, 0.08, 0.14),
          color: _cInk,
          inMask: false,
        ),
        ShapeLayer(
          op: RectOp(0.46, 0.48, 0.08, 0.14),
          color: _cInk,
          inMask: false,
        ),
        ShapeLayer(
          op: RectOp(0.64, 0.48, 0.08, 0.14),
          color: _cInk,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 12,
      itemIndex: 9,
      name: 'Vinyl Disc',
      aspectRatio: 1.0,
      primaryColor: Color(0xFF1E293B),
      accentColor: _cRed,
      layers: const [
        ShapeLayer(op: CircleOp(0.50, 0.50, 0.39), color: Color(0xFF1E293B)),
        ShapeLayer(op: CircleOp(0.50, 0.50, 0.16), color: _cRed, inMask: false),
        ShapeLayer(
          op: CircleOp(0.50, 0.50, 0.05),
          color: _cWhite,
          inMask: false,
        ),
      ],
    ),
  ],

  // 13. Sports & Games (Lv 481..520)
  <ItemDef>[
    ItemDef(
      categoryIndex: 13,
      itemIndex: 0,
      name: 'Trophy',
      aspectRatio: 0.96,
      primaryColor: _cGold,
      accentColor: _cAmber,
      layers: const [
        ShapeLayer(
          op: PolygonOp([
            (0.24, 0.14),
            (0.76, 0.14),
            (0.66, 0.56),
            (0.34, 0.56),
          ]),
          color: _cGold,
        ),
        ShapeLayer(op: CircleOp(0.24, 0.30, 0.12), color: _cAmber),
        ShapeLayer(op: CircleOp(0.76, 0.30, 0.12), color: _cAmber),
        ShapeLayer(op: CapsuleOp(0.50, 0.52, 0.50, 0.76, 0.10), color: _cAmber),
        ShapeLayer(op: RRectOp(0.26, 0.72, 0.48, 0.16, 0.06), color: _cStem),
      ],
    ),
    ItemDef(
      categoryIndex: 13,
      itemIndex: 1,
      name: 'Soccer Ball',
      aspectRatio: 1.0,
      primaryColor: _cWhite,
      accentColor: _cInk,
      layers: const [
        ShapeLayer(op: CircleOp(0.50, 0.50, 0.39), color: Color(0xFFF1F5F9)),
        ShapeLayer(
          op: PolygonOp([
            (0.50, 0.34),
            (0.64, 0.44),
            (0.58, 0.62),
            (0.42, 0.62),
            (0.36, 0.44),
          ]),
          color: _cInk,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 13,
      itemIndex: 2,
      name: 'Basketball',
      aspectRatio: 1.0,
      primaryColor: Color(0xFFF97316),
      accentColor: _cInk,
      layers: const [
        ShapeLayer(op: CircleOp(0.50, 0.50, 0.39), color: Color(0xFFF97316)),
        ShapeLayer(
          op: RectOp(0.47, 0.12, 0.06, 0.76),
          color: _cInk,
          inMask: false,
        ),
        ShapeLayer(
          op: RectOp(0.12, 0.47, 0.76, 0.06),
          color: _cInk,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 13,
      itemIndex: 3,
      name: 'Baseball Bat',
      aspectRatio: 0.78,
      primaryColor: Color(0xFFD99B52),
      accentColor: _cStem,
      layers: const [
        ShapeLayer(
          op: CapsuleOp(0.50, 0.16, 0.50, 0.46, 0.15),
          color: Color(0xFFD99B52),
        ),
        ShapeLayer(op: CapsuleOp(0.50, 0.42, 0.50, 0.88, 0.11), color: _cStem),
      ],
    ),
    ItemDef(
      categoryIndex: 13,
      itemIndex: 4,
      name: 'Tennis Racket',
      aspectRatio: 0.78,
      primaryColor: Color(0xFF22C55E),
      accentColor: _cInk,
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.50, 0.34, 0.30, 0.24),
          color: Color(0xFF22C55E),
        ),
        ShapeLayer(op: CapsuleOp(0.50, 0.54, 0.50, 0.90, 0.11), color: _cInk),
        ShapeLayer(
          op: EllipseOp(0.50, 0.34, 0.20, 0.16),
          color: _cCream,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 13,
      itemIndex: 5,
      name: 'Bowling Pin',
      aspectRatio: 0.74,
      primaryColor: Color(0xFFF8FAFC),
      accentColor: _cRed,
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.50, 0.66, 0.28, 0.24),
          color: Color(0xFFF8FAFC),
        ),
        ShapeLayer(
          op: CapsuleOp(0.50, 0.20, 0.50, 0.52, 0.15),
          color: Color(0xFFF8FAFC),
        ),
        ShapeLayer(
          op: RectOp(0.36, 0.32, 0.28, 0.08),
          color: _cRed,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 13,
      itemIndex: 6,
      name: 'Dumbbell',
      aspectRatio: 1.25,
      primaryColor: Color(0xFF475569),
      accentColor: Color(0xFF94A3B8),
      layers: const [
        ShapeLayer(
          op: RRectOp(0.12, 0.24, 0.18, 0.52, 0.06),
          color: Color(0xFF334155),
        ),
        ShapeLayer(
          op: RRectOp(0.70, 0.24, 0.18, 0.52, 0.06),
          color: Color(0xFF334155),
        ),
        ShapeLayer(
          op: CapsuleOp(0.28, 0.50, 0.72, 0.50, 0.11),
          color: Color(0xFF94A3B8),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 13,
      itemIndex: 7,
      name: 'Whistle',
      aspectRatio: 1.20,
      primaryColor: Color(0xFF94A3B8),
      accentColor: _cGold,
      layers: const [
        ShapeLayer(op: CircleOp(0.36, 0.58, 0.26), color: Color(0xFF94A3B8)),
        ShapeLayer(op: RRectOp(0.34, 0.36, 0.52, 0.22, 0.06), color: _cGold),
      ],
    ),
    ItemDef(
      categoryIndex: 13,
      itemIndex: 8,
      name: 'Chess Rook',
      aspectRatio: 0.80,
      primaryColor: Color(0xFFE2E8F0),
      accentColor: Color(0xFF64748B),
      layers: const [
        ShapeLayer(
          op: RRectOp(0.24, 0.16, 0.52, 0.20, 0.05),
          color: Color(0xFFCBD5E1),
        ),
        ShapeLayer(
          op: RRectOp(0.32, 0.32, 0.36, 0.42, 0.04),
          color: Color(0xFFE2E8F0),
        ),
        ShapeLayer(
          op: RRectOp(0.20, 0.70, 0.60, 0.18, 0.06),
          color: Color(0xFF94A3B8),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 13,
      itemIndex: 9,
      name: 'Dice',
      aspectRatio: 1.0,
      primaryColor: _cWhite,
      accentColor: _cRed,
      layers: const [
        ShapeLayer(
          op: RRectOp(0.14, 0.14, 0.72, 0.72, 0.16),
          color: Color(0xFFF8FAFC),
        ),
        ShapeLayer(
          op: CircleOp(0.32, 0.32, 0.065),
          color: _cRed,
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.68, 0.32, 0.065),
          color: _cRed,
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.50, 0.50, 0.065),
          color: _cInk,
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.32, 0.68, 0.065),
          color: _cRed,
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.68, 0.68, 0.065),
          color: _cRed,
          inMask: false,
        ),
      ],
    ),
  ],
];
