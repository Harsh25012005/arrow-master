import 'package:flutter/material.dart';

/// Central sizing table anchored to a 390px-wide mobile reference viewport.
///
/// All icon and tactile-control dimensions scale gently via [scale] clamped to
/// `[0.9, 1.1]`, independent of device text-scaling / display-size settings so
/// chrome and icons stay sharp and never overflow on narrow (320px) screens.
abstract final class AppSizes {
  static const double referenceWidth = 390.0;
  static const double minScale = 0.90;
  static const double maxScale = 1.10;

  /// Gentle viewport width scale clamped between `0.9` and `1.1`.
  static double scale(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return (width / referenceWidth).clamp(minScale, maxScale);
  }

  /// Scaled dimension helper from a 390px base measurement.
  static double px(BuildContext context, double base390) =>
      base390 * scale(context);

  // Header / Navigation / Chrome
  static double headerHeight(BuildContext context) => px(context, 62.0);
  static double roundButton(BuildContext context) => px(context, 40.0);
  static double currencyIcon(BuildContext context) => px(context, 17.0);
  static double currencyNumberFont(BuildContext context) => px(context, 14.5);

  // Bottom Navigation Bar
  static double bottomNavTileHeight(BuildContext context) => px(context, 52.0);
  static double bottomNavTileWidth(BuildContext context) => px(context, 62.0);
  static double bottomNavIcon(BuildContext context) => px(context, 24.0);
  static double bottomNavLabelFont(BuildContext context) => px(context, 9.5);

  // Home Shortcuts (PRIZE / DAILY / ACHIEVEMENTS)
  static double homeTileSize(BuildContext context) => px(context, 56.0);
  static double homeTileArtworkWidth(BuildContext context) => px(context, 42.0);
  static double homeTileArtworkHeight(BuildContext context) => px(context, 34.0);

  // Game HUD & Controls
  static double gameHelperButton(BuildContext context) => px(context, 44.0);
  static double heart(BuildContext context, {int maxLives = 3}) =>
      px(context, maxLives >= 4 ? 20.0 : 22.0);
  static double keyBadgeIcon(BuildContext context) => px(context, 19.0);

  // Prize Chests / Shop / Profile
  static double chestTileArtworkW(BuildContext context) => px(context, 42.0);
  static double chestTileArtworkH(BuildContext context) => px(context, 34.0);
  static double statBadge(BuildContext context) => px(context, 36.0);
  static double statBadgeGlyph(BuildContext context) => px(context, 19.0);
  static double shopIconBox(BuildContext context) => px(context, 40.0);
  static double shopIconGlyph(BuildContext context, double rawSize) =>
      px(context, rawSize.clamp(22.0, 34.0));
}
