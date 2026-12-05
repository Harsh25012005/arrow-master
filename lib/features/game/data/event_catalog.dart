import 'package:flutter/material.dart';

import 'item_shapes_part1.dart' show ItemDef;
import 'shape_dsl.dart';
import 'world_catalog.dart' show CategoryCatalog;

/// A limited-time event: one board per special shape, played in order, with
/// an exclusive arrow theme for clearing them all.
class SeasonalEventDef {
  const SeasonalEventDef({
    required this.id,
    required this.slot,
    required this.name,
    required this.subtitle,
    required this.start,
    required this.end,
    required this.items,
    required this.gradientTop,
    required this.gradientBottom,
    required this.rewardThemeId,
    required this.rewardThemeName,
    required this.icon,
    this.coinsPerLevel = 40,
  });

  /// `<key>_<startYear>`, e.g. `halloween_2027`.
  final String id;

  /// Position in [EventCatalog.templates] (stable across years).
  final int slot;
  final String name;
  final String subtitle;

  /// Inclusive start (local midnight) and exclusive end of the event.
  final DateTime start;
  final DateTime end;
  final List<ItemDef> items;
  final Color gradientTop;
  final Color gradientBottom;
  final String rewardThemeId;
  final String rewardThemeName;
  final IconData icon;
  final int coinsPerLevel;

  int get levelCount => items.length;

  bool isActive(DateTime now) => !now.isBefore(start) && now.isBefore(end);

  Duration remaining(DateTime now) =>
      end.isAfter(now) ? end.difference(now) : Duration.zero;

  ItemDef itemFor(int n) => items[(n - 1).clamp(0, items.length - 1)];

  /// Game level number used for this event's stage [n] (1..10).
  int levelId(int n) => EventCatalog.levelId(slot, n);
}

/// Static description of a recurring yearly event.
class EventTemplate {
  const EventTemplate({
    required this.key,
    required this.name,
    required this.subtitle,
    required this.startMonth,
    required this.startDay,
    required this.endMonth,
    required this.endDay,
    required this.gradientTop,
    required this.gradientBottom,
    required this.rewardThemeId,
    required this.rewardThemeName,
    required this.icon,
    this.itemNames = const <String>[],
    this.customItems,
  });

  final String key;
  final String name;
  final String subtitle;

  /// Inclusive start / exclusive end (month, day). An end month earlier than
  /// the start month means the event crosses New Year.
  final int startMonth;
  final int startDay;
  final int endMonth;
  final int endDay;
  final Color gradientTop;
  final Color gradientBottom;
  final String rewardThemeId;
  final String rewardThemeName;
  final IconData icon;

  /// Shapes reused from the main catalog, by name.
  final List<String> itemNames;

  /// Hand-made shapes (Winter).
  final List<ItemDef>? customItems;

  bool get crossesYear => endMonth < startMonth;
}

const _ice = Color(0xFF8FD3FF);
const _iceDeep = Color(0xFF4FA8E8);
const _snow = Color(0xFFF4FAFF);
const _pine = Color(0xFF2E9D57);
const _pineDark = Color(0xFF237A43);
const _red = Color(0xFFE83A4E);
const _gold = Color(0xFFFFC82C);
const _brown = Color(0xFF9A5B2E);
const _cookie = Color(0xFFC98A4B);
const _white = Color(0xFFFFFFFF);
const _ink = Color(0xFF141B34);
const _cream = Color(0xFFFFF3DC);
const _grey = Color(0xFFB9C4D6);
const _purple = Color(0xFF8E5CF0);

