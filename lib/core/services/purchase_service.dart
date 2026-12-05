import 'package:flutter/material.dart';

import '../config/purchase_config.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/game_button.dart';
import '../widgets/ribbon_dialog.dart';
import 'in_app_purchase_service.dart';
import 'storage_service.dart';

/// Platform-agnostic Shop IAP abstraction so mock purchases (`PurchaseConfig`
/// / tests) and Google Play Billing (`InAppPurchaseService`) share one contract.
abstract class PurchaseService {
  static PurchaseService? _override;

  static PurchaseService get instance =>
      _override ??
      (PurchaseConfig.useMockPurchases
          ? MockPurchaseService.instance
          : InAppPurchaseService.instance);

  @visibleForTesting
  static void configure(PurchaseService? service) {
    _override = service;
  }

  /// Localized price strings keyed by Google Play product ID.
  ValueNotifier<Map<String, String>> get localizedPricesNotifier;

  String priceLabelFor(String productId, String fallback) =>
      localizedPricesNotifier.value[productId] ?? fallback;

  Future<void> initialize(StorageNotifier Function() storageReader) async {}

  Future<bool> purchaseProduct({
    required BuildContext context,
    required String productId,
    required String title,
    required String priceLabel,
    required String rewardSummary,
  });

  Future<bool> restorePurchases(BuildContext context);
}

/// Interactive mock IAP confirmation dialog matching the tactile arcade aesthetic.
class MockPurchaseService extends PurchaseService {
  MockPurchaseService._();
  static final MockPurchaseService instance = MockPurchaseService._();

  @override
  final ValueNotifier<Map<String, String>> localizedPricesNotifier =
      ValueNotifier<Map<String, String>>(<String, String>{});

  @override
  Future<bool> restorePurchases(BuildContext context) async {
    if (!context.mounted) return false;
    await showRibbonDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => RibbonDialog(
        title: 'RESTORE PURCHASES',
        content: Text(
          'Your purchases on this device are already up to date.',
          textAlign: TextAlign.center,
          style: AppTextStyles.dialogBody,
        ),
        actions: GameButton(
          label: 'OK',
          width: 132,
          height: 44,
          variant: GameButtonVariant.purple,
          onPressed: () => Navigator.of(ctx).pop(),
        ),
      ),
    );
    return true;
  }

  @override
  Future<bool> purchaseProduct({
    required BuildContext context,
    required String productId,
    required String title,
    required String priceLabel,
    required String rewardSummary,
  }) async {
    final result = await showRibbonDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => RibbonDialog(
        title: 'CONFIRM PURCHASE',
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTextStyles.lilita(
                fontSize: 22,
                color: AppColors.purplePrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              rewardSummary,
              textAlign: TextAlign.center,
              style: AppTextStyles.dialogBody,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.lavenderSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.purpleBorder, width: 1.5),
              ),
              child: Text(
                'Test Store • $priceLabel',
                style: AppTextStyles.lilita(
                  fontSize: 13,
                  color: AppColors.purplePrimary,
                ),
              ),
            ),
          ],
        ),
        actions: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GameButton(
              label: 'BUY ($priceLabel)',
              width: 196,
              height: 44,
              variant: GameButtonVariant.green,
              onPressed: () => Navigator.of(ctx).pop(true),
            ),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () => Navigator.of(ctx).pop(false),
              child: Text('Cancel', style: AppTextStyles.textLink),
            ),
          ],
        ),
      ),
    );
    return result == true;
  }
}
