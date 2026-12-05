import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Coin pack sold for placeholder real-money currency in the Shop.
class CoinPackDef {
  const CoinPackDef({
    required this.id,
    required this.coins,
    required this.priceLabel,
    this.badge,
    this.iconSize = 36,
  });

  final String id;
  final int coins;
  final String priceLabel;
  final String? badge;
  final double iconSize;
}

/// Gem pack sold for placeholder real-money currency in the Shop.
class GemPackDef {
  const GemPackDef({
    required this.id,
    required this.gems,
    required this.priceLabel,
    this.badge,
    this.iconSize = 34,
  });

  final String id;
  final int gems;
  final String priceLabel;
  final String? badge;
  final double iconSize;
}

/// Key bundle bought with Gems in the Shop.
class KeyPackDef {
  const KeyPackDef({
    required this.id,
    required this.keys,
    required this.gemCost,
    this.badge,
  });

  final String id;
  final int keys;
  final int gemCost;
  final String? badge;
}

/// Arrow color/shader theme rendered on [PuzzleBoard] and preview cards.
/// Themes with [isCategoryExclusive] cannot be bought with coins and instead
/// unlock automatically upon earning [unlockStarsRequired] stars in that Category.
class ArrowThemeDef {
  const ArrowThemeDef({
    required this.id,
    required this.name,
    required this.coinCost,
    required this.primaryColor,
    this.gradientColors,
    this.unlockCategoryIndex,
    this.unlockStarsRequired = 90,
    this.eventOnly = false,
    this.eventName,
  });

  final String id;
  final String name;
  final int coinCost;
  final Color primaryColor;
  final List<Color>? gradientColors;
  final int? unlockCategoryIndex;
  final int unlockStarsRequired;

  /// Only granted by finishing a seasonal event (never sold).
  final bool eventOnly;

  /// Event that awards this theme (for [eventOnly] themes).
  final String? eventName;

  int? get unlockWorldIndex => unlockCategoryIndex;
  bool get isGradient => gradientColors != null && gradientColors!.length >= 2;
  bool get isCategoryExclusive => unlockCategoryIndex != null;
  bool get isWorldExclusive => isCategoryExclusive;
}

/// Single source of truth for all Shop packs, placeholder prices, and arrow themes.
abstract final class ShopCatalog {
  /// Master toggle for real-money IAP items (Coin packs, Gem packs, Starter
  /// Bundle, Remove Ads, and Restore Purchases). While `false`, those items
  /// render a disabled "COMING SOON" state and keep [PurchaseService]
  /// unreachable.
  static const bool realMoneyPurchasesEnabled = false;

  static const Duration freeGiftCooldown = Duration(hours: 4);
  static const int freeGiftCoins = 50;

  /// Watch-ad rewards in Shop › Extras.
  static const Duration adKeyCooldown = Duration(hours: 6);
  static const int adKeyAmount = 1;
  static const Duration adGemsCooldown = Duration(hours: 4);
  static const int adGemsAmount = 5;
  static const int hintPackCount = 5;
  static const int hintPackCoinCost = 100;
  static const String removeAdsProductId = 'am_remove_ads';
  static const String removeAdsPriceLabel = 'Rs 299';
  static const String starterBundleProductId = 'am_starter_bundle';
  static const String starterBundlePriceLabel = 'Rs 149';
  static const int starterBundleCoins = 1500;
  static const int starterBundleGems = 75;
  static const int starterBundleKeys = 3;

  static const List<CoinPackDef> coinPacks = <CoinPackDef>[
    CoinPackDef(
      id: 'am_coins_1000',
      coins: 1000,
      priceLabel: 'Rs 79',
      iconSize: 30,
    ),
    CoinPackDef(
      id: 'am_coins_3000',
      coins: 3000,
      priceLabel: 'Rs 199',
      badge: 'BEST VALUE',
      iconSize: 36,
    ),
    CoinPackDef(
      id: 'am_coins_8000',
      coins: 8000,
      priceLabel: 'Rs 449',
      iconSize: 42,
    ),
    CoinPackDef(
      id: 'am_coins_20000',
      coins: 20000,
      priceLabel: 'Rs 899',
      badge: 'MEGA PACK',
      iconSize: 48,
    ),
  ];

  static const List<GemPackDef> gemPacks = <GemPackDef>[
    GemPackDef(id: 'am_gems_50', gems: 50, priceLabel: 'Rs 79', iconSize: 28),
    GemPackDef(
      id: 'am_gems_150',
      gems: 150,
      priceLabel: 'Rs 199',
      badge: 'BEST VALUE',
      iconSize: 34,
    ),
    GemPackDef(
      id: 'am_gems_400',
      gems: 400,
      priceLabel: 'Rs 449',
      iconSize: 40,
    ),
    GemPackDef(
      id: 'am_gems_1000',
      gems: 1000,
      priceLabel: 'Rs 899',
      badge: 'JACKPOT',
      iconSize: 46,
    ),
  ];