/// The 10 Winter shapes (category index 90 keeps them apart from campaign).
const List<ItemDef> winterItems = <ItemDef>[
  ItemDef(
    categoryIndex: 90,
    itemIndex: 0,
    name: 'Snowflake',
    aspectRatio: 1.0,
    primaryColor: _ice,
    accentColor: _snow,
    layers: [
      ShapeLayer(op: CapsuleOp(0.50, 0.12, 0.50, 0.88, 0.085), color: _ice),
      ShapeLayer(op: CapsuleOp(0.17, 0.31, 0.83, 0.69, 0.085), color: _ice),
      ShapeLayer(op: CapsuleOp(0.17, 0.69, 0.83, 0.31, 0.085), color: _ice),
      ShapeLayer(op: CircleOp(0.50, 0.50, 0.17), color: _ice),
      ShapeLayer(
        op: CapsuleOp(0.50, 0.24, 0.40, 0.16, 0.035),
        color: _ice,
        artOnly: true,
      ),
      ShapeLayer(
        op: CapsuleOp(0.50, 0.24, 0.60, 0.16, 0.035),
        color: _ice,
        artOnly: true,
      ),
      ShapeLayer(
        op: CapsuleOp(0.50, 0.76, 0.40, 0.84, 0.035),
        color: _ice,
        artOnly: true,
      ),
      ShapeLayer(
        op: CapsuleOp(0.50, 0.76, 0.60, 0.84, 0.035),
        color: _ice,
        artOnly: true,
      ),
      ShapeLayer(op: CircleOp(0.50, 0.50, 0.07), color: _snow, inMask: false),
    ],
  ),
  ItemDef(
    categoryIndex: 90,
    itemIndex: 1,
    name: 'Sled',
    aspectRatio: 1.35,
    primaryColor: _red,
    accentColor: _brown,
    layers: [
      ShapeLayer(op: RRectOp(0.16, 0.30, 0.62, 0.30, 0.07), color: _red),
      ShapeLayer(op: CapsuleOp(0.20, 0.60, 0.30, 0.74, 0.06), color: _brown),
      ShapeLayer(op: CapsuleOp(0.66, 0.60, 0.56, 0.74, 0.06), color: _brown),
      ShapeLayer(op: CapsuleOp(0.10, 0.80, 0.80, 0.80, 0.06), color: _grey),
      ShapeLayer(op: CircleOp(0.84, 0.70, 0.11), color: _grey),
      ShapeLayer(
        op: RectOp(0.20, 0.40, 0.54, 0.05),
        color: _white,
        inMask: false,
      ),
    ],
  ),
  ItemDef(
    categoryIndex: 90,
    itemIndex: 2,
    name: 'Xmas Tree',
    aspectRatio: 0.82,
    primaryColor: _pine,
    accentColor: _gold,
    layers: [
      ShapeLayer(op: RectOp(0.42, 0.76, 0.16, 0.16), color: _brown),
      ShapeLayer(
        op: TriangleOp(0.50, 0.44, 0.12, 0.82, 0.88, 0.82),
        color: _pine,
      ),
      ShapeLayer(
        op: TriangleOp(0.50, 0.28, 0.19, 0.62, 0.81, 0.62),
        color: _pine,
      ),
      ShapeLayer(
        op: TriangleOp(0.50, 0.14, 0.26, 0.44, 0.74, 0.44),
        color: _pine,
      ),
      ShapeLayer(
        op: PolygonOp([
          (0.50, 0.04),
          (0.54, 0.12),
          (0.62, 0.13),
          (0.56, 0.18),
          (0.58, 0.26),
          (0.50, 0.21),
          (0.42, 0.26),
          (0.44, 0.18),
          (0.38, 0.13),
          (0.46, 0.12),
        ]),
        color: _gold,
      ),
      ShapeLayer(op: CircleOp(0.40, 0.52, 0.035), color: _red, inMask: false),
      ShapeLayer(op: CircleOp(0.62, 0.40, 0.035), color: _gold, inMask: false),
      ShapeLayer(op: CircleOp(0.58, 0.70, 0.035), color: _red, inMask: false),
      ShapeLayer(op: CircleOp(0.32, 0.74, 0.035), color: _gold, inMask: false),
    ],
  ),
  ItemDef(
    categoryIndex: 90,
    itemIndex: 3,
    name: 'Ornament',
    aspectRatio: 0.9,
    primaryColor: _purple,
    accentColor: _gold,
    layers: [
      ShapeLayer(op: CircleOp(0.50, 0.60, 0.33), color: _purple),
      ShapeLayer(op: RRectOp(0.40, 0.18, 0.20, 0.12, 0.03), color: _gold),
      ShapeLayer(op: CircleOp(0.50, 0.13, 0.06), color: _gold),
      ShapeLayer(
        op: RectOp(0.17, 0.54, 0.66, 0.08),
        color: _gold,
        inMask: false,
      ),
      ShapeLayer(
        op: RectOp(0.20, 0.68, 0.60, 0.05),
        color: _snow,
        inMask: false,
      ),
      ShapeLayer(
        op: EllipseOp(0.38, 0.44, 0.07, 0.10, angleRad: 0.5),
        color: _white,
        inMask: false,
      ),
    ],
  ),
  ItemDef(
    categoryIndex: 90,
    itemIndex: 4,
    name: 'Gingerbread',
    aspectRatio: 0.9,
    primaryColor: _cookie,
    accentColor: _white,
    layers: [
      ShapeLayer(op: CircleOp(0.50, 0.22, 0.15), color: _cookie),
      ShapeLayer(op: RRectOp(0.33, 0.34, 0.34, 0.34, 0.10), color: _cookie),
      ShapeLayer(op: CapsuleOp(0.16, 0.42, 0.84, 0.42, 0.08), color: _cookie),
      ShapeLayer(op: CapsuleOp(0.42, 0.62, 0.30, 0.86, 0.09), color: _cookie),
      ShapeLayer(op: CapsuleOp(0.58, 0.62, 0.70, 0.86, 0.09), color: _cookie),
      ShapeLayer(op: CircleOp(0.45, 0.19, 0.022), color: _ink, inMask: false),
      ShapeLayer(op: CircleOp(0.55, 0.19, 0.022), color: _ink, inMask: false),
      ShapeLayer(op: CircleOp(0.50, 0.44, 0.03), color: _red, inMask: false),
      ShapeLayer(op: CircleOp(0.50, 0.55, 0.03), color: _red, inMask: false),
      ShapeLayer(
        op: CapsuleOp(0.45, 0.27, 0.55, 0.27, 0.012),
        color: _white,
        inMask: false,
      ),
    ],
  ),
  ItemDef(
    categoryIndex: 90,
    itemIndex: 5,
    name: 'Hot Cocoa',
    aspectRatio: 1.05,
    primaryColor: _red,
    accentColor: _cream,
    layers: [
      ShapeLayer(op: RRectOp(0.18, 0.34, 0.50, 0.52, 0.08), color: _red),
      ShapeLayer(
        op: CutoutMaskOp(CircleOp(0.70, 0.58, 0.15), [
          CircleOp(0.70, 0.58, 0.07),
        ]),
        color: _red,
      ),
      ShapeLayer(op: CircleOp(0.30, 0.32, 0.08), color: _cream),
      ShapeLayer(op: CircleOp(0.45, 0.29, 0.08), color: _cream),
      ShapeLayer(op: CircleOp(0.58, 0.32, 0.07), color: _cream),
      ShapeLayer(
        op: CapsuleOp(0.36, 0.16, 0.40, 0.06, 0.025),
        color: _grey,
        artOnly: true,
      ),
      ShapeLayer(
        op: CapsuleOp(0.50, 0.15, 0.54, 0.05, 0.025),
        color: _grey,
        artOnly: true,
      ),
      ShapeLayer(
        op: RectOp(0.18, 0.56, 0.50, 0.06),
        color: _white,
        inMask: false,
      ),
    ],
  ),
  ItemDef(
    categoryIndex: 90,
    itemIndex: 6,
    name: 'Ice Skate',
    aspectRatio: 1.1,
    primaryColor: _white,
    accentColor: _grey,
    layers: [
      ShapeLayer(
        op: PolygonOp([
          (0.22, 0.12),
          (0.50, 0.12),
          (0.52, 0.46),
          (0.82, 0.54),
          (0.86, 0.72),
          (0.20, 0.72),
        ]),
        color: _snow,
      ),
      ShapeLayer(op: CapsuleOp(0.16, 0.84, 0.86, 0.84, 0.045), color: _grey),
      ShapeLayer(op: RectOp(0.28, 0.72, 0.06, 0.12), color: _grey),
      ShapeLayer(op: RectOp(0.70, 0.72, 0.06, 0.12), color: _grey),
      ShapeLayer(
        op: RectOp(0.22, 0.12, 0.28, 0.08),
        color: _iceDeep,
        inMask: false,
      ),
      ShapeLayer(op: CircleOp(0.42, 0.32, 0.022), color: _ink, inMask: false),
      ShapeLayer(op: CircleOp(0.44, 0.42, 0.022), color: _ink, inMask: false),
    ],
  ),
  ItemDef(
    categoryIndex: 90,
    itemIndex: 7,
    name: 'Snow Globe',
    aspectRatio: 0.9,
    primaryColor: _ice,
    accentColor: _brown,
    layers: [
      ShapeLayer(op: CircleOp(0.50, 0.44, 0.34), color: _ice),
      ShapeLayer(op: RRectOp(0.22, 0.72, 0.56, 0.18, 0.06), color: _brown),
      ShapeLayer(
        op: TriangleOp(0.50, 0.26, 0.38, 0.56, 0.62, 0.56),
        color: _pineDark,
        inMask: false,
      ),
      ShapeLayer(
        op: EllipseOp(0.50, 0.66, 0.26, 0.07),
        color: _snow,
        inMask: false,
      ),
      ShapeLayer(op: CircleOp(0.34, 0.30, 0.025), color: _white, inMask: false),
      ShapeLayer(op: CircleOp(0.66, 0.36, 0.025), color: _white, inMask: false),
      ShapeLayer(
        op: EllipseOp(0.36, 0.24, 0.06, 0.10, angleRad: 0.6),
        color: _white,
        inMask: false,
      ),
    ],
  ),
  ItemDef(
    categoryIndex: 90,
    itemIndex: 8,
    name: 'Earmuffs',
    aspectRatio: 1.15,
    primaryColor: _red,
    accentColor: _grey,
    layers: [
      ShapeLayer(
        op: CutoutMaskOp(CircleOp(0.50, 0.56, 0.38), [
          CircleOp(0.50, 0.56, 0.28),
          RectOp(0.0, 0.56, 1.0, 0.50),
        ]),
        color: _grey,
      ),
      ShapeLayer(op: CircleOp(0.17, 0.62, 0.15), color: _red),
      ShapeLayer(op: CircleOp(0.83, 0.62, 0.15), color: _red),
      ShapeLayer(op: CircleOp(0.17, 0.62, 0.07), color: _snow, inMask: false),
      ShapeLayer(op: CircleOp(0.83, 0.62, 0.07), color: _snow, inMask: false),
    ],
  ),
  ItemDef(
    categoryIndex: 90,
    itemIndex: 9,
    name: 'Beanie',
    aspectRatio: 1.05,
    primaryColor: _iceDeep,
    accentColor: _white,
    layers: [
      ShapeLayer(
        op: CutoutMaskOp(EllipseOp(0.50, 0.66, 0.36, 0.44), [
          RectOp(0.0, 0.70, 1.0, 0.40),
        ]),
        color: _iceDeep,
      ),
      ShapeLayer(op: RRectOp(0.12, 0.62, 0.76, 0.20, 0.06), color: _snow),
      ShapeLayer(op: CircleOp(0.50, 0.17, 0.11), color: _snow),
      ShapeLayer(
        op: RectOp(0.20, 0.40, 0.60, 0.06),
        color: _white,
        inMask: false,
      ),
    ],
  ),
];

