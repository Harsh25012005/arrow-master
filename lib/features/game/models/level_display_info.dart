import '../data/event_catalog.dart';
import '../data/world_catalog.dart';
import 'arrow_puzzle_models.dart';

/// Single source of truth for displaying any Normal, World, or Daily level
/// across Home, Worlds, Game HUD, dialogs, and Profile stats.
class LevelDisplayInfo {
  const LevelDisplayInfo({
    required this.globalNumber,
    required this.categoryName,
    required this.itemName,
    required this.tierInItem,
    required this.mode,
  });

  factory LevelDisplayInfo.fromNormalLevel(int levelNumber) {
    final g = levelNumber.clamp(1, CategoryCatalog.totalLevels);
    return LevelDisplayInfo(
      globalNumber: g,
      categoryName: 'Normal',
      itemName: 'Classic Grid',
      tierInItem: 0,
      mode: GameMode.normal,
    );
  }

  factory LevelDisplayInfo.fromCampaignLevel(int levelNumber) {
    final g = levelNumber.clamp(1, CategoryCatalog.totalLevels);
    final category = CategoryCatalog.categoryForLevel(g);
    final item = CategoryCatalog.itemForLevel(g);
    final tier = CategoryCatalog.itemStageForLevel(g);
    return LevelDisplayInfo(
      globalNumber: g,
      categoryName: category.name,
      itemName: item.name,
      tierInItem: tier,
      mode: GameMode.world,
    );
  }

  factory LevelDisplayInfo.daily({DateTime? date}) {
    final item = CategoryCatalog.itemForDaily(date);
    final category = CategoryCatalog.categoryForIndex(item.categoryIndex);
    return LevelDisplayInfo(
      globalNumber: 0,
      categoryName: category.name,
      itemName: item.name,
      tierInItem: 0,
      mode: GameMode.daily,
    );
  }

  /// Event level [levelNumber] (slot-encoded, see [EventCatalog.levelId]).
  factory LevelDisplayInfo.event(int levelNumber, {DateTime? date}) {
    final d = EventCatalog.decode(levelNumber);
    return LevelDisplayInfo(
      globalNumber: d.n,
      categoryName: EventCatalog.templates[d.slot].name,
      itemName: EventCatalog.itemsForSlot(d.slot)[d.n - 1].name,
      tierInItem: d.n,
      mode: GameMode.event,
    );
  }

  factory LevelDisplayInfo.resolve({
    required int levelNumber,
    GameMode? mode,
    bool isDaily = false,
    DateTime? dailyDate,
  }) {
    final effective = isDaily ? GameMode.daily : (mode ?? GameMode.world);
    return switch (effective) {
      GameMode.daily => LevelDisplayInfo.daily(date: dailyDate),
      GameMode.normal => LevelDisplayInfo.fromNormalLevel(levelNumber),
      GameMode.world => LevelDisplayInfo.fromCampaignLevel(levelNumber),
      GameMode.event => LevelDisplayInfo.event(levelNumber, date: dailyDate),
    };
  }

  final int globalNumber;
  final String categoryName;
  final String itemName;
  final int tierInItem;
  final GameMode mode;

  bool get isDaily => mode == GameMode.daily;
  bool get isNormal => mode == GameMode.normal;
  bool get isWorld => mode == GameMode.world;

  String get paddedNumber => globalNumber.toString().padLeft(2, '0');

  /// Primary label shown identically across Home, Worlds, Game HUD, and dialogs.
  /// Shape (World) levels show the shape's name instead of a level number.
  String get primaryLabel => switch (mode) {
    GameMode.daily => 'DAILY PUZZLE',
    GameMode.normal => 'LEVEL $paddedNumber',
    GameMode.world || GameMode.event => itemName.toUpperCase(),
  };

  /// Stage tag for a shape's 4 levels (`STAGE 1`..`STAGE 4`).
  String get stageLabel => 'STAGE $tierInItem';

  /// Secondary detail line differentiating Normal Grid vs World Shape vs Daily.
  String get secondaryLabel => switch (mode) {
    GameMode.daily => itemName,
    GameMode.normal => 'Classic Board',
    GameMode.world => '$categoryName • Stage $tierInItem/4',
    GameMode.event => '$categoryName • $tierInItem/10',
  };
}
