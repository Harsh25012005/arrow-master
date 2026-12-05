import 'package:flutter/material.dart';

import 'item_shapes_part1.dart';
import 'shape_dsl.dart';

const _cWhite = Color(0xFFFFFFFF);
const _cInk = Color(0xFF141B34);
const _cLeaf = Color(0xFF2CB658);
const _cStem = Color(0xFF7B4A21);
const _cGold = Color(0xFFFFC82C);
const _cAmber = Color(0xFFFF961F);
const _cRed = Color(0xFFE83A4E);
const _cPink = Color(0xFFFF66A6);
const _cCream = Color(0xFFFFF3DC);

/// Builds Categories 14..26 (130 distinct, chunky solid vector silhouettes).
List<List<ItemDef>> buildItemsPart2() => <List<ItemDef>>[
  // 14. Home & Cozy (Lv 521..560)
  <ItemDef>[
    ItemDef(
      categoryIndex: 14,
      itemIndex: 0,
      name: 'House',
      aspectRatio: 1.0,
      primaryColor: Color(0xFFEA580C),
      accentColor: _cCream,
      layers: const [
        ShapeLayer(
          op: TriangleOp(0.50, 0.12, 0.10, 0.48, 0.90, 0.48),
          color: Color(0xFFEA580C),
        ),
        ShapeLayer(op: RRectOp(0.20, 0.44, 0.60, 0.44, 0.06), color: _cCream),
        ShapeLayer(
          op: RRectOp(0.42, 0.58, 0.16, 0.30, 0.04),
          color: _cStem,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 14,
      itemIndex: 1,
      name: 'Armchair',
      aspectRatio: 1.08,
      primaryColor: Color(0xFF0D9488),
      accentColor: _cStem,
      layers: const [
        ShapeLayer(
          op: RRectOp(0.22, 0.16, 0.56, 0.44, 0.14),
          color: Color(0xFF0D9488),
        ),
        ShapeLayer(
          op: RRectOp(0.14, 0.42, 0.72, 0.36, 0.12),
          color: Color(0xFF14B8A6),
        ),
        ShapeLayer(op: CapsuleOp(0.26, 0.72, 0.26, 0.88, 0.09), color: _cStem),
        ShapeLayer(op: CapsuleOp(0.74, 0.72, 0.74, 0.88, 0.09), color: _cStem),
      ],
    ),
    ItemDef(
      categoryIndex: 14,
      itemIndex: 2,
      name: 'Lamp',
      aspectRatio: 0.84,
      primaryColor: _cGold,
      accentColor: _cStem,
      layers: const [
        ShapeLayer(
          op: PolygonOp([
            (0.24, 0.14),
            (0.76, 0.14),
            (0.86, 0.50),
            (0.14, 0.50),
          ]),
          color: _cGold,
        ),
        ShapeLayer(op: CapsuleOp(0.50, 0.46, 0.50, 0.82, 0.10), color: _cStem),
        ShapeLayer(
          op: RRectOp(0.28, 0.76, 0.44, 0.14, 0.06),
          color: Color(0xFF94A3B8),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 14,
      itemIndex: 3,
      name: 'Clock',
      aspectRatio: 1.0,
      primaryColor: Color(0xFF3B82F6),
      accentColor: _cWhite,
      layers: const [
        ShapeLayer(op: CircleOp(0.50, 0.50, 0.38), color: Color(0xFF3B82F6)),
        ShapeLayer(
          op: CircleOp(0.50, 0.50, 0.28),
          color: _cWhite,
          inMask: false,
        ),
        ShapeLayer(
          op: CapsuleOp(0.50, 0.50, 0.50, 0.30, 0.03),
          color: _cInk,
          inMask: false,
        ),
        ShapeLayer(
          op: CapsuleOp(0.50, 0.50, 0.66, 0.50, 0.03),
          color: _cRed,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 14,
      itemIndex: 4,
      name: 'Bed',
      aspectRatio: 1.25,
      primaryColor: Color(0xFF6366F1),
      accentColor: _cStem,
      layers: const [
        ShapeLayer(op: RRectOp(0.12, 0.26, 0.22, 0.58, 0.06), color: _cStem),
        ShapeLayer(
          op: RRectOp(0.24, 0.44, 0.64, 0.32, 0.08),
          color: Color(0xFF6366F1),
        ),
        ShapeLayer(op: CapsuleOp(0.78, 0.68, 0.78, 0.86, 0.10), color: _cStem),
        ShapeLayer(
          op: RRectOp(0.28, 0.36, 0.20, 0.14, 0.05),
          color: _cWhite,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 14,
      itemIndex: 5,
      name: 'Door',
      aspectRatio: 0.74,
      primaryColor: Color(0xFFB45309),
      accentColor: _cGold,
      layers: const [
        ShapeLayer(
          op: RRectOp(0.24, 0.12, 0.52, 0.76, 0.06),
          color: Color(0xFFB45309),
        ),
        ShapeLayer(
          op: RRectOp(0.32, 0.20, 0.36, 0.24, 0.04),
          color: Color(0xFF92400E),
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.64, 0.52, 0.045),
          color: _cGold,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 14,
      itemIndex: 6,
      name: 'Key',
      aspectRatio: 1.22,
      primaryColor: _cGold,
      accentColor: _cAmber,
      layers: const [
        ShapeLayer(op: CircleOp(0.28, 0.50, 0.22), color: _cGold),
        ShapeLayer(op: CapsuleOp(0.42, 0.50, 0.86, 0.50, 0.11), color: _cAmber),
        ShapeLayer(op: RRectOp(0.66, 0.50, 0.18, 0.22, 0.05), color: _cGold),
        ShapeLayer(
          op: CircleOp(0.26, 0.50, 0.08),
          color: _cWhite,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 14,
      itemIndex: 7,
      name: 'Bathtub',
      aspectRatio: 1.22,
      primaryColor: Color(0xFFE2E8F0),
      accentColor: Color(0xFF38BDF8),
      layers: const [
        ShapeLayer(
          op: PolygonOp([
            (0.12, 0.42),
            (0.88, 0.42),
            (0.78, 0.78),
            (0.22, 0.78),
          ]),
          color: Color(0xFFE2E8F0),
        ),
        ShapeLayer(
          op: CapsuleOp(0.24, 0.30, 0.24, 0.48, 0.09),
          color: Color(0xFF94A3B8),
        ),
        ShapeLayer(
          op: CapsuleOp(0.28, 0.74, 0.24, 0.88, 0.09),
          color: Color(0xFF94A3B8),
        ),
        ShapeLayer(
          op: CapsuleOp(0.72, 0.74, 0.76, 0.88, 0.09),
          color: Color(0xFF94A3B8),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 14,
      itemIndex: 8,
      name: 'Vase',
      aspectRatio: 0.78,
      primaryColor: Color(0xFF0EA5E9),
      accentColor: Color(0xFFBAE6FD),
      layers: const [
        ShapeLayer(
          op: RRectOp(0.32, 0.16, 0.36, 0.18, 0.06),
          color: Color(0xFF0284C7),
        ),
        ShapeLayer(
          op: EllipseOp(0.50, 0.60, 0.30, 0.30),
          color: Color(0xFF0EA5E9),
        ),
        ShapeLayer(op: CircleOp(0.50, 0.32, 0.15), color: Color(0xFF0EA5E9)),
      ],
    ),
    ItemDef(
      categoryIndex: 14,
      itemIndex: 9,
      name: 'Chair',
      aspectRatio: 0.80,
      primaryColor: Color(0xFFC27B38),
      accentColor: Color(0xFF7B4A21),
      layers: const [
        ShapeLayer(
          op: RRectOp(0.28, 0.14, 0.44, 0.42, 0.08),
          color: Color(0xFFC27B38),
        ),
        ShapeLayer(
          op: RRectOp(0.22, 0.48, 0.56, 0.18, 0.06),
          color: Color(0xFF7B4A21),
        ),
        ShapeLayer(
          op: CapsuleOp(0.32, 0.62, 0.32, 0.88, 0.09),
          color: Color(0xFF7B4A21),
        ),
        ShapeLayer(
          op: CapsuleOp(0.68, 0.62, 0.68, 0.88, 0.09),
          color: Color(0xFF7B4A21),
        ),
      ],
    ),
  ],

  // 15. Fashion & Style (Lv 561..600)
  <ItemDef>[
    ItemDef(
      categoryIndex: 15,
      itemIndex: 0,
      name: 'T-Shirt',
      aspectRatio: 1.08,
      primaryColor: Color(0xFF3B82F6),
      accentColor: _cWhite,
      layers: const [
        ShapeLayer(
          op: RRectOp(0.28, 0.18, 0.44, 0.70, 0.06),
          color: Color(0xFF3B82F6),
        ),
        ShapeLayer(
          op: RRectOp(0.12, 0.18, 0.76, 0.28, 0.06),
          color: Color(0xFF2563EB),
        ),
        ShapeLayer(
          op: CircleOp(0.50, 0.18, 0.11),
          color: _cWhite,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 15,
      itemIndex: 1,
      name: 'Sneaker',
      aspectRatio: 1.25,
      primaryColor: _cRed,
      accentColor: _cWhite,
      layers: const [
        ShapeLayer(op: RRectOp(0.14, 0.32, 0.42, 0.42, 0.12), color: _cRed),
        ShapeLayer(op: RRectOp(0.14, 0.52, 0.74, 0.28, 0.12), color: _cRed),
        ShapeLayer(
          op: RectOp(0.14, 0.70, 0.74, 0.10),
          color: _cWhite,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 15,
      itemIndex: 2,
      name: 'Sun Hat',
      aspectRatio: 1.25,
      primaryColor: _cGold,
      accentColor: Color(0xFFEC4899),
      layers: const [
        ShapeLayer(op: EllipseOp(0.50, 0.42, 0.26, 0.26), color: _cGold),
        ShapeLayer(op: EllipseOp(0.50, 0.64, 0.42, 0.16), color: _cAmber),
        ShapeLayer(
          op: RectOp(0.28, 0.48, 0.44, 0.08),
          color: Color(0xFFEC4899),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 15,
      itemIndex: 3,
      name: 'Glasses',
      aspectRatio: 1.32,
      primaryColor: _cInk,
      accentColor: Color(0xFF38BDF8),
      layers: const [
        ShapeLayer(op: CircleOp(0.30, 0.52, 0.20), color: _cInk),
        ShapeLayer(op: CircleOp(0.70, 0.52, 0.20), color: _cInk),
        ShapeLayer(op: CapsuleOp(0.42, 0.48, 0.58, 0.48, 0.09), color: _cInk),
        ShapeLayer(
          op: CircleOp(0.30, 0.52, 0.12),
          color: Color(0xFF38BDF8),
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.70, 0.52, 0.12),
          color: Color(0xFF38BDF8),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 15,
      itemIndex: 4,
      name: 'Backpack',
      aspectRatio: 0.88,
      primaryColor: Color(0xFF10B981),
      accentColor: _cGold,
      layers: const [
        ShapeLayer(
          op: CapsuleOp(0.42, 0.18, 0.58, 0.18, 0.09),
          color: Color(0xFF047857),
        ),
        ShapeLayer(
          op: RRectOp(0.20, 0.22, 0.60, 0.66, 0.18),
          color: Color(0xFF10B981),
        ),
        ShapeLayer(
          op: RRectOp(0.28, 0.52, 0.44, 0.28, 0.08),
          color: _cGold,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 15,
      itemIndex: 5,
      name: 'Necktie',
      aspectRatio: 0.72,
      primaryColor: Color(0xFF7C3AED),
      accentColor: Color(0xFFC4B5FD),
      layers: const [
        ShapeLayer(
          op: PolygonOp([
            (0.34, 0.12),
            (0.66, 0.12),
            (0.60, 0.30),
            (0.40, 0.30),
          ]),
          color: Color(0xFF5B21B6),
        ),
        ShapeLayer(
          op: PolygonOp([
            (0.40, 0.26),
            (0.60, 0.26),
            (0.68, 0.72),
            (0.50, 0.90),
            (0.32, 0.72),
          ]),
          color: Color(0xFF7C3AED),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 15,
      itemIndex: 6,
      name: 'Dress',
      aspectRatio: 0.90,
      primaryColor: Color(0xFFEC4899),
      accentColor: Color(0xFFFBCFE8),
      layers: const [
        ShapeLayer(
          op: RRectOp(0.32, 0.14, 0.36, 0.34, 0.08),
          color: Color(0xFFDB2777),
        ),
        ShapeLayer(
          op: PolygonOp([
            (0.34, 0.42),
            (0.66, 0.42),
            (0.84, 0.86),
            (0.16, 0.86),
          ]),
          color: Color(0xFFEC4899),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 15,
      itemIndex: 7,
      name: 'Handbag',
      aspectRatio: 1.0,
      primaryColor: Color(0xFFD946EF),
      accentColor: _cGold,
      layers: const [
        ShapeLayer(op: CapsuleOp(0.38, 0.22, 0.62, 0.22, 0.09), color: _cGold),
        ShapeLayer(op: CapsuleOp(0.36, 0.22, 0.36, 0.40, 0.09), color: _cGold),
        ShapeLayer(op: CapsuleOp(0.64, 0.22, 0.64, 0.40, 0.09), color: _cGold),
        ShapeLayer(
          op: RRectOp(0.18, 0.36, 0.64, 0.50, 0.12),
          color: Color(0xFFD946EF),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 15,
      itemIndex: 8,
      name: 'Mitten',
      aspectRatio: 0.88,
      primaryColor: _cRed,
      accentColor: _cWhite,
      layers: const [
        ShapeLayer(op: RRectOp(0.28, 0.14, 0.46, 0.66, 0.22), color: _cRed),
        ShapeLayer(op: CapsuleOp(0.26, 0.56, 0.16, 0.42, 0.11), color: _cRed),
        ShapeLayer(op: RRectOp(0.24, 0.72, 0.52, 0.16, 0.06), color: _cWhite),
      ],
    ),
    ItemDef(
      categoryIndex: 15,
      itemIndex: 9,
      name: 'Bowtie',
      aspectRatio: 1.25,
      primaryColor: Color(0xFFE11D48),
      accentColor: Color(0xFFFDA4AF),
      layers: const [
        ShapeLayer(
          op: TriangleOp(0.50, 0.50, 0.14, 0.22, 0.14, 0.78),
          color: Color(0xFFE11D48),
        ),
        ShapeLayer(
          op: TriangleOp(0.50, 0.50, 0.86, 0.22, 0.86, 0.78),
          color: Color(0xFFE11D48),
        ),
        ShapeLayer(op: CircleOp(0.50, 0.50, 0.14), color: Color(0xFF9F1239)),
      ],
    ),
  ],

  // 16. Tools & Craft (Lv 601..640)
  <ItemDef>[
    ItemDef(
      categoryIndex: 16,
      itemIndex: 0,
      name: 'Hammer',
      aspectRatio: 0.94,
      primaryColor: Color(0xFF64748B),
      accentColor: _cStem,
      layers: const [
        ShapeLayer(
          op: RRectOp(0.18, 0.14, 0.64, 0.26, 0.08),
          color: Color(0xFF64748B),
        ),
        ShapeLayer(op: CapsuleOp(0.50, 0.34, 0.50, 0.88, 0.11), color: _cStem),
      ],
    ),
    ItemDef(
      categoryIndex: 16,
      itemIndex: 1,
      name: 'Wrench',
      aspectRatio: 0.82,
      primaryColor: Color(0xFF94A3B8),
      accentColor: Color(0xFF475569),
      layers: const [
        ShapeLayer(
          op: CapsuleOp(0.50, 0.32, 0.50, 0.86, 0.12),
          color: Color(0xFF94A3B8),
        ),
        ShapeLayer(
          op: CutoutMaskOp(CircleOp(0.50, 0.26, 0.22), [
            RectOp(0.41, 0.0, 0.18, 0.24),
          ]),
          color: Color(0xFF64748B),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 16,
      itemIndex: 2,
      name: 'Screwdriver',
      aspectRatio: 0.74,
      primaryColor: Color(0xFFEF4444),
      accentColor: Color(0xFF94A3B8),
      layers: const [
        ShapeLayer(
          op: CapsuleOp(0.50, 0.14, 0.50, 0.44, 0.10),
          color: Color(0xFF94A3B8),
        ),
        ShapeLayer(
          op: RRectOp(0.32, 0.42, 0.36, 0.46, 0.14),
          color: Color(0xFFEF4444),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 16,
      itemIndex: 3,
      name: 'Saw',
      aspectRatio: 1.25,
      primaryColor: Color(0xFF94A3B8),
      accentColor: _cAmber,
      layers: const [
        ShapeLayer(op: RRectOp(0.12, 0.28, 0.26, 0.44, 0.10), color: _cAmber),
        ShapeLayer(
          op: PolygonOp([
            (0.34, 0.34),
            (0.88, 0.44),
            (0.88, 0.68),
            (0.34, 0.68),
          ]),
          color: Color(0xFF94A3B8),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 16,
      itemIndex: 4,
      name: 'Axe',
      aspectRatio: 0.96,
      primaryColor: Color(0xFF64748B),
      accentColor: _cStem,
      layers: const [
        ShapeLayer(op: CapsuleOp(0.54, 0.16, 0.54, 0.88, 0.11), color: _cStem),
        ShapeLayer(
          op: PolygonOp([
            (0.16, 0.18),
            (0.60, 0.24),
            (0.60, 0.48),
            (0.16, 0.56),
          ]),
          color: Color(0xFF64748B),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 16,
      itemIndex: 5,
      name: 'Paintbrush',
      aspectRatio: 0.76,
      primaryColor: Color(0xFFEC4899),
      accentColor: _cStem,
      layers: const [
        ShapeLayer(
          op: PolygonOp([
            (0.24, 0.40),
            (0.76, 0.40),
            (0.68, 0.12),
            (0.32, 0.12),
          ]),
          color: Color(0xFFEC4899),
        ),
        ShapeLayer(
          op: RRectOp(0.24, 0.38, 0.52, 0.16, 0.04),
          color: Color(0xFF94A3B8),
        ),
        ShapeLayer(op: CapsuleOp(0.50, 0.50, 0.50, 0.88, 0.11), color: _cStem),
      ],
    ),
    ItemDef(
      categoryIndex: 16,
      itemIndex: 6,
      name: 'Scissors',
      aspectRatio: 0.90,
      primaryColor: Color(0xFF64748B),
      accentColor: _cRed,
      layers: const [
        ShapeLayer(
          op: CapsuleOp(0.36, 0.58, 0.64, 0.14, 0.10),
          color: Color(0xFF64748B),
        ),
        ShapeLayer(
          op: CapsuleOp(0.64, 0.58, 0.36, 0.14, 0.10),
          color: Color(0xFF94A3B8),
        ),
        ShapeLayer(op: CircleOp(0.34, 0.74, 0.16), color: _cRed),
        ShapeLayer(op: CircleOp(0.66, 0.74, 0.16), color: _cRed),
      ],
    ),
    ItemDef(
      categoryIndex: 16,
      itemIndex: 7,
      name: 'Flashlight',
      aspectRatio: 0.82,
      primaryColor: Color(0xFF334155),
      accentColor: _cGold,
      layers: const [
        ShapeLayer(
          op: PolygonOp([
            (0.20, 0.14),
            (0.80, 0.14),
            (0.68, 0.44),
            (0.32, 0.44),
          ]),
          color: _cGold,
        ),
        ShapeLayer(
          op: RRectOp(0.34, 0.40, 0.32, 0.48, 0.08),
          color: Color(0xFF334155),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 16,
      itemIndex: 8,
      name: 'Magnet',
      aspectRatio: 0.95,
      primaryColor: _cRed,
      accentColor: Color(0xFFCBD5E1),
      layers: const [
        ShapeLayer(op: CapsuleOp(0.28, 0.20, 0.28, 0.66, 0.12), color: _cRed),
        ShapeLayer(op: CapsuleOp(0.72, 0.20, 0.72, 0.66, 0.12), color: _cRed),
        ShapeLayer(op: CapsuleOp(0.28, 0.68, 0.72, 0.68, 0.14), color: _cRed),
        ShapeLayer(
          op: RectOp(0.16, 0.14, 0.24, 0.16),
          color: Color(0xFFCBD5E1),
          inMask: false,
        ),
        ShapeLayer(
          op: RectOp(0.60, 0.14, 0.24, 0.16),
          color: Color(0xFFCBD5E1),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 16,
      itemIndex: 9,
      name: 'Padlock',
      aspectRatio: 0.86,
      primaryColor: _cGold,
      accentColor: Color(0xFF94A3B8),
      layers: const [
        ShapeLayer(
          op: CutoutMaskOp(CircleOp(0.50, 0.36, 0.24), [
            RectOp(0.0, 0.44, 1.0, 0.6),
          ]),
          color: Color(0xFF94A3B8),
        ),
        ShapeLayer(op: RRectOp(0.20, 0.38, 0.60, 0.48, 0.12), color: _cGold),
        ShapeLayer(op: CircleOp(0.50, 0.60, 0.07), color: _cInk, inMask: false),
      ],
    ),
  ],

  // 17. School & Office (Lv 641..680)
  <ItemDef>[
    ItemDef(
      categoryIndex: 17,
      itemIndex: 0,
      name: 'Pencil',
      aspectRatio: 0.74,
      primaryColor: _cGold,
      accentColor: Color(0xFFF43F5E),
      layers: const [
        ShapeLayer(
          op: TriangleOp(0.50, 0.08, 0.30, 0.32, 0.70, 0.32),
          color: _cCream,
        ),
        ShapeLayer(op: RectOp(0.30, 0.30, 0.40, 0.46), color: _cGold),
        ShapeLayer(
          op: RRectOp(0.30, 0.72, 0.40, 0.18, 0.08),
          color: Color(0xFFF43F5E),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 17,
      itemIndex: 1,
      name: 'Book',
      aspectRatio: 0.90,
      primaryColor: Color(0xFF2563EB),
      accentColor: _cWhite,
      layers: const [
        ShapeLayer(
          op: RRectOp(0.20, 0.14, 0.60, 0.72, 0.08),
          color: Color(0xFF2563EB),
        ),
        ShapeLayer(
          op: RectOp(0.26, 0.68, 0.50, 0.12),
          color: _cWhite,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 17,
      itemIndex: 2,
      name: 'Grad Cap',
      aspectRatio: 1.25,
      primaryColor: Color(0xFF1E293B),
      accentColor: _cGold,
      layers: const [
        ShapeLayer(
          op: PolygonOp([
            (0.50, 0.16),
            (0.90, 0.38),
            (0.50, 0.58),
            (0.10, 0.38),
          ]),
          color: Color(0xFF1E293B),
        ),
        ShapeLayer(
          op: RRectOp(0.28, 0.46, 0.44, 0.28, 0.08),
          color: Color(0xFF334155),
        ),
        ShapeLayer(op: CapsuleOp(0.84, 0.38, 0.84, 0.74, 0.09), color: _cGold),
      ],
    ),
    ItemDef(
      categoryIndex: 17,
      itemIndex: 3,
      name: 'Ruler',
      aspectRatio: 0.75,
      primaryColor: _cGold,
      accentColor: _cAmber,
      layers: const [
        ShapeLayer(op: RRectOp(0.28, 0.10, 0.44, 0.80, 0.06), color: _cGold),
        ShapeLayer(
          op: RectOp(0.28, 0.26, 0.18, 0.05),
          color: _cInk,
          inMask: false,
        ),
        ShapeLayer(
          op: RectOp(0.28, 0.46, 0.24, 0.05),
          color: _cInk,
          inMask: false,
        ),
        ShapeLayer(
          op: RectOp(0.28, 0.66, 0.18, 0.05),
          color: _cInk,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 17,
      itemIndex: 4,
      name: 'Envelope',
      aspectRatio: 1.25,
      primaryColor: _cWhite,
      accentColor: _cRed,
      layers: const [
        ShapeLayer(
          op: RRectOp(0.12, 0.24, 0.76, 0.52, 0.08),
          color: Color(0xFFE2E8F0),
        ),
        ShapeLayer(
          op: TriangleOp(0.14, 0.26, 0.86, 0.26, 0.50, 0.56),
          color: Color(0xFFCBD5E1),
          inMask: false,
        ),
        ShapeLayer(op: CircleOp(0.50, 0.54, 0.07), color: _cRed, inMask: false),
      ],
    ),
    ItemDef(
      categoryIndex: 17,
      itemIndex: 5,
      name: 'Briefcase',
      aspectRatio: 1.20,
      primaryColor: Color(0xFF7B4A21),
      accentColor: _cGold,
      layers: const [
        ShapeLayer(op: CapsuleOp(0.40, 0.20, 0.60, 0.20, 0.09), color: _cInk),
        ShapeLayer(
          op: RRectOp(0.12, 0.28, 0.76, 0.58, 0.10),
          color: Color(0xFF7B4A21),
        ),
        ShapeLayer(
          op: RRectOp(0.42, 0.48, 0.16, 0.14, 0.04),
          color: _cGold,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 17,
      itemIndex: 6,
      name: 'Folder',
      aspectRatio: 1.15,
      primaryColor: Color(0xFFF59E0B),
      accentColor: _cGold,
      layers: const [
        ShapeLayer(
          op: RRectOp(0.14, 0.20, 0.36, 0.22, 0.06),
          color: Color(0xFFD97706),
        ),
        ShapeLayer(
          op: RRectOp(0.14, 0.30, 0.72, 0.54, 0.08),
          color: Color(0xFFF59E0B),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 17,
      itemIndex: 7,
      name: 'Pushpin',
      aspectRatio: 0.78,
      primaryColor: _cRed,
      accentColor: Color(0xFF94A3B8),
      layers: const [
        ShapeLayer(op: RRectOp(0.24, 0.14, 0.52, 0.20, 0.08), color: _cRed),
        ShapeLayer(
          op: PolygonOp([
            (0.34, 0.30),
            (0.66, 0.30),
            (0.76, 0.58),
            (0.24, 0.58),
          ]),
          color: _cRed,
        ),
        ShapeLayer(
          op: CapsuleOp(0.50, 0.54, 0.50, 0.88, 0.10),
          color: Color(0xFF94A3B8),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 17,
      itemIndex: 8,
      name: 'Notebook',
      aspectRatio: 0.88,
      primaryColor: Color(0xFF10B981),
      accentColor: _cWhite,
      layers: const [
        ShapeLayer(
          op: RRectOp(0.20, 0.14, 0.62, 0.72, 0.08),
          color: Color(0xFF10B981),
        ),
        ShapeLayer(
          op: RectOp(0.20, 0.14, 0.14, 0.72),
          color: Color(0xFF047857),
          inMask: false,
        ),
        ShapeLayer(
          op: RectOp(0.42, 0.32, 0.28, 0.12),
          color: _cWhite,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 17,
      itemIndex: 9,
      name: 'Globe',
      aspectRatio: 0.90,
      primaryColor: Color(0xFF0284C7),
      accentColor: _cLeaf,
      layers: const [
        ShapeLayer(op: CircleOp(0.50, 0.42, 0.28), color: Color(0xFF0284C7)),
        ShapeLayer(op: CapsuleOp(0.50, 0.68, 0.50, 0.86, 0.10), color: _cStem),
        ShapeLayer(op: RRectOp(0.28, 0.76, 0.44, 0.14, 0.06), color: _cStem),
        ShapeLayer(
          op: EllipseOp(0.44, 0.38, 0.12, 0.10),
          color: _cLeaf,
          inMask: false,
        ),
        ShapeLayer(
          op: EllipseOp(0.60, 0.52, 0.10, 0.08),
          color: _cLeaf,
          inMask: false,
        ),
      ],
    ),
  ],

  // 18. Tech & Gadgets (Lv 681..720)
  <ItemDef>[
    ItemDef(
      categoryIndex: 18,
      itemIndex: 0,
      name: 'Phone',
      aspectRatio: 0.72,
      primaryColor: Color(0xFF1E293B),
      accentColor: Color(0xFF38BDF8),
      layers: const [
        ShapeLayer(
          op: RRectOp(0.24, 0.10, 0.52, 0.80, 0.12),
          color: Color(0xFF1E293B),
        ),
        ShapeLayer(
          op: RRectOp(0.30, 0.18, 0.40, 0.58, 0.04),
          color: Color(0xFF38BDF8),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 18,
      itemIndex: 1,
      name: 'Laptop',
      aspectRatio: 1.25,
      primaryColor: Color(0xFF475569),
      accentColor: Color(0xFF38BDF8),
      layers: const [
        ShapeLayer(
          op: RRectOp(0.20, 0.18, 0.60, 0.44, 0.06),
          color: Color(0xFF475569),
        ),
        ShapeLayer(
          op: RRectOp(0.10, 0.60, 0.80, 0.20, 0.06),
          color: Color(0xFF94A3B8),
        ),
        ShapeLayer(
          op: RectOp(0.26, 0.24, 0.48, 0.32),
          color: Color(0xFF38BDF8),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 18,
      itemIndex: 2,
      name: 'Camera',
      aspectRatio: 1.20,
      primaryColor: Color(0xFF334155),
      accentColor: Color(0xFF38BDF8),
      layers: const [
        ShapeLayer(
          op: RRectOp(0.34, 0.18, 0.32, 0.18, 0.06),
          color: Color(0xFF475569),
        ),
        ShapeLayer(
          op: RRectOp(0.14, 0.28, 0.72, 0.54, 0.12),
          color: Color(0xFF334155),
        ),
        ShapeLayer(
          op: CircleOp(0.50, 0.55, 0.16),
          color: Color(0xFF38BDF8),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 18,
      itemIndex: 3,
      name: 'Gamepad',
      aspectRatio: 1.25,
      primaryColor: Color(0xFF6366F1),
      accentColor: _cPink,
      layers: const [
        ShapeLayer(
          op: RRectOp(0.16, 0.30, 0.68, 0.36, 0.16),
          color: Color(0xFF6366F1),
        ),
        ShapeLayer(op: CircleOp(0.26, 0.60, 0.18), color: Color(0xFF4F46E5)),
        ShapeLayer(op: CircleOp(0.74, 0.60, 0.18), color: Color(0xFF4F46E5)),
        ShapeLayer(
          op: CircleOp(0.68, 0.44, 0.055),
          color: _cPink,
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.76, 0.52, 0.055),
          color: _cGold,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 18,
      itemIndex: 4,
      name: 'Robot',
      aspectRatio: 0.92,
      primaryColor: Color(0xFF64748B),
      accentColor: Color(0xFF22D3EE),
      layers: const [
        ShapeLayer(op: CapsuleOp(0.50, 0.24, 0.50, 0.10, 0.09), color: _cRed),
        ShapeLayer(
          op: RRectOp(0.20, 0.22, 0.60, 0.34, 0.10),
          color: Color(0xFF64748B),
        ),
        ShapeLayer(
          op: RRectOp(0.16, 0.52, 0.68, 0.36, 0.10),
          color: Color(0xFF475569),
        ),
        ShapeLayer(
          op: CircleOp(0.38, 0.38, 0.06),
          color: Color(0xFF22D3EE),
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.62, 0.38, 0.06),
          color: Color(0xFF22D3EE),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 18,
      itemIndex: 5,
      name: 'Battery',
      aspectRatio: 0.80,
      primaryColor: Color(0xFF22C55E),
      accentColor: Color(0xFF94A3B8),
      layers: const [
        ShapeLayer(
          op: RRectOp(0.36, 0.12, 0.28, 0.14, 0.04),
          color: Color(0xFF94A3B8),
        ),
        ShapeLayer(
          op: RRectOp(0.24, 0.22, 0.52, 0.66, 0.08),
          color: Color(0xFF22C55E),
        ),
        ShapeLayer(
          op: RectOp(0.32, 0.44, 0.36, 0.34),
          color: Color(0xFF86EFAC),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 18,
      itemIndex: 6,
      name: 'TV Screen',
      aspectRatio: 1.22,
      primaryColor: Color(0xFF334155),
      accentColor: Color(0xFF38BDF8),
      layers: const [
        ShapeLayer(
          op: RRectOp(0.12, 0.22, 0.76, 0.52, 0.08),
          color: Color(0xFF334155),
        ),
        ShapeLayer(
          op: CapsuleOp(0.50, 0.70, 0.50, 0.86, 0.10),
          color: Color(0xFF475569),
        ),
        ShapeLayer(
          op: RRectOp(0.30, 0.78, 0.40, 0.12, 0.05),
          color: Color(0xFF475569),
        ),
        ShapeLayer(
          op: RectOp(0.18, 0.28, 0.64, 0.38),
          color: Color(0xFF38BDF8),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 18,
      itemIndex: 7,
      name: 'Smartwatch',
      aspectRatio: 0.76,
      primaryColor: Color(0xFF3B82F6),
      accentColor: _cInk,
      layers: const [
        ShapeLayer(
          op: RRectOp(0.34, 0.10, 0.32, 0.80, 0.08),
          color: Color(0xFF3B82F6),
        ),
        ShapeLayer(op: RRectOp(0.22, 0.28, 0.56, 0.44, 0.12), color: _cInk),
        ShapeLayer(
          op: CircleOp(0.50, 0.50, 0.10),
          color: Color(0xFF22D3EE),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 18,
      itemIndex: 8,
      name: 'Mouse',
      aspectRatio: 0.78,
      primaryColor: Color(0xFF64748B),
      accentColor: Color(0xFF38BDF8),
      layers: const [
        ShapeLayer(
          op: RRectOp(0.26, 0.16, 0.48, 0.72, 0.22),
          color: Color(0xFF64748B),
        ),
        ShapeLayer(
          op: RectOp(0.47, 0.24, 0.06, 0.16),
          color: Color(0xFF38BDF8),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 18,
      itemIndex: 9,
      name: 'USB Drive',
      aspectRatio: 0.75,
      primaryColor: Color(0xFF0EA5E9),
      accentColor: Color(0xFFCBD5E1),
      layers: const [
        ShapeLayer(
          op: RRectOp(0.32, 0.12, 0.36, 0.24, 0.04),
          color: Color(0xFFCBD5E1),
        ),
        ShapeLayer(
          op: RRectOp(0.26, 0.32, 0.48, 0.56, 0.10),
          color: Color(0xFF0EA5E9),
        ),
      ],
    ),
  ],

  // 19. Landmarks & World (Lv 721..760)
  <ItemDef>[
    ItemDef(
      categoryIndex: 19,
      itemIndex: 0,
      name: 'Lighthouse',
      aspectRatio: 0.80,
      primaryColor: _cRed,
      accentColor: _cWhite,
      layers: const [
        ShapeLayer(
          op: TriangleOp(0.50, 0.10, 0.28, 0.30, 0.72, 0.30),
          color: _cGold,
        ),
        ShapeLayer(
          op: PolygonOp([
            (0.34, 0.28),
            (0.66, 0.28),
            (0.76, 0.86),
            (0.24, 0.86),
          ]),
          color: _cWhite,
        ),
        ShapeLayer(
          op: RectOp(0.32, 0.46, 0.36, 0.14),
          color: _cRed,
          inMask: false,
        ),
        ShapeLayer(op: RRectOp(0.18, 0.76, 0.64, 0.14, 0.04), color: _cInk),
      ],
    ),
    ItemDef(
      categoryIndex: 19,
      itemIndex: 1,
      name: 'Castle',
      aspectRatio: 1.05,
      primaryColor: Color(0xFF94A3B8),
      accentColor: Color(0xFF6366F1),
      layers: const [
        ShapeLayer(
          op: RRectOp(0.16, 0.38, 0.68, 0.50, 0.04),
          color: Color(0xFF94A3B8),
        ),
        ShapeLayer(
          op: RRectOp(0.16, 0.20, 0.22, 0.26, 0.04),
          color: Color(0xFF64748B),
        ),
        ShapeLayer(
          op: RRectOp(0.62, 0.20, 0.22, 0.26, 0.04),
          color: Color(0xFF64748B),
        ),
        ShapeLayer(
          op: TriangleOp(0.50, 0.10, 0.34, 0.42, 0.66, 0.42),
          color: Color(0xFF6366F1),
        ),
        ShapeLayer(
          op: RRectOp(0.42, 0.60, 0.16, 0.28, 0.08),
          color: _cStem,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 19,
      itemIndex: 2,
      name: 'Pagoda',
      aspectRatio: 0.92,
      primaryColor: _cRed,
      accentColor: _cGold,
      layers: const [
        ShapeLayer(
          op: TriangleOp(0.50, 0.12, 0.22, 0.36, 0.78, 0.36),
          color: _cRed,
        ),
        ShapeLayer(
          op: TriangleOp(0.50, 0.30, 0.16, 0.58, 0.84, 0.58),
          color: _cRed,
        ),
        ShapeLayer(
          op: TriangleOp(0.50, 0.48, 0.12, 0.76, 0.88, 0.76),
          color: _cRed,
        ),
        ShapeLayer(op: RRectOp(0.28, 0.68, 0.44, 0.22, 0.04), color: _cGold),
      ],
    ),
    ItemDef(
      categoryIndex: 19,
      itemIndex: 3,
      name: 'Windmill',
      aspectRatio: 0.94,
      primaryColor: _cAmber,
      accentColor: _cCream,
      layers: const [
        ShapeLayer(
          op: PolygonOp([
            (0.34, 0.36),
            (0.66, 0.36),
            (0.76, 0.88),
            (0.24, 0.88),
          ]),
          color: _cAmber,
        ),
        ShapeLayer(op: CapsuleOp(0.20, 0.18, 0.80, 0.56, 0.10), color: _cCream),
        ShapeLayer(op: CapsuleOp(0.80, 0.18, 0.20, 0.56, 0.10), color: _cCream),
      ],
    ),
    ItemDef(
      categoryIndex: 19,
      itemIndex: 4,
      name: 'Pyramid',
      aspectRatio: 1.15,
      primaryColor: _cGold,
      accentColor: Color(0xFFB45309),
      layers: const [
        ShapeLayer(
          op: TriangleOp(0.50, 0.14, 0.12, 0.84, 0.88, 0.84),
          color: _cGold,
        ),
        ShapeLayer(
          op: TriangleOp(0.50, 0.14, 0.50, 0.84, 0.88, 0.84),
          color: Color(0xFFD97706),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 19,
      itemIndex: 5,
      name: 'Tower',
      aspectRatio: 0.75,
      primaryColor: Color(0xFF475569),
      accentColor: _cGold,
      layers: const [
        ShapeLayer(
          op: TriangleOp(0.50, 0.08, 0.32, 0.48, 0.68, 0.48),
          color: Color(0xFF475569),
        ),
        ShapeLayer(
          op: PolygonOp([
            (0.32, 0.44),
            (0.68, 0.44),
            (0.80, 0.88),
            (0.20, 0.88),
          ]),
          color: Color(0xFF64748B),
        ),
        ShapeLayer(
          op: RectOp(0.26, 0.52, 0.48, 0.08),
          color: _cGold,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 19,
      itemIndex: 6,
      name: 'Tent',
      aspectRatio: 1.20,
      primaryColor: Color(0xFFEA580C),
      accentColor: _cGold,
      layers: const [
        ShapeLayer(
          op: TriangleOp(0.50, 0.18, 0.12, 0.82, 0.88, 0.82),
          color: Color(0xFFEA580C),
        ),
        ShapeLayer(
          op: TriangleOp(0.50, 0.48, 0.34, 0.82, 0.66, 0.82),
          color: _cInk,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 19,
      itemIndex: 7,
      name: 'Igloo',
      aspectRatio: 1.25,
      primaryColor: Color(0xFFBAE6FD),
      accentColor: Color(0xFF0284C7),
      layers: const [
        ShapeLayer(
          op: CutoutMaskOp(EllipseOp(0.50, 0.78, 0.42, 0.52), [
            RectOp(0.0, 0.78, 1.0, 0.25),
          ]),
          color: Color(0xFFBAE6FD),
        ),
        ShapeLayer(
          op: RRectOp(0.36, 0.52, 0.28, 0.26, 0.14),
          color: Color(0xFF0284C7),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 19,
      itemIndex: 8,
      name: 'Bridge',
      aspectRatio: 1.30,
      primaryColor: _cRed,
      accentColor: Color(0xFF94A3B8),
      layers: const [
        ShapeLayer(op: RRectOp(0.12, 0.56, 0.76, 0.20, 0.04), color: _cRed),
        ShapeLayer(op: RRectOp(0.24, 0.20, 0.14, 0.66, 0.04), color: _cRed),
        ShapeLayer(op: RRectOp(0.62, 0.20, 0.14, 0.66, 0.04), color: _cRed),
        ShapeLayer(op: CapsuleOp(0.30, 0.28, 0.70, 0.28, 0.08), color: _cAmber),
      ],
    ),
    ItemDef(
      categoryIndex: 19,
      itemIndex: 9,
      name: 'Barn',
      aspectRatio: 1.08,
      primaryColor: Color(0xFFDC2626),
      accentColor: _cWhite,
      layers: const [
        ShapeLayer(
          op: PolygonOp([
            (0.50, 0.14),
            (0.86, 0.42),
            (0.86, 0.84),
            (0.14, 0.84),
            (0.14, 0.42),
          ]),
          color: Color(0xFFDC2626),
        ),
        ShapeLayer(
          op: RectOp(0.36, 0.54, 0.28, 0.30),
          color: _cWhite,
          inMask: false,
        ),
      ],
    ),
  ],

  // 20. Birds & Wings (Lv 761..800)
  <ItemDef>[
    ItemDef(
      categoryIndex: 20,
      itemIndex: 0,
      name: 'Duck',
      aspectRatio: 1.12,
      primaryColor: _cGold,
      accentColor: _cAmber,
      layers: const [
        ShapeLayer(op: EllipseOp(0.46, 0.66, 0.34, 0.22), color: _cGold),
        ShapeLayer(op: CircleOp(0.64, 0.38, 0.20), color: _cGold),
        ShapeLayer(
          op: TriangleOp(0.76, 0.34, 0.94, 0.42, 0.76, 0.48),
          color: _cAmber,
        ),
        ShapeLayer(
          op: CircleOp(0.66, 0.34, 0.045),
          color: _cInk,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 20,
      itemIndex: 1,
      name: 'Eagle',
      aspectRatio: 1.15,
      primaryColor: _cStem,
      accentColor: _cWhite,
      layers: const [
        ShapeLayer(op: EllipseOp(0.50, 0.56, 0.24, 0.32), color: _cStem),
        ShapeLayer(
          op: TriangleOp(0.42, 0.52, 0.10, 0.26, 0.16, 0.64),
          color: _cStem,
        ),
        ShapeLayer(
          op: TriangleOp(0.58, 0.52, 0.90, 0.26, 0.84, 0.64),
          color: _cStem,
        ),
        ShapeLayer(op: CircleOp(0.50, 0.26, 0.15), color: _cWhite),
        ShapeLayer(
          op: TriangleOp(0.46, 0.28, 0.64, 0.32, 0.48, 0.38),
          color: _cGold,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 20,
      itemIndex: 2,
      name: 'Swan',
      aspectRatio: 1.0,
      primaryColor: _cWhite,
      accentColor: _cAmber,
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.46, 0.68, 0.34, 0.20),
          color: Color(0xFFF1F5F9),
        ),
        ShapeLayer(
          op: CapsuleOp(0.66, 0.62, 0.68, 0.24, 0.11),
          color: Color(0xFFF1F5F9),
        ),
        ShapeLayer(op: CircleOp(0.72, 0.24, 0.12), color: _cAmber),
      ],
    ),
    ItemDef(
      categoryIndex: 20,
      itemIndex: 3,
      name: 'Toucan',
      aspectRatio: 1.05,
      primaryColor: Color(0xFF1E293B),
      accentColor: _cAmber,
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.38, 0.56, 0.24, 0.32),
          color: Color(0xFF1E293B),
        ),
        ShapeLayer(op: CapsuleOp(0.48, 0.34, 0.86, 0.38, 0.14), color: _cAmber),
        ShapeLayer(
          op: CircleOp(0.42, 0.32, 0.055),
          color: _cGold,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 20,
      itemIndex: 4,
      name: 'Flamingo',
      aspectRatio: 0.78,
      primaryColor: Color(0xFFFF66A6),
      accentColor: _cInk,
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.44, 0.50, 0.26, 0.18),
          color: Color(0xFFFF66A6),
        ),
        ShapeLayer(
          op: CapsuleOp(0.58, 0.44, 0.64, 0.18, 0.11),
          color: Color(0xFFFF66A6),
        ),
        ShapeLayer(
          op: CapsuleOp(0.44, 0.64, 0.44, 0.90, 0.10),
          color: Color(0xFFEC4899),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 20,
      itemIndex: 5,
      name: 'Rooster',
      aspectRatio: 0.95,
      primaryColor: _cWhite,
      accentColor: _cRed,
      layers: const [
        ShapeLayer(op: CircleOp(0.46, 0.22, 0.13), color: _cRed),
        ShapeLayer(op: CircleOp(0.54, 0.38, 0.20), color: Color(0xFFF1F5F9)),
        ShapeLayer(
          op: EllipseOp(0.46, 0.62, 0.32, 0.24),
          color: Color(0xFFE2E8F0),
        ),
        ShapeLayer(
          op: TriangleOp(0.24, 0.54, 0.10, 0.34, 0.22, 0.70),
          color: _cGold,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 20,
      itemIndex: 6,
      name: 'Dove',
      aspectRatio: 1.15,
      primaryColor: Color(0xFFE0F2FE),
      accentColor: _cLeaf,
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.50, 0.60, 0.30, 0.22),
          color: Color(0xFFE0F2FE),
        ),
        ShapeLayer(
          op: TriangleOp(0.44, 0.52, 0.20, 0.18, 0.64, 0.26),
          color: Color(0xFFBAE6FD),
        ),
        ShapeLayer(op: CircleOp(0.74, 0.46, 0.14), color: Color(0xFFE0F2FE)),
      ],
    ),
    ItemDef(
      categoryIndex: 20,
      itemIndex: 7,
      name: 'Pigeon',
      aspectRatio: 1.0,
      primaryColor: Color(0xFF64748B),
      accentColor: Color(0xFF94A3B8),
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.44, 0.62, 0.30, 0.22),
          color: Color(0xFF64748B),
        ),
        ShapeLayer(op: CircleOp(0.62, 0.34, 0.18), color: Color(0xFF94A3B8)),
        ShapeLayer(op: CapsuleOp(0.46, 0.74, 0.46, 0.88, 0.09), color: _cAmber),
      ],
    ),
    ItemDef(
      categoryIndex: 20,
      itemIndex: 8,
      name: 'Feather',
      aspectRatio: 0.76,
      primaryColor: Color(0xFF38BDF8),
      accentColor: Color(0xFF6366F1),
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.50, 0.42, 0.26, 0.32),
          color: Color(0xFF38BDF8),
        ),
        ShapeLayer(op: CapsuleOp(0.50, 0.68, 0.50, 0.90, 0.10), color: _cWhite),
        ShapeLayer(
          op: CapsuleOp(0.50, 0.70, 0.50, 0.18, 0.035),
          color: _cWhite,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 20,
      itemIndex: 9,
      name: 'Peacock',
      aspectRatio: 1.05,
      primaryColor: Color(0xFF0D9488),
      accentColor: Color(0xFF2563EB),
      layers: const [
        ShapeLayer(op: CircleOp(0.50, 0.42, 0.36), color: Color(0xFF0D9488)),
        ShapeLayer(
          op: RRectOp(0.38, 0.48, 0.24, 0.42, 0.10),
          color: Color(0xFF2563EB),
        ),
        ShapeLayer(
          op: CircleOp(0.34, 0.30, 0.06),
          color: _cGold,
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.66, 0.30, 0.06),
          color: _cGold,
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.50, 0.22, 0.06),
          color: _cGold,
          inMask: false,
        ),
      ],
    ),
  ],

  // 21. Vegetables & Farm (Lv 801..840)
  <ItemDef>[
    ItemDef(
      categoryIndex: 21,
      itemIndex: 0,
      name: 'Carrot',
      aspectRatio: 0.80,
      primaryColor: Color(0xFFF97316),
      accentColor: _cLeaf,
      layers: const [
        ShapeLayer(op: CapsuleOp(0.42, 0.22, 0.58, 0.22, 0.12), color: _cLeaf),
        ShapeLayer(
          op: TriangleOp(0.24, 0.28, 0.76, 0.28, 0.50, 0.90),
          color: Color(0xFFF97316),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 21,
      itemIndex: 1,
      name: 'Corn',
      aspectRatio: 0.78,
      primaryColor: _cGold,
      accentColor: _cLeaf,
      layers: const [
        ShapeLayer(op: EllipseOp(0.50, 0.46, 0.22, 0.36), color: _cGold),
        ShapeLayer(
          op: PolygonOp([
            (0.24, 0.54),
            (0.76, 0.54),
            (0.64, 0.88),
            (0.36, 0.88),
          ]),
          color: _cLeaf,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 21,
      itemIndex: 2,
      name: 'Eggplant',
      aspectRatio: 0.82,
      primaryColor: Color(0xFF6B21A8),
      accentColor: _cLeaf,
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.50, 0.62, 0.30, 0.28),
          color: Color(0xFF6B21A8),
        ),
        ShapeLayer(op: CircleOp(0.50, 0.38, 0.20), color: Color(0xFF6B21A8)),
        ShapeLayer(op: CapsuleOp(0.40, 0.22, 0.60, 0.22, 0.11), color: _cLeaf),
      ],
    ),
    ItemDef(
      categoryIndex: 21,
      itemIndex: 3,
      name: 'Broccoli',
      aspectRatio: 0.94,
      primaryColor: Color(0xFF15803D),
      accentColor: Color(0xFF4ADE80),
      layers: const [
        ShapeLayer(op: CircleOp(0.32, 0.36, 0.20), color: Color(0xFF15803D)),
        ShapeLayer(op: CircleOp(0.50, 0.28, 0.22), color: Color(0xFF16A34A)),
        ShapeLayer(op: CircleOp(0.68, 0.36, 0.20), color: Color(0xFF15803D)),
        ShapeLayer(
          op: RRectOp(0.38, 0.48, 0.24, 0.40, 0.08),
          color: Color(0xFF4ADE80),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 21,
      itemIndex: 4,
      name: 'Bell Pepper',
      aspectRatio: 0.95,
      primaryColor: Color(0xFFEAB308),
      accentColor: _cLeaf,
      layers: const [
        ShapeLayer(
          op: RRectOp(0.20, 0.26, 0.60, 0.60, 0.20),
          color: Color(0xFFEAB308),
        ),
        ShapeLayer(op: CapsuleOp(0.50, 0.26, 0.52, 0.12, 0.09), color: _cLeaf),
      ],
    ),
    ItemDef(
      categoryIndex: 21,
      itemIndex: 5,
      name: 'Pumpkin',
      aspectRatio: 1.12,
      primaryColor: Color(0xFFEA580C),
      accentColor: _cLeaf,
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.34, 0.56, 0.22, 0.30),
          color: Color(0xFFEA580C),
        ),
        ShapeLayer(
          op: EllipseOp(0.66, 0.56, 0.22, 0.30),
          color: Color(0xFFEA580C),
        ),
        ShapeLayer(
          op: EllipseOp(0.50, 0.56, 0.22, 0.32),
          color: Color(0xFFF97316),
        ),
        ShapeLayer(op: CapsuleOp(0.50, 0.26, 0.50, 0.12, 0.09), color: _cLeaf),
      ],
    ),
    ItemDef(
      categoryIndex: 21,
      itemIndex: 6,
      name: 'Tomato',
      aspectRatio: 1.05,
      primaryColor: _cRed,
      accentColor: _cLeaf,
      layers: const [
        ShapeLayer(op: EllipseOp(0.50, 0.56, 0.38, 0.32), color: _cRed),
        ShapeLayer(op: CapsuleOp(0.36, 0.24, 0.64, 0.24, 0.10), color: _cLeaf),
      ],
    ),
    ItemDef(
      categoryIndex: 21,
      itemIndex: 7,
      name: 'Turnip',
      aspectRatio: 0.88,
      primaryColor: Color(0xFFA855F7),
      accentColor: _cLeaf,
      layers: const [
        ShapeLayer(op: CapsuleOp(0.42, 0.22, 0.58, 0.22, 0.11), color: _cLeaf),
        ShapeLayer(op: CircleOp(0.50, 0.54, 0.28), color: Color(0xFFA855F7)),
        ShapeLayer(
          op: TriangleOp(0.32, 0.66, 0.68, 0.66, 0.50, 0.90),
          color: _cCream,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 21,
      itemIndex: 8,
      name: 'Pea Pod',
      aspectRatio: 1.25,
      primaryColor: Color(0xFF22C55E),
      accentColor: Color(0xFF86EFAC),
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.50, 0.50, 0.40, 0.22, angleRad: -0.25),
          color: Color(0xFF16A34A),
        ),
        ShapeLayer(
          op: CircleOp(0.30, 0.54, 0.09),
          color: Color(0xFF86EFAC),
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.50, 0.50, 0.09),
          color: Color(0xFF86EFAC),
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.70, 0.46, 0.09),
          color: Color(0xFF86EFAC),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 21,
      itemIndex: 9,
      name: 'Chili',
      aspectRatio: 0.96,
      primaryColor: Color(0xFFDC2626),
      accentColor: _cLeaf,
      layers: const [
        ShapeLayer(op: CapsuleOp(0.64, 0.22, 0.64, 0.14, 0.09), color: _cLeaf),
        ShapeLayer(
          op: CapsuleOp(0.60, 0.30, 0.34, 0.78, 0.14),
          color: Color(0xFFDC2626),
        ),
        ShapeLayer(
          op: TriangleOp(0.24, 0.66, 0.44, 0.80, 0.16, 0.88),
          color: Color(0xFFDC2626),
        ),
      ],
    ),
  ],

  // 22. Fantasy & Magic (Lv 841..880)
  <ItemDef>[
    ItemDef(
      categoryIndex: 22,
      itemIndex: 0,
      name: 'Wizard Hat',
      aspectRatio: 1.0,
      primaryColor: Color(0xFF6D28D9),
      accentColor: _cGold,
      layers: const [
        ShapeLayer(
          op: TriangleOp(0.54, 0.10, 0.22, 0.72, 0.78, 0.72),
          color: Color(0xFF6D28D9),
        ),
        ShapeLayer(
          op: EllipseOp(0.50, 0.76, 0.40, 0.14),
          color: Color(0xFF5B21B6),
        ),
        ShapeLayer(
          op: CircleOp(0.50, 0.48, 0.08),
          color: _cGold,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 22,
      itemIndex: 1,
      name: 'Potion',
      aspectRatio: 0.86,
      primaryColor: Color(0xFFEC4899),
      accentColor: _cStem,
      layers: const [
        ShapeLayer(op: RRectOp(0.36, 0.14, 0.28, 0.24, 0.06), color: _cStem),
        ShapeLayer(op: CircleOp(0.50, 0.60, 0.30), color: Color(0xFFEC4899)),
        ShapeLayer(
          op: CircleOp(0.40, 0.54, 0.06),
          color: _cWhite,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 22,
      itemIndex: 2,
      name: 'Magic Wand',
      aspectRatio: 0.90,
      primaryColor: _cGold,
      accentColor: Color(0xFF8B5CF6),
      layers: const [
        ShapeLayer(
          op: PolygonOp([
            (0.60, 0.12),
            (0.70, 0.28),
            (0.88, 0.30),
            (0.74, 0.44),
            (0.78, 0.60),
            (0.60, 0.50),
            (0.42, 0.60),
            (0.46, 0.44),
            (0.32, 0.30),
            (0.50, 0.28),
          ]),
          color: _cGold,
        ),
        ShapeLayer(
          op: CapsuleOp(0.52, 0.44, 0.20, 0.86, 0.10),
          color: Color(0xFF8B5CF6),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 22,
      itemIndex: 3,
      name: 'Sword',
      aspectRatio: 0.84,
      primaryColor: Color(0xFF94A3B8),
      accentColor: _cGold,
      layers: const [
        ShapeLayer(
          op: TriangleOp(0.50, 0.08, 0.36, 0.28, 0.64, 0.28),
          color: Color(0xFFCBD5E1),
        ),
        ShapeLayer(
          op: RRectOp(0.36, 0.24, 0.28, 0.44, 0.04),
          color: Color(0xFF94A3B8),
        ),
        ShapeLayer(op: RRectOp(0.20, 0.60, 0.60, 0.14, 0.05), color: _cGold),
        ShapeLayer(op: CapsuleOp(0.50, 0.70, 0.50, 0.88, 0.10), color: _cStem),
      ],
    ),
    ItemDef(
      categoryIndex: 22,
      itemIndex: 4,
      name: 'Dragon Wing',
      aspectRatio: 1.15,
      primaryColor: _cRed,
      accentColor: _cAmber,
      layers: const [
        ShapeLayer(
          op: TriangleOp(0.14, 0.30, 0.86, 0.20, 0.46, 0.84),
          color: _cRed,
        ),
        ShapeLayer(
          op: TriangleOp(0.24, 0.56, 0.86, 0.56, 0.46, 0.86),
          color: _cAmber,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 22,
      itemIndex: 5,
      name: 'Chest',
      aspectRatio: 1.15,
      primaryColor: _cStem,
      accentColor: _cGold,
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.50, 0.42, 0.36, 0.20),
          color: Color(0xFF92400E),
        ),
        ShapeLayer(op: RRectOp(0.14, 0.40, 0.72, 0.44, 0.08), color: _cStem),
        ShapeLayer(
          op: RRectOp(0.42, 0.48, 0.16, 0.16, 0.04),
          color: _cGold,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 22,
      itemIndex: 6,
      name: 'Crystal Ball',
      aspectRatio: 0.90,
      primaryColor: Color(0xFF38BDF8),
      accentColor: Color(0xFF7C3AED),
      layers: const [
        ShapeLayer(op: CircleOp(0.50, 0.44, 0.32), color: Color(0xFF38BDF8)),
        ShapeLayer(
          op: RRectOp(0.22, 0.68, 0.56, 0.20, 0.08),
          color: Color(0xFF7C3AED),
        ),
        ShapeLayer(
          op: CircleOp(0.40, 0.34, 0.07),
          color: _cWhite,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 22,
      itemIndex: 7,
      name: 'Ghost',
      aspectRatio: 0.90,
      primaryColor: Color(0xFFF1F5F9),
      accentColor: Color(0xFFCBD5E1),
      layers: const [
        ShapeLayer(op: CircleOp(0.50, 0.40, 0.32), color: Color(0xFFF1F5F9)),
        ShapeLayer(
          op: RRectOp(0.18, 0.40, 0.64, 0.44, 0.08),
          color: Color(0xFFF1F5F9),
        ),
        ShapeLayer(op: CircleOp(0.38, 0.42, 0.06), color: _cInk, inMask: false),
        ShapeLayer(op: CircleOp(0.62, 0.42, 0.06), color: _cInk, inMask: false),
      ],
    ),
    ItemDef(
      categoryIndex: 22,
      itemIndex: 8,
      name: 'Genie Lamp',
      aspectRatio: 1.25,
      primaryColor: _cGold,
      accentColor: _cAmber,
      layers: const [
        ShapeLayer(op: EllipseOp(0.50, 0.62, 0.28, 0.20), color: _cGold),
        ShapeLayer(op: CapsuleOp(0.70, 0.58, 0.88, 0.34, 0.10), color: _cGold),
        ShapeLayer(op: CircleOp(0.20, 0.52, 0.13), color: _cAmber),
        ShapeLayer(op: RRectOp(0.32, 0.76, 0.36, 0.14, 0.05), color: _cAmber),
      ],
    ),
    ItemDef(
      categoryIndex: 22,
      itemIndex: 9,
      name: 'Cauldron',
      aspectRatio: 1.05,
      primaryColor: Color(0xFF1E293B),
      accentColor: Color(0xFF4ADE80),
      layers: const [
        ShapeLayer(
          op: RRectOp(0.22, 0.24, 0.56, 0.18, 0.08),
          color: Color(0xFF334155),
        ),
        ShapeLayer(op: CircleOp(0.50, 0.58, 0.30), color: Color(0xFF1E293B)),
        ShapeLayer(op: CircleOp(0.50, 0.22, 0.12), color: Color(0xFF4ADE80)),
      ],
    ),
  ],

  // 23. Ocean & Pirates (Lv 881..920)
  <ItemDef>[
    ItemDef(
      categoryIndex: 23,
      itemIndex: 0,
      name: 'Anchor',
      aspectRatio: 0.92,
      primaryColor: Color(0xFF334155),
      accentColor: Color(0xFF94A3B8),
      layers: const [
        ShapeLayer(op: CircleOp(0.50, 0.22, 0.14), color: Color(0xFF94A3B8)),
        ShapeLayer(
          op: CapsuleOp(0.50, 0.28, 0.50, 0.84, 0.10),
          color: Color(0xFF334155),
        ),
        ShapeLayer(
          op: CapsuleOp(0.24, 0.40, 0.76, 0.40, 0.09),
          color: Color(0xFF334155),
        ),
        ShapeLayer(
          op: CapsuleOp(0.22, 0.72, 0.50, 0.86, 0.11),
          color: Color(0xFF475569),
        ),
        ShapeLayer(
          op: CapsuleOp(0.78, 0.72, 0.50, 0.86, 0.11),
          color: Color(0xFF475569),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 23,
      itemIndex: 1,
      name: 'Pirate Ship',
      aspectRatio: 1.05,
      primaryColor: _cStem,
      accentColor: _cWhite,
      layers: const [
        ShapeLayer(
          op: PolygonOp([
            (0.12, 0.64),
            (0.88, 0.64),
            (0.74, 0.88),
            (0.26, 0.88),
          ]),
          color: _cStem,
        ),
        ShapeLayer(op: CapsuleOp(0.50, 0.16, 0.50, 0.68, 0.10), color: _cStem),
        ShapeLayer(
          op: RRectOp(0.24, 0.22, 0.52, 0.34, 0.06),
          color: Color(0xFF1E293B),
        ),
        ShapeLayer(
          op: CircleOp(0.50, 0.38, 0.08),
          color: _cWhite,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 23,
      itemIndex: 2,
      name: 'Compass',
      aspectRatio: 1.0,
      primaryColor: _cGold,
      accentColor: _cRed,
      layers: const [
        ShapeLayer(op: CircleOp(0.50, 0.52, 0.38), color: _cGold),
        ShapeLayer(op: CircleOp(0.50, 0.14, 0.10), color: _cAmber),
        ShapeLayer(
          op: CircleOp(0.50, 0.52, 0.27),
          color: _cWhite,
          inMask: false,
        ),
        ShapeLayer(
          op: TriangleOp(0.50, 0.30, 0.40, 0.52, 0.60, 0.52),
          color: _cRed,
          inMask: false,
        ),
        ShapeLayer(
          op: TriangleOp(0.50, 0.74, 0.40, 0.52, 0.60, 0.52),
          color: Color(0xFF3B82F6),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 23,
      itemIndex: 3,
      name: 'Trident',
      aspectRatio: 0.80,
      primaryColor: _cGold,
      accentColor: _cAmber,
      layers: const [
        ShapeLayer(op: CapsuleOp(0.50, 0.12, 0.50, 0.90, 0.10), color: _cGold),
        ShapeLayer(op: CapsuleOp(0.24, 0.16, 0.24, 0.44, 0.10), color: _cAmber),
        ShapeLayer(op: CapsuleOp(0.76, 0.16, 0.76, 0.44, 0.10), color: _cAmber),
        ShapeLayer(op: CapsuleOp(0.24, 0.44, 0.76, 0.44, 0.10), color: _cGold),
      ],
    ),
    ItemDef(
      categoryIndex: 23,
      itemIndex: 4,
      name: 'Pearl',
      aspectRatio: 1.05,
      primaryColor: Color(0xFFF472B6),
      accentColor: _cWhite,
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.50, 0.42, 0.36, 0.28),
          color: Color(0xFFF472B6),
        ),
        ShapeLayer(
          op: RRectOp(0.16, 0.60, 0.68, 0.24, 0.12),
          color: Color(0xFFDB2777),
        ),
        ShapeLayer(
          op: CircleOp(0.50, 0.54, 0.14),
          color: _cWhite,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 23,
      itemIndex: 5,
      name: 'Ship Wheel',
      aspectRatio: 1.0,
      primaryColor: _cStem,
      accentColor: _cGold,
      layers: const [
        ShapeLayer(op: CircleOp(0.50, 0.50, 0.34), color: _cStem),
        ShapeLayer(op: CapsuleOp(0.10, 0.50, 0.90, 0.50, 0.09), color: _cStem),
        ShapeLayer(op: CapsuleOp(0.50, 0.10, 0.50, 0.90, 0.09), color: _cStem),
        ShapeLayer(
          op: CircleOp(0.50, 0.50, 0.12),
          color: _cGold,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 23,
      itemIndex: 6,
      name: 'Spyglass',
      aspectRatio: 1.25,
      primaryColor: _cGold,
      accentColor: _cStem,
      layers: const [
        ShapeLayer(op: RRectOp(0.12, 0.34, 0.28, 0.32, 0.06), color: _cGold),
        ShapeLayer(op: RRectOp(0.36, 0.36, 0.28, 0.28, 0.05), color: _cStem),
        ShapeLayer(op: RRectOp(0.60, 0.38, 0.28, 0.24, 0.05), color: _cGold),
      ],
    ),
    ItemDef(
      categoryIndex: 23,
      itemIndex: 7,
      name: 'Buoy',
      aspectRatio: 0.85,
      primaryColor: _cRed,
      accentColor: _cWhite,
      layers: const [
        ShapeLayer(
          op: TriangleOp(0.50, 0.12, 0.30, 0.54, 0.70, 0.54),
          color: _cRed,
        ),
        ShapeLayer(op: RRectOp(0.18, 0.50, 0.64, 0.34, 0.12), color: _cRed),
        ShapeLayer(
          op: RectOp(0.24, 0.58, 0.52, 0.14),
          color: _cWhite,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 23,
      itemIndex: 8,
      name: 'Island',
      aspectRatio: 1.05,
      primaryColor: _cGold,
      accentColor: _cLeaf,
      layers: const [
        ShapeLayer(op: EllipseOp(0.50, 0.74, 0.38, 0.16), color: _cGold),
        ShapeLayer(op: CapsuleOp(0.50, 0.70, 0.50, 0.30, 0.10), color: _cStem),
        ShapeLayer(op: EllipseOp(0.30, 0.30, 0.20, 0.11), color: _cLeaf),
        ShapeLayer(op: EllipseOp(0.70, 0.30, 0.20, 0.11), color: _cLeaf),
      ],
    ),
    ItemDef(
      categoryIndex: 23,
      itemIndex: 9,
      name: 'Scroll Map',
      aspectRatio: 1.08,
      primaryColor: Color(0xFFFDE68A),
      accentColor: _cRed,
      layers: const [
        ShapeLayer(
          op: RRectOp(0.18, 0.20, 0.64, 0.60, 0.08),
          color: Color(0xFFFDE68A),
        ),
        ShapeLayer(
          op: CapsuleOp(0.16, 0.20, 0.84, 0.20, 0.10),
          color: Color(0xFFD97706),
        ),
        ShapeLayer(
          op: CapsuleOp(0.16, 0.80, 0.84, 0.80, 0.10),
          color: Color(0xFFD97706),
        ),
        ShapeLayer(op: CircleOp(0.58, 0.50, 0.08), color: _cRed, inMask: false),
      ],
    ),
  ],

  // 24. Camping & Trail (Lv 921..960)
  <ItemDef>[
    ItemDef(
      categoryIndex: 24,
      itemIndex: 0,
      name: 'Pine Cone',
      aspectRatio: 0.82,
      primaryColor: Color(0xFF92400E),
      accentColor: Color(0xFFB45309),
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.50, 0.52, 0.32, 0.38),
          color: Color(0xFF92400E),
        ),
        ShapeLayer(
          op: CircleOp(0.50, 0.32, 0.14),
          color: Color(0xFFB45309),
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.38, 0.54, 0.12),
          color: Color(0xFFB45309),
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.62, 0.54, 0.12),
          color: Color(0xFFB45309),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 24,
      itemIndex: 1,
      name: 'Campfire',
      aspectRatio: 0.94,
      primaryColor: _cAmber,
      accentColor: _cStem,
      layers: const [
        ShapeLayer(
          op: TriangleOp(0.50, 0.10, 0.24, 0.64, 0.76, 0.64),
          color: _cAmber,
        ),
        ShapeLayer(op: RRectOp(0.14, 0.62, 0.72, 0.22, 0.08), color: _cStem),
        ShapeLayer(
          op: TriangleOp(0.50, 0.30, 0.36, 0.60, 0.64, 0.60),
          color: _cGold,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 24,
      itemIndex: 2,
      name: 'Binoculars',
      aspectRatio: 1.15,
      primaryColor: Color(0xFF334155),
      accentColor: Color(0xFF38BDF8),
      layers: const [
        ShapeLayer(
          op: RRectOp(0.14, 0.22, 0.28, 0.60, 0.10),
          color: Color(0xFF334155),
        ),
        ShapeLayer(
          op: RRectOp(0.58, 0.22, 0.28, 0.60, 0.10),
          color: Color(0xFF334155),
        ),
        ShapeLayer(
          op: RRectOp(0.34, 0.36, 0.32, 0.22, 0.04),
          color: Color(0xFF475569),
        ),
        ShapeLayer(
          op: CircleOp(0.28, 0.66, 0.09),
          color: Color(0xFF38BDF8),
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.72, 0.66, 0.09),
          color: Color(0xFF38BDF8),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 24,
      itemIndex: 3,
      name: 'Canteen',
      aspectRatio: 0.88,
      primaryColor: Color(0xFF16A34A),
      accentColor: _cGold,
      layers: const [
        ShapeLayer(op: RRectOp(0.36, 0.12, 0.28, 0.18, 0.06), color: _cGold),
        ShapeLayer(op: CircleOp(0.50, 0.56, 0.33), color: Color(0xFF16A34A)),
      ],
    ),
    ItemDef(
      categoryIndex: 24,
      itemIndex: 4,
      name: 'Lantern',
      aspectRatio: 0.82,
      primaryColor: _cGold,
      accentColor: _cInk,
      layers: const [
        ShapeLayer(op: CapsuleOp(0.38, 0.16, 0.62, 0.16, 0.09), color: _cInk),
        ShapeLayer(op: RRectOp(0.26, 0.22, 0.48, 0.56, 0.10), color: _cGold),
        ShapeLayer(op: RRectOp(0.20, 0.72, 0.60, 0.16, 0.06), color: _cInk),
      ],
    ),
    ItemDef(
      categoryIndex: 24,
      itemIndex: 5,
      name: 'Mountain',
      aspectRatio: 1.25,
      primaryColor: Color(0xFF64748B),
      accentColor: _cWhite,
      layers: const [
        ShapeLayer(
          op: TriangleOp(0.36, 0.16, 0.08, 0.84, 0.66, 0.84),
          color: Color(0xFF475569),
        ),
        ShapeLayer(
          op: TriangleOp(0.66, 0.28, 0.38, 0.84, 0.92, 0.84),
          color: Color(0xFF64748B),
        ),
        ShapeLayer(
          op: TriangleOp(0.36, 0.16, 0.24, 0.42, 0.48, 0.42),
          color: _cWhite,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 24,
      itemIndex: 6,
      name: 'Kayak',
      aspectRatio: 1.32,
      primaryColor: _cAmber,
      accentColor: _cRed,
      layers: const [
        ShapeLayer(op: EllipseOp(0.50, 0.54, 0.42, 0.20), color: _cAmber),
        ShapeLayer(op: CircleOp(0.50, 0.40, 0.14), color: _cRed),
      ],
    ),
    ItemDef(
      categoryIndex: 24,
      itemIndex: 7,
      name: 'Hiking Boot',
      aspectRatio: 1.12,
      primaryColor: Color(0xFF92400E),
      accentColor: _cAmber,
      layers: const [
        ShapeLayer(
          op: RRectOp(0.20, 0.20, 0.36, 0.58, 0.10),
          color: Color(0xFF92400E),
        ),
        ShapeLayer(op: RRectOp(0.20, 0.54, 0.64, 0.28, 0.10), color: _cAmber),
        ShapeLayer(
          op: RectOp(0.20, 0.74, 0.64, 0.10),
          color: _cInk,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 24,
      itemIndex: 8,
      name: 'Log',
      aspectRatio: 1.25,
      primaryColor: _cStem,
      accentColor: _cCream,
      layers: const [
        ShapeLayer(op: CapsuleOp(0.18, 0.52, 0.82, 0.52, 0.22), color: _cStem),
        ShapeLayer(
          op: CircleOp(0.76, 0.52, 0.14),
          color: _cCream,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 24,
      itemIndex: 9,
      name: 'Signpost',
      aspectRatio: 0.90,
      primaryColor: _cAmber,
      accentColor: _cStem,
      layers: const [
        ShapeLayer(op: CapsuleOp(0.50, 0.14, 0.50, 0.88, 0.10), color: _cStem),
        ShapeLayer(
          op: PolygonOp([
            (0.16, 0.26),
            (0.76, 0.26),
            (0.88, 0.40),
            (0.76, 0.54),
            (0.16, 0.54),
          ]),
          color: _cAmber,
        ),
      ],
    ),
  ],

  // 25. Celebration (Lv 961..1000)
  <ItemDef>[
    ItemDef(
      categoryIndex: 25,
      itemIndex: 0,
      name: 'Gift Box',
      aspectRatio: 0.96,
      primaryColor: _cRed,
      accentColor: _cGold,
      layers: const [
        ShapeLayer(op: CircleOp(0.38, 0.20, 0.13), color: _cGold),
        ShapeLayer(op: CircleOp(0.62, 0.20, 0.13), color: _cGold),
        ShapeLayer(
          op: RRectOp(0.14, 0.28, 0.72, 0.20, 0.06),
          color: Color(0xFFDC2626),
        ),
        ShapeLayer(op: RRectOp(0.20, 0.44, 0.60, 0.42, 0.08), color: _cRed),
        ShapeLayer(
          op: RectOp(0.43, 0.28, 0.14, 0.58),
          color: _cGold,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 25,
      itemIndex: 1,
      name: 'Balloon',
      aspectRatio: 0.80,
      primaryColor: Color(0xFFEC4899),
      accentColor: _cWhite,
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.50, 0.40, 0.32, 0.32),
          color: Color(0xFFEC4899),
        ),
        ShapeLayer(
          op: TriangleOp(0.42, 0.68, 0.58, 0.68, 0.50, 0.86),
          color: Color(0xFFDB2777),
        ),
        ShapeLayer(
          op: CircleOp(0.38, 0.30, 0.07),
          color: _cWhite,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 25,
      itemIndex: 2,
      name: 'Party Hat',
      aspectRatio: 0.88,
      primaryColor: Color(0xFF8B5CF6),
      accentColor: _cGold,
      layers: const [
        ShapeLayer(op: CircleOp(0.50, 0.14, 0.11), color: _cGold),
        ShapeLayer(
          op: TriangleOp(0.50, 0.18, 0.18, 0.84, 0.82, 0.84),
          color: Color(0xFF8B5CF6),
        ),
        ShapeLayer(
          op: RectOp(0.18, 0.76, 0.64, 0.10),
          color: _cGold,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 25,
      itemIndex: 3,
      name: 'Bells',
      aspectRatio: 1.05,
      primaryColor: _cGold,
      accentColor: _cRed,
      layers: const [
        ShapeLayer(op: CircleOp(0.34, 0.62, 0.20), color: _cGold),
        ShapeLayer(op: CircleOp(0.66, 0.62, 0.20), color: _cGold),
        ShapeLayer(op: CircleOp(0.50, 0.34, 0.18), color: _cRed),
      ],
    ),
    ItemDef(
      categoryIndex: 25,
      itemIndex: 4,
      name: 'Candle',
      aspectRatio: 0.74,
      primaryColor: Color(0xFF38BDF8),
      accentColor: _cGold,
      layers: const [
        ShapeLayer(
          op: TriangleOp(0.50, 0.10, 0.34, 0.36, 0.66, 0.36),
          color: _cGold,
        ),
        ShapeLayer(
          op: RRectOp(0.30, 0.34, 0.40, 0.54, 0.08),
          color: Color(0xFF38BDF8),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 25,
      itemIndex: 5,
      name: 'Stocking',
      aspectRatio: 0.88,
      primaryColor: _cRed,
      accentColor: _cWhite,
      layers: const [
        ShapeLayer(op: RRectOp(0.24, 0.14, 0.44, 0.22, 0.08), color: _cWhite),
        ShapeLayer(op: RRectOp(0.28, 0.32, 0.36, 0.54, 0.10), color: _cRed),
        ShapeLayer(op: RRectOp(0.28, 0.58, 0.54, 0.28, 0.14), color: _cRed),
      ],
    ),
    ItemDef(
      categoryIndex: 25,
      itemIndex: 6,
      name: 'Mask',
      aspectRatio: 1.25,
      primaryColor: Color(0xFF7C3AED),
      accentColor: _cGold,
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.34, 0.50, 0.24, 0.26),
          color: Color(0xFF7C3AED),
        ),
        ShapeLayer(
          op: EllipseOp(0.66, 0.50, 0.24, 0.26),
          color: Color(0xFF7C3AED),
        ),
        ShapeLayer(
          op: CircleOp(0.34, 0.50, 0.08),
          color: _cGold,
          inMask: false,
        ),
        ShapeLayer(
          op: CircleOp(0.66, 0.50, 0.08),
          color: _cGold,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 25,
      itemIndex: 7,
      name: 'Ribbon Bow',
      aspectRatio: 1.22,
      primaryColor: Color(0xFFEC4899),
      accentColor: Color(0xFFBE185D),
      layers: const [
        ShapeLayer(
          op: TriangleOp(0.50, 0.46, 0.14, 0.20, 0.14, 0.72),
          color: Color(0xFFEC4899),
        ),
        ShapeLayer(
          op: TriangleOp(0.50, 0.46, 0.86, 0.20, 0.86, 0.72),
          color: Color(0xFFEC4899),
        ),
        ShapeLayer(
          op: CapsuleOp(0.46, 0.52, 0.30, 0.86, 0.10),
          color: Color(0xFFBE185D),
        ),
        ShapeLayer(
          op: CapsuleOp(0.54, 0.52, 0.70, 0.86, 0.10),
          color: Color(0xFFBE185D),
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 25,
      itemIndex: 8,
      name: 'Firework',
      aspectRatio: 1.0,
      primaryColor: _cRed,
      accentColor: _cGold,
      layers: const [
        ShapeLayer(op: CircleOp(0.50, 0.40, 0.24), color: _cGold),
        ShapeLayer(op: CapsuleOp(0.20, 0.20, 0.80, 0.60, 0.10), color: _cRed),
        ShapeLayer(op: CapsuleOp(0.80, 0.20, 0.20, 0.60, 0.10), color: _cRed),
        ShapeLayer(op: CapsuleOp(0.50, 0.46, 0.50, 0.88, 0.10), color: _cAmber),
      ],
    ),
    ItemDef(
      categoryIndex: 25,
      itemIndex: 9,
      name: 'Medallion',
      aspectRatio: 0.86,
      primaryColor: _cGold,
      accentColor: Color(0xFF2563EB),
      layers: const [
        ShapeLayer(
          op: RRectOp(0.32, 0.12, 0.36, 0.34, 0.04),
          color: Color(0xFF2563EB),
        ),
        ShapeLayer(op: CircleOp(0.50, 0.60, 0.28), color: _cGold),
        ShapeLayer(
          op: CircleOp(0.50, 0.60, 0.14),
          color: _cAmber,
          inMask: false,
        ),
      ],
    ),
  ],

  // 26. Myth & Crown (Lv 1001..1040)
  <ItemDef>[
    ItemDef(
      categoryIndex: 26,
      itemIndex: 0,
      name: 'Wing',
      aspectRatio: 1.15,
      primaryColor: Color(0xFF38BDF8),
      accentColor: _cWhite,
      layers: const [
        ShapeLayer(
          op: PolygonOp([
            (0.16, 0.72),
            (0.14, 0.24),
            (0.86, 0.20),
            (0.68, 0.78),
          ]),
          color: Color(0xFF38BDF8),
        ),
        ShapeLayer(
          op: CapsuleOp(0.24, 0.44, 0.78, 0.40, 0.08),
          color: _cWhite,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 26,
      itemIndex: 1,
      name: 'Phoenix',
      aspectRatio: 1.05,
      primaryColor: _cRed,
      accentColor: _cGold,
      layers: const [
        ShapeLayer(
          op: TriangleOp(0.50, 0.14, 0.12, 0.48, 0.50, 0.86),
          color: _cRed,
        ),
        ShapeLayer(
          op: TriangleOp(0.50, 0.14, 0.88, 0.48, 0.50, 0.86),
          color: _cAmber,
        ),
        ShapeLayer(op: CircleOp(0.50, 0.30, 0.14), color: _cGold),
      ],
    ),
    ItemDef(
      categoryIndex: 26,
      itemIndex: 2,
      name: 'Scepter',
      aspectRatio: 0.78,
      primaryColor: _cGold,
      accentColor: Color(0xFF7C3AED),
      layers: const [
        ShapeLayer(op: CircleOp(0.50, 0.24, 0.20), color: Color(0xFF7C3AED)),
        ShapeLayer(op: CapsuleOp(0.50, 0.38, 0.50, 0.90, 0.11), color: _cGold),
      ],
    ),
    ItemDef(
      categoryIndex: 26,
      itemIndex: 3,
      name: 'Crest',
      aspectRatio: 0.90,
      primaryColor: Color(0xFF4F46E5),
      accentColor: _cGold,
      layers: const [
        ShapeLayer(
          op: PolygonOp([
            (0.16, 0.16),
            (0.84, 0.16),
            (0.84, 0.54),
            (0.50, 0.90),
            (0.16, 0.54),
          ]),
          color: Color(0xFF4F46E5),
        ),
        ShapeLayer(
          op: CircleOp(0.50, 0.46, 0.16),
          color: _cGold,
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 26,
      itemIndex: 4,
      name: 'Chalice',
      aspectRatio: 0.86,
      primaryColor: _cGold,
      accentColor: _cRed,
      layers: const [
        ShapeLayer(
          op: PolygonOp([
            (0.22, 0.14),
            (0.78, 0.14),
            (0.64, 0.54),
            (0.36, 0.54),
          ]),
          color: _cGold,
        ),
        ShapeLayer(op: CapsuleOp(0.50, 0.50, 0.50, 0.78, 0.10), color: _cAmber),
        ShapeLayer(op: RRectOp(0.24, 0.74, 0.52, 0.14, 0.05), color: _cGold),
      ],
    ),
    ItemDef(
      categoryIndex: 26,
      itemIndex: 5,
      name: 'Rune Tablet',
      aspectRatio: 0.84,
      primaryColor: Color(0xFF6366F1),
      accentColor: Color(0xFF38BDF8),
      layers: const [
        ShapeLayer(
          op: RRectOp(0.20, 0.12, 0.60, 0.76, 0.16),
          color: Color(0xFF6366F1),
        ),
        ShapeLayer(
          op: TriangleOp(0.50, 0.28, 0.34, 0.64, 0.66, 0.64),
          color: Color(0xFF38BDF8),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 26,
      itemIndex: 6,
      name: 'Spire',
      aspectRatio: 0.74,
      primaryColor: Color(0xFF7C3AED),
      accentColor: _cGold,
      layers: const [
        ShapeLayer(
          op: TriangleOp(0.50, 0.08, 0.24, 0.70, 0.76, 0.70),
          color: Color(0xFF7C3AED),
        ),
        ShapeLayer(op: RRectOp(0.20, 0.66, 0.60, 0.22, 0.06), color: _cGold),
      ],
    ),
    ItemDef(
      categoryIndex: 26,
      itemIndex: 7,
      name: 'Monolith',
      aspectRatio: 0.78,
      primaryColor: Color(0xFF1E293B),
      accentColor: Color(0xFF22D3EE),
      layers: const [
        ShapeLayer(
          op: PolygonOp([
            (0.34, 0.10),
            (0.66, 0.10),
            (0.76, 0.88),
            (0.24, 0.88),
          ]),
          color: Color(0xFF1E293B),
        ),
        ShapeLayer(
          op: CircleOp(0.50, 0.42, 0.10),
          color: Color(0xFF22D3EE),
          inMask: false,
        ),
      ],
    ),
    ItemDef(
      categoryIndex: 26,
      itemIndex: 8,
      name: 'Royal Crown',
      aspectRatio: 1.15,
      primaryColor: _cGold,
      accentColor: Color(0xFF7C3AED),
      layers: const [
        ShapeLayer(
          op: EllipseOp(0.50, 0.40, 0.30, 0.24),
          color: Color(0xFF7C3AED),
        ),
        ShapeLayer(op: RRectOp(0.14, 0.46, 0.72, 0.36, 0.10), color: _cGold),
        ShapeLayer(op: CircleOp(0.50, 0.16, 0.10), color: _cGold),
      ],
    ),
    ItemDef(
      categoryIndex: 26,
      itemIndex: 9,
      name: 'Zenith',
      aspectRatio: 1.0,
      primaryColor: Color(0xFF4F46E5),
      accentColor: _cGold,
      layers: const [
        ShapeLayer(op: CircleOp(0.50, 0.50, 0.34), color: Color(0xFF4F46E5)),
        ShapeLayer(
          op: PolygonOp([
            (0.50, 0.08),
            (0.64, 0.36),
            (0.92, 0.50),
            (0.64, 0.64),
            (0.50, 0.92),
            (0.36, 0.64),
            (0.08, 0.50),
            (0.36, 0.36),
          ]),
          color: _cGold,
        ),
      ],
    ),
  ],
];