abstract final class EventCatalog {
  static const String winterThemeId = 'event_frosty';

  /// 13 yearly events back to back, so one is always live.
  static const List<EventTemplate> templates = <EventTemplate>[
    EventTemplate(
      key: 'cafe',
      name: 'Cozy Cafe',
      subtitle: '10 tasty treats',
      startMonth: 1,
      startDay: 16,
      endMonth: 2,
      endDay: 1,
      gradientTop: Color(0xFFD9A066),
      gradientBottom: Color(0xFF9C6B44),
      rewardThemeId: 'event_mocha',
      rewardThemeName: 'Mocha Swirl',
      icon: Icons.local_cafe_rounded,
      itemNames: [
        'Coffee Mug',
        'Teapot',
        'Croissant',
        'Cookie',
        'Muffin',
        'Cake Slice',
        'Pie Slice',
        'Chocolate',
        'Milk Bottle',
        'Cupcake',
      ],
    ),
    EventTemplate(
      key: 'valentine',
      name: 'Valentine Hearts',
      subtitle: '10 lovely shapes',
      startMonth: 2,
      startDay: 1,
      endMonth: 2,
      endDay: 22,
      gradientTop: Color(0xFFFF8AB8),
      gradientBottom: Color(0xFFE0487F),
      rewardThemeId: 'event_cupid',
      rewardThemeName: 'Cupid Rose',
      icon: Icons.favorite_rounded,
      itemNames: [
        'Heart',
        'Cupcake',
        'Lollipop',
        'Gift Box',
        'Balloon',
        'Ribbon Bow',
        'Flower',
        'Strawberry',
        'Cherry',
        'Crown',
      ],
    ),
    EventTemplate(
      key: 'space',
      name: 'Space Quest',
      subtitle: '10 cosmic shapes',
      startMonth: 2,
      startDay: 22,
      endMonth: 3,
      endDay: 15,
      gradientTop: Color(0xFF7C6CF0),
      gradientBottom: Color(0xFF3F3A9E),
      rewardThemeId: 'event_nebula',
      rewardThemeName: 'Nebula',
      icon: Icons.rocket_launch_rounded,
      itemNames: [
        'Saturn',
        'UFO',
        'Rocket',
        'Satellite',
        'Telescope',
        'Alien',
        'Starship',
        'Comet',
        'Meteor',
        'Crater Moon',
      ],
    ),
    EventTemplate(
      key: 'spring',
      name: 'Spring Bloom',
      subtitle: '10 springtime shapes',
      startMonth: 3,
      startDay: 15,
      endMonth: 4,
      endDay: 15,
      gradientTop: Color(0xFF8EDB7A),
      gradientBottom: Color(0xFF4FAE6A),
      rewardThemeId: 'event_blossom',
      rewardThemeName: 'Blossom',
      icon: Icons.local_florist_rounded,
      itemNames: [
        'Flower',
        'Tulip',
        'Butterfly',
        'Ladybug',
        'Bee',
        'Rainbow',
        'Umbrella',
        'Raindrop',
        'Clover',
        'Snail',
      ],
    ),
    EventTemplate(
      key: 'farm',
      name: 'Farm Fresh',
      subtitle: '10 farmyard shapes',
      startMonth: 4,
      startDay: 15,
      endMonth: 5,
      endDay: 11,
      gradientTop: Color(0xFFB5D56A),
      gradientBottom: Color(0xFF6E9E3A),
      rewardThemeId: 'event_harvest',
      rewardThemeName: 'Harvest',
      icon: Icons.agriculture_rounded,
      itemNames: [
        'Carrot',
        'Corn',
        'Broccoli',
        'Tomato',
        'Pea Pod',
        'Eggplant',
        'Bell Pepper',
        'Turnip',
        'Barn',
        'Rooster',
      ],
    ),
    EventTemplate(
      key: 'music',
      name: 'Music Fest',
      subtitle: '10 groovy shapes',
      startMonth: 5,
      startDay: 11,
      endMonth: 6,
      endDay: 1,
      gradientTop: Color(0xFFC07CF0),
      gradientBottom: Color(0xFF7B3FC4),
      rewardThemeId: 'event_disco',
      rewardThemeName: 'Disco Beat',
      icon: Icons.music_note_rounded,
      itemNames: [
        'Guitar',
        'Music Note',
        'Headphones',
        'Microphone',
        'Drum',
        'Trumpet',
        'Saxophone',
        'Speaker',
        'Piano',
        'Vinyl Disc',
      ],
    ),
    EventTemplate(
      key: 'summer',
      name: 'Summer Splash',
      subtitle: '10 sunny shapes',
      startMonth: 6,
      startDay: 1,
      endMonth: 7,
      endDay: 11,
      gradientTop: Color(0xFF5FD4E8),
      gradientBottom: Color(0xFF2A8FD0),
      rewardThemeId: 'event_tropic',
      rewardThemeName: 'Tropic Wave',
      icon: Icons.wb_sunny_rounded,
      itemNames: [
        'Sun',
        'Ice Cream',
        'Popsicle',
        'Watermelon',
        'Sailboat',
        'Starfish',
        'Shell',
        'Crab',
        'Palm Tree',
        'Dolphin',
      ],
    ),
    EventTemplate(
      key: 'sports',
      name: 'Sports Week',
      subtitle: '10 sporty shapes',
      startMonth: 7,
      startDay: 11,
      endMonth: 8,
      endDay: 11,
      gradientTop: Color(0xFFFFB347),
      gradientBottom: Color(0xFFE07A1F),
      rewardThemeId: 'event_champion',
      rewardThemeName: 'Champion Gold',
      icon: Icons.emoji_events_rounded,
      itemNames: [
        'Trophy',
        'Soccer Ball',
        'Basketball',
        'Baseball Bat',
        'Tennis Racket',
        'Bowling Pin',
        'Dumbbell',
        'Whistle',
        'Medallion',
        'Chess Rook',
      ],
    ),
    EventTemplate(
      key: 'school',
      name: 'Back to School',
      subtitle: '10 classroom shapes',
      startMonth: 8,
      startDay: 11,
      endMonth: 9,
      endDay: 11,
      gradientTop: Color(0xFF6FB6FF),
      gradientBottom: Color(0xFF3D7BE0),
      rewardThemeId: 'event_crayon',
      rewardThemeName: 'Crayon Box',
      icon: Icons.school_rounded,
      itemNames: [
        'Pencil',
        'Book',
        'Grad Cap',
        'Ruler',
        'Backpack',
        'Notebook',
        'Globe',
        'Envelope',
        'Pushpin',
        'Briefcase',
      ],
    ),
    EventTemplate(
      key: 'pirate',
      name: 'Pirate Seas',
      subtitle: '10 seafaring shapes',
      startMonth: 9,
      startDay: 11,
      endMonth: 10,
      endDay: 10,
      gradientTop: Color(0xFF4CB8B0),
      gradientBottom: Color(0xFF26707A),
      rewardThemeId: 'event_corsair',
      rewardThemeName: 'Corsair',
      icon: Icons.sailing_rounded,
      itemNames: [
        'Anchor',
        'Pirate Ship',
        'Compass',
        'Trident',
        'Pearl',
        'Ship Wheel',
        'Spyglass',
        'Island',
        'Scroll Map',
        'Chest',
      ],
    ),
    EventTemplate(
      key: 'halloween',
      name: 'Halloween Night',
      subtitle: '10 spooky shapes',
      startMonth: 10,
      startDay: 10,
      endMonth: 11,
      endDay: 6,
      gradientTop: Color(0xFFFF9A3C),
      gradientBottom: Color(0xFF7A3FB0),
      rewardThemeId: 'event_spooky',
      rewardThemeName: 'Spooky Night',
      icon: Icons.nightlight_round,
      itemNames: [
        'Pumpkin',
        'Ghost',
        'Wizard Hat',
        'Cauldron',
        'Potion',
        'Crystal Ball',
        'Moon',
        'Owl',
        'Candle',
        'Magic Wand',
      ],
    ),
    EventTemplate(
      key: 'camping',
      name: 'Camping Trip',
      subtitle: '10 outdoor shapes',
      startMonth: 11,
      startDay: 6,
      endMonth: 12,
      endDay: 1,
      gradientTop: Color(0xFFE0A15A),
      gradientBottom: Color(0xFF8A5A2E),
      rewardThemeId: 'event_campfire',
      rewardThemeName: 'Campfire',
      icon: Icons.forest_rounded,
      itemNames: [
        'Campfire',
        'Tent',
        'Lantern',
        'Mountain',
        'Kayak',
        'Hiking Boot',
        'Binoculars',
        'Pine Cone',
        'Signpost',
        'Acorn',
      ],
    ),
    EventTemplate(
      key: 'winter',
      name: 'Winter Wonderland',
      subtitle: '10 frosty shapes',
      startMonth: 12,
      startDay: 1,
      endMonth: 1,
      endDay: 16,
      gradientTop: Color(0xFF7CC8FF),
      gradientBottom: Color(0xFF6A7CF0),
      rewardThemeId: winterThemeId,
      rewardThemeName: 'Frosty Ice',
      icon: Icons.ac_unit_rounded,
      customItems: winterItems,
    ),
  ];