  static const List<KeyPackDef> keyPacks = <KeyPackDef>[
    KeyPackDef(id: 'am_keys_3', keys: 3, gemCost: 25),
    KeyPackDef(id: 'am_keys_6', keys: 6, gemCost: 45, badge: 'POPULAR'),
    KeyPackDef(id: 'am_keys_15', keys: 15, gemCost: 100, badge: 'BEST VALUE'),
  ];

  /// 8 Shop Arrow Themes + 5 Category-Exclusive Arrow Themes (90+★ in Cat 1–5),
  /// each tuned for strong visual contrast (>= 4.2:1) against the light grid.
  static const List<ArrowThemeDef> arrowThemes = <ArrowThemeDef>[
    ArrowThemeDef(
      id: 'classic_navy',
      name: 'Classic Navy',
      coinCost: 0,
      primaryColor: AppColors.inkNavy,
    ),
    ArrowThemeDef(
      id: 'ocean_blue',
      name: 'Ocean Blue',
      coinCost: 500,
      primaryColor: Color(0xFF0A5494),
    ),
    ArrowThemeDef(
      id: 'forest_green',
      name: 'Forest Green',
      coinCost: 900,
      primaryColor: Color(0xFF146134),
    ),
    ArrowThemeDef(
      id: 'sunset_orange',
      name: 'Sunset Orange',
      coinCost: 1400,
      primaryColor: Color(0xFFB3380A),
    ),
    ArrowThemeDef(
      id: 'neon_pink',
      name: 'Neon Pink',
      coinCost: 2000,
      primaryColor: Color(0xFFB80E50),
    ),
    ArrowThemeDef(
      id: 'royal_purple',
      name: 'Royal Purple',
      coinCost: 2800,
      primaryColor: Color(0xFF551C91),
    ),
    ArrowThemeDef(
      id: 'gold',
      name: 'Gold',
      coinCost: 3800,
      primaryColor: Color(0xFF8F5400),
      gradientColors: <Color>[
        Color(0xFFA66600),
        Color(0xFF703E00),
        Color(0xFF9C5D00),
      ],
    ),
    ArrowThemeDef(
      id: 'rainbow',
      name: 'Rainbow',
      coinCost: 5000,
      primaryColor: Color(0xFF551C91),
      gradientColors: <Color>[
        Color(0xFFC21840),
        Color(0xFFC25200),
        Color(0xFF126E3B),
        Color(0xFF0858A8),
        Color(0xFF5E1B96),
      ],
    ),
    // 5 Category-Exclusive Arrow Themes unlocked at 90+ stars in Categories 1..5
    ArrowThemeDef(
      id: 'world_1_emerald',
      name: 'Fruits Emerald',
      coinCost: 0,
      unlockCategoryIndex: 1,
      primaryColor: Color(0xFF0B693C),
      gradientColors: <Color>[Color(0xFF0F7A47), Color(0xFF074728)],
    ),
    ArrowThemeDef(
      id: 'world_2_lagoon',
      name: 'Animals Lagoon',
      coinCost: 0,
      unlockCategoryIndex: 2,
      primaryColor: Color(0xFF076173),
      gradientColors: <Color>[Color(0xFF09748A), Color(0xFF054252)],
    ),
    ArrowThemeDef(
      id: 'world_3_amethyst',
      name: 'Sea Amethyst',
      coinCost: 0,
      unlockCategoryIndex: 3,
      primaryColor: Color(0xFF5B21B6),
      gradientColors: <Color>[Color(0xFF6D28D9), Color(0xFF3E1485)],
    ),
    ArrowThemeDef(
      id: 'world_4_blaze',
      name: 'Bugs Blaze',
      coinCost: 0,
      unlockCategoryIndex: 4,
      primaryColor: Color(0xFFA81C1C),
      gradientColors: <Color>[Color(0xFFB91C1C), Color(0xFF9E4406)],
    ),
    ArrowThemeDef(
      id: 'world_5_gold',
      name: 'Nature Gold',
      coinCost: 0,
      unlockCategoryIndex: 5,
      primaryColor: Color(0xFF875200),
      gradientColors: <Color>[
        Color(0xFFA16300),
        Color(0xFF633900),
        Color(0xFF965A00),
      ],
    ),
    // Event exclusives: each granted for clearing all 10 shapes of its event.
    ArrowThemeDef(
      id: 'event_mocha',
      name: 'Mocha Swirl',
      coinCost: 0,
      eventOnly: true,
      eventName: 'Cozy Cafe',
      primaryColor: Color(0xFF6B3E26),
      gradientColors: <Color>[Color(0xFF8A5236), Color(0xFF5A2F1B)],
    ),
    ArrowThemeDef(
      id: 'event_cupid',
      name: 'Cupid Rose',
      coinCost: 0,
      eventOnly: true,
      eventName: 'Valentine Hearts',
      primaryColor: Color(0xFFC2185B),
      gradientColors: <Color>[Color(0xFFD81B60), Color(0xFF9C1450)],
    ),
    ArrowThemeDef(
      id: 'event_nebula',
      name: 'Nebula',
      coinCost: 0,
      eventOnly: true,
      eventName: 'Space Quest',
      primaryColor: Color(0xFF4527A0),
      gradientColors: <Color>[Color(0xFF5E35B1), Color(0xFF283593)],
    ),
    ArrowThemeDef(
      id: 'event_blossom',
      name: 'Blossom',
      coinCost: 0,
      eventOnly: true,
      eventName: 'Spring Bloom',
      primaryColor: Color(0xFFAD1457),
      gradientColors: <Color>[Color(0xFFC2185B), Color(0xFF7B1FA2)],
    ),
    ArrowThemeDef(
      id: 'event_harvest',
      name: 'Harvest',
      coinCost: 0,
      eventOnly: true,
      eventName: 'Farm Fresh',
      primaryColor: Color(0xFF2E7D32),
      gradientColors: <Color>[Color(0xFF388E3C), Color(0xFF8A6100)],
    ),
    ArrowThemeDef(
      id: 'event_disco',
      name: 'Disco Beat',
      coinCost: 0,
      eventOnly: true,
      eventName: 'Music Fest',
      primaryColor: Color(0xFF6A1B9A),
      gradientColors: <Color>[Color(0xFF8E24AA), Color(0xFFC2185B)],
    ),
    ArrowThemeDef(
      id: 'event_tropic',
      name: 'Tropic Wave',
      coinCost: 0,
      eventOnly: true,
      eventName: 'Summer Splash',
      primaryColor: Color(0xFF00796B),
      gradientColors: <Color>[Color(0xFF00897B), Color(0xFF0277BD)],
    ),
    ArrowThemeDef(
      id: 'event_champion',
      name: 'Champion Gold',
      coinCost: 0,
      eventOnly: true,
      eventName: 'Sports Week',
      primaryColor: Color(0xFF8D6E00),
      gradientColors: <Color>[Color(0xFFA67C00), Color(0xFF6D4C00)],
    ),
    ArrowThemeDef(
      id: 'event_crayon',
      name: 'Crayon Box',
      coinCost: 0,
      eventOnly: true,
      eventName: 'Back to School',
      primaryColor: Color(0xFF1565C0),
      gradientColors: <Color>[
        Color(0xFFC62828),
        Color(0xFF1565C0),
        Color(0xFF2E7D32),
      ],
    ),
    ArrowThemeDef(
      id: 'event_corsair',
      name: 'Corsair',
      coinCost: 0,
      eventOnly: true,
      eventName: 'Pirate Seas',
      primaryColor: Color(0xFF263238),
      gradientColors: <Color>[Color(0xFF37474F), Color(0xFF6D4C00)],
    ),
    ArrowThemeDef(
      id: 'event_spooky',
      name: 'Spooky Night',
      coinCost: 0,
      eventOnly: true,
      eventName: 'Halloween Night',
      primaryColor: Color(0xFF4A148C),
      gradientColors: <Color>[Color(0xFFBF4500), Color(0xFF4A148C)],
    ),
    ArrowThemeDef(
      id: 'event_campfire',
      name: 'Campfire',
      coinCost: 0,
      eventOnly: true,
      eventName: 'Camping Trip',
      primaryColor: Color(0xFFBF360C),
      gradientColors: <Color>[Color(0xFFD84315), Color(0xFF5D4037)],
    ),
    // Winter Wonderland exclusive.
    ArrowThemeDef(
      id: 'event_frosty',
      name: 'Frosty Ice',
      coinCost: 0,
      eventOnly: true,
      eventName: 'Winter Wonderland',
      primaryColor: Color(0xFF1F6FB8),
      gradientColors: <Color>[Color(0xFF2B8BD6), Color(0xFF3B4FC4)],
    ),
  ];

  static ArrowThemeDef? exclusiveThemeForCategory(int categoryIndex) {
    for (final t in arrowThemes) {
      if (t.unlockCategoryIndex == categoryIndex) return t;
    }
    return null;
  }

  static ArrowThemeDef? exclusiveThemeForWorld(int worldIndex) =>
      exclusiveThemeForCategory(worldIndex);

  static ArrowThemeDef themeById(String id) {
    for (final t in arrowThemes) {
      if (t.id == id) return t;
    }
    return arrowThemes.first;
  }
}
