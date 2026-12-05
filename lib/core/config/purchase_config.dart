/// Central toggle & Play Billing SKU reference for Shop in-app purchases.
///
/// Keep [useMockPurchases] as `true` until you register the product IDs below
/// in Google Play Console and upload a signed closed-testing track build.
abstract final class PurchaseConfig {
  /// Switch to `false` to route Shop purchases through [InAppPurchaseService].
  static const bool useMockPurchases = true;

  /// All Google Play Store SKU IDs supported by Arrow Master.
  static const Set<String> allProductIds = <String>{
    'am_remove_ads',
    'am_starter_bundle',
    'am_coins_1000',
    'am_coins_3000',
    'am_coins_8000',
    'am_coins_20000',
    'am_gems_50',
    'am_gems_150',
    'am_gems_400',
    'am_gems_1000',
  };

  /// Non-consumable / one-time products checked during "Restore Purchases".
  static const Set<String> nonConsumableProductIds = <String>{
    'am_remove_ads',
    'am_starter_bundle',
  };
}