  static final int winterSlot = templates.indexWhere((t) => t.key == 'winter');

  static final Map<int, List<ItemDef>> _itemsCache = <int, List<ItemDef>>{};

  /// The 10 shapes of the event in [slot].
  static List<ItemDef> itemsForSlot(int slot) {
    final s = slot.clamp(0, templates.length - 1);
    return _itemsCache.putIfAbsent(s, () {
      final t = templates[s];
      if (t.customItems != null) return t.customItems!;
      final byName = <String, ItemDef>{
        for (final it in CategoryCatalog.allItems) it.name: it,
      };
      return [for (final n in t.itemNames) byName[n]!];
    });
  }

  /// Level number for stage [n] (1..10) of the event in [slot].
  static int levelId(int slot, int n) => (slot + 1) * 100 + n.clamp(1, 10);

  /// Splits an event level number into (slot, stage 1..10). Numbers below
  /// 100 are older Winter levels (kept so saved progress still works).
  static ({int slot, int n}) decode(int levelId) {
    if (levelId < 100) return (slot: winterSlot, n: levelId.clamp(1, 10));
    final slot = (levelId ~/ 100 - 1).clamp(0, templates.length - 1);
    return (slot: slot, n: (levelId % 100).clamp(1, 10));
  }

  /// Canonical level number (e.g. 3 -> Winter's 1303).
  static int normalize(int levelId) {
    final d = decode(levelId);
    return EventCatalog.levelId(d.slot, d.n);
  }

