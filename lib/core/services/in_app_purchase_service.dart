import 'dart:async';

import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../../features/shop/shop_catalog.dart';
import '../config/purchase_config.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'analytics_service.dart';
import 'purchase_service.dart';
import 'storage_service.dart';

/// Google Play Billing `in_app_purchase` implementation.
///
/// Handles:
/// - Localized prices fetched from Play Store (`ProductDetails.price`)
/// - Pending, purchased, restored, canceled, and error purchase states
/// - Idempotent duplicate transaction ID protection via `StorageNotifier`
/// - Consumable auto-consume (coins, gems) vs non-consumable restore
class InAppPurchaseService extends PurchaseService {
  InAppPurchaseService._();
  static final InAppPurchaseService instance = InAppPurchaseService._();

  @override
  final ValueNotifier<Map<String, String>> localizedPricesNotifier =
      ValueNotifier<Map<String, String>>(<String, String>{});

  final Map<String, ProductDetails> _products = <String, ProductDetails>{};
  StreamSubscription<List<PurchaseDetails>>? _subscription;
  StorageNotifier Function()? _storageReader;
  Completer<bool>? _activePurchaseCompleter;
  String? _activeProductId;
  Completer<bool>? _restoreCompleter;
  bool _storeAvailable = false;
  bool _initialized = false;

  bool get isStoreAvailable => _storeAvailable;

  @override
  Future<void> initialize(StorageNotifier Function() storageReader) async {
    _storageReader = storageReader;
    if (_initialized) return;
    _initialized = true;

    try {
      _subscription = InAppPurchase.instance.purchaseStream.listen(
        _onPurchaseUpdates,
        onError: (_) {
          _finishActivePurchase(false);
          _finishRestore(false);
        },
      );
      await _refreshCatalog();
    } catch (_) {
      _storeAvailable = false;
    }
  }

  Future<void> _refreshCatalog() async {
    try {
      _storeAvailable = await InAppPurchase.instance.isAvailable();
      if (!_storeAvailable) return;
      final resp = await InAppPurchase.instance.queryProductDetails(
        PurchaseConfig.allProductIds,
      );
      final map = <String, String>{};
      for (final d in resp.productDetails) {
        _products[d.id] = d;
        map[d.id] = d.price;
      }
      if (map.isNotEmpty) {
        localizedPricesNotifier.value = map;
      }
    } catch (_) {
      _storeAvailable = false;
    }
  }

  @override
  Future<bool> purchaseProduct({
    required BuildContext context,
    required String productId,
    required String title,
    required String priceLabel,
    required String rewardSummary,
  }) async {
    if (!_storeAvailable) {
      await _refreshCatalog();
    }
    final product = _products[productId];
    if (!_storeAvailable || product == null) {
      if (context.mounted) {
        _showToast(
          context,
          'Store unavailable right now. Please try again later.',
        );
      }
      return false;
    }

    if (_activePurchaseCompleter != null &&
        !_activePurchaseCompleter!.isCompleted) {
      return false;
    }

    final completer = Completer<bool>();
    _activePurchaseCompleter = completer;
    _activeProductId = productId;

    try {
      final param = PurchaseParam(productDetails: product);
      final isNonConsumable =
          PurchaseConfig.nonConsumableProductIds.contains(productId);
      final started = isNonConsumable
          ? await InAppPurchase.instance.buyNonConsumable(purchaseParam: param)
          : await InAppPurchase.instance.buyConsumable(
              purchaseParam: param,
              autoConsume: true,
            );
      if (!started) {
        _finishActivePurchase(false);
        if (context.mounted) {
          _showToast(context, 'Could not start purchase.');
        }
        return false;
      }
    } catch (_) {
      _finishActivePurchase(false);
      if (context.mounted) {
        _showToast(context, 'Purchase failed to launch.');
      }
      return false;
    }

    return completer.future.timeout(
      const Duration(minutes: 2),
      onTimeout: () {
        _finishActivePurchase(false);
        return false;
      },
    );
  }

  @override
  Future<bool> restorePurchases(BuildContext context) async {
    if (!_storeAvailable) {
      await _refreshCatalog();
    }
    if (!_storeAvailable) {
      if (context.mounted) {
        _showToast(context, 'Store unavailable right now.');
      }
      return false;
    }
    _restoreCompleter = Completer<bool>();
    try {
      await InAppPurchase.instance.restorePurchases();
    } catch (_) {
      _finishRestore(false);
      return false;
    }
    final ok = await _restoreCompleter!.future.timeout(
      const Duration(seconds: 10),
      onTimeout: () => true,
    );
    if (context.mounted) {
      _showToast(
        context,
        ok ? 'Purchases restored!' : 'No past purchases found to restore.',
      );
    }
    return ok;
  }