  static ItemDef itemForLevelId(int levelId) {
    final d = decode(levelId);
    return itemsForSlot(d.slot)[d.n - 1];
  }

  static SeasonalEventDef _build(int slot, int startYear) {
    final t = templates[slot];
    final endYear = t.crossesYear ? startYear + 1 : startYear;
    return SeasonalEventDef(
      id: '${t.key}_$startYear',
      slot: slot,
      name: t.name,
      subtitle: t.subtitle,
      start: DateTime(startYear, t.startMonth, t.startDay),
      end: DateTime(endYear, t.endMonth, t.endDay),
      items: itemsForSlot(slot),
      gradientTop: t.gradientTop,
      gradientBottom: t.gradientBottom,
      rewardThemeId: t.rewardThemeId,
      rewardThemeName: t.rewardThemeName,
      icon: t.icon,
    );
  }

  /// The Winter event starting in December of [startYear].
  static SeasonalEventDef winterFor(int startYear) =>
      _build(winterSlot, startYear);

  /// The event running at [now] (one is always live).
  static SeasonalEventDef? activeAt(DateTime now) {
    for (var slot = 0; slot < templates.length; slot++) {
      final t = templates[slot];
      final startYear = (t.crossesYear && now.month < t.startMonth)
          ? now.year - 1
          : now.year;
      final ev = _build(slot, startYear);
      if (ev.isActive(now)) return ev;
    }
    return null;
  }

  /// The event that [levelId] belongs to if it is live at [now].
  static SeasonalEventDef? activeForLevelId(int levelId, DateTime now) {
    final ev = activeAt(now);
    if (ev == null || ev.slot != decode(levelId).slot) return null;
    return ev;
  }

  /// Finds an event by id (e.g. `winter_2026`), even when not active.
  static SeasonalEventDef? byId(String id) {
    final cut = id.lastIndexOf('_');
    if (cut <= 0) return null;
    final key = id.substring(0, cut);
    final year = int.tryParse(id.substring(cut + 1));
    final slot = templates.indexWhere((t) => t.key == key);
    if (year == null || slot < 0) return null;
    return _build(slot, year);
  }
}