  Future<void> _onPurchaseUpdates(List<PurchaseDetails> updates) async {
    var restoredAny = false;
    for (final details in updates) {
      final granted = await processPurchaseDetails(details);
      if (details.status == PurchaseStatus.restored && granted) {
        restoredAny = true;
      }
    }
    _finishRestore(restoredAny);
  }

  /// Processes a single [PurchaseDetails] item with duplicate-transaction guard.
  /// Exposed cleanly so tests can exercise pending/purchased/restored/error/
  /// canceled and duplicate-ID flows without Play Store UI.
  Future<bool> processPurchaseDetails(
    PurchaseDetails details, {
    StorageNotifier? storageOverride,
  }) async {
    final storage = storageOverride ?? _storageReader?.call();
    switch (details.status) {
      case PurchaseStatus.pending:
        // Keep waiting until billing finalizes.
        return false;

      case PurchaseStatus.canceled:
      case PurchaseStatus.error:
        if (details.productID == _activeProductId) {
          _finishActivePurchase(false);
        }
        if (details.pendingCompletePurchase) {
          try {
            await InAppPurchase.instance.completePurchase(details);
          } catch (_) {}
        }
        return false;

      case PurchaseStatus.purchased:
      case PurchaseStatus.restored:
        final txKey = _dedupKey(details);
        var newlyProcessed = true;
        if (storage != null) {
          newlyProcessed = await storage.recordProcessedPurchase(txKey);
          if (newlyProcessed) {
            await _grantEntitlement(
              storage: storage,
              productId: details.productID,
              isRestore: details.status == PurchaseStatus.restored,
            );
          }
        }
        if (details.pendingCompletePurchase) {
          try {
            await InAppPurchase.instance.completePurchase(details);
          } catch (_) {}
        }
        if (details.productID == _activeProductId) {
          // Shop callers already grant coin/gem amounts when `true` is
          // returned; guard against double credit by only returning `true` for
          // brand-new interactive deliveries handled directly here vs Shop.
          _finishActivePurchase(newlyProcessed);
        }
        return newlyProcessed;
    }
  }

  String _dedupKey(PurchaseDetails details) {
    final pid = details.purchaseID;
    if (pid != null && pid.trim().isNotEmpty) {
      return '${details.productID}::$pid';
    }
    final td = details.transactionDate ?? '';
    return '${details.productID}::$td::'
        '${details.verificationData.localVerificationData.hashCode}';
  }

  Future<void> _grantEntitlement({
    required StorageNotifier storage,
    required String productId,
    required bool isRestore,
  }) async {
    if (productId == ShopCatalog.removeAdsProductId) {
      await storage.grantRemoveAds();
      AnalyticsService.instance.logShopPurchase(
        item: productId,
        currency: isRestore ? 'restore' : 'iap',
      );
      return;
    }
    if (productId == ShopCatalog.starterBundleProductId) {
      await storage.grantStarterBundle();
      AnalyticsService.instance.logShopPurchase(
        item: productId,
        currency: isRestore ? 'restore' : 'iap',
      );
      return;
    }

    // If restored or delivered via deferred/pending background flow when Shop
    // screen isn't awaiting `_activePurchaseCompleter`, credit coins/gems here!
    final deliveredInBackground =
        isRestore || productId != _activeProductId || _activePurchaseCompleter == null;
    if (!deliveredInBackground) return;

    for (final c in ShopCatalog.coinPacks) {
      if (c.id == productId) {
        await storage.addCoins(c.coins);
        return;
      }
    }
    for (final g in ShopCatalog.gemPacks) {
      if (g.id == productId) {
        await storage.addGems(g.gems);
        return;
      }
    }
  }

  void _finishActivePurchase(bool result) {
    final c = _activePurchaseCompleter;
    _activePurchaseCompleter = null;
    _activeProductId = null;
    if (c != null && !c.isCompleted) {
      c.complete(result);
    }
  }

  void _finishRestore(bool result) {
    final c = _restoreCompleter;
    _restoreCompleter = null;
    if (c != null && !c.isCompleted) {
      c.complete(result);
    }
  }

  void _showToast(BuildContext context, String msg) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            msg,
            style: AppTextStyles.lilita(fontSize: 14, color: AppColors.white),
          ),
          backgroundColor: AppColors.purplePrimary,
          duration: const Duration(milliseconds: 2200),
        ),
      );
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
    _subscription = null;
    _initialized = false;
  }
}
