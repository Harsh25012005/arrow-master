import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/ad_service.dart';
import '../../core/services/analytics_service.dart';
import '../../core/services/audio_service.dart';
import '../../core/services/extras_store.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_sizes.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/bottom_nav_bar.dart';
import '../../core/widgets/coin_fly_overlay.dart';
import '../../core/widgets/game_artwork.dart';
import '../../core/widgets/game_button.dart';
import '../../core/widgets/ribbon_dialog.dart';
import '../../core/widgets/ribbon_painter.dart';
import '../../core/widgets/round_icon_button.dart';
import '../../core/widgets/screen_scaffold.dart';
import '../game/models/arrow_path_geometry.dart';
import '../../l10n/l10n_ext.dart';
import '../game/widgets/board_background.dart';
import 'cosmetics_catalog.dart';
import 'shop_catalog.dart';

enum ShopTab { themes, style, keys, extras }

/// In-game currency Shop: Arrow Themes with live snake previews, Key packs
/// (gems), Hint Packs (coins), and the Free Gift timer. No real-money items.
class ShopScreen extends ConsumerStatefulWidget {
  const ShopScreen({super.key, this.initialTab = ShopTab.themes});

  final ShopTab initialTab;

  @override
  ConsumerState<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends ConsumerState<ShopScreen> {
  final GlobalKey _coinKey = GlobalKey();
  final GlobalKey _gemKey = GlobalKey();
  final GlobalKey _keyIconKey = GlobalKey();

  late ShopTab _activeTab;
  Timer? _countdownTimer;
  String? _sparkleThemeId;

  /// Which watch-ad reward is currently playing (one at a time).
  AdPlacement? _watchingAd;

  @override
  void initState() {
    super.initState();
    _activeTab = widget.initialTab;
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _activeTab == ShopTab.extras) {
        setState(() {});
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AudioService.instance.playMusic(MusicTrack.menuTheme);
    });
  }

  @override
  void didUpdateWidget(covariant ShopScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      setState(() => _activeTab = widget.initialTab);
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _onNavTap(NavTab tab) {
    switch (tab) {
      case NavTab.shop:
        break;
      case NavTab.home:
        context.go('/home');
      case NavTab.worlds:
        context.go('/worlds');
      case NavTab.profile:
        context.go('/profile');
    }
  }

  Future<void> _showInsufficientDialog({required bool needsGems}) async {
    AudioService.instance.playSfx('arrow_blocked');
    HapticService.instance.medium();
    await showRibbonDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => RibbonDialog(
        title: needsGems ? 'NOT ENOUGH GEMS' : 'NOT ENOUGH COINS',
        topArtwork: needsGems
            ? const GemIcon(size: 56)
            : const CoinStackArtwork(size: 56),
        content: Text(
          needsGems
              ? 'Earn more gems from Daily Rewards, achievements and the Prize Machine!'
              : 'Earn more coins by clearing levels, Daily Rewards and the Free Gift!',
          textAlign: TextAlign.center,
          style: AppTextStyles.dialogBody,
        ),
        actions: GameButton(
          label: 'OK',
          width: 160,
          height: 44,
          variant: GameButtonVariant.green,
          onPressed: () => Navigator.of(ctx).pop(),
        ),
      ),
    );
  }

  Offset? _cardCenter(BuildContext cardCtx) {
    final box = cardCtx.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || !box.attached) return null;
    return box.localToGlobal(box.size.center(Offset.zero));
  }

  Future<void> _buyKeyPack(KeyPackDef pack, BuildContext cardCtx) async {
    final origin = _cardCenter(cardCtx);
    final storage = ref.read(storageProvider.notifier);
    final paid = await storage.spendGems(pack.gemCost);
    if (!paid) {
      if (mounted) await _showInsufficientDialog(needsGems: true);
      return;
    }
    await storage.addKeys(pack.keys);
    AnalyticsService.instance.logShopPurchase(item: pack.id, currency: 'gems');
    AudioService.instance.playKeyCollect();
    HapticService.instance.medium();
    if (!mounted) return;
    unawaited(
      launchKeyFlyAnimation(
        context: context,
        sourceGlobalPosition: origin,
        targetKey: _keyIconKey,
      ),
    );
  }

  Future<void> _onTapTheme(ArrowThemeDef theme) async {
    final progress = ref.read(storageProvider);
    final storage = ref.read(storageProvider.notifier);
    final isUnlocked = progress.hasThemeUnlocked(theme);

    if (isUnlocked) {
      if (progress.equippedTheme != theme.id) {
        HapticService.instance.light();
        AudioService.instance.playSfx('button_tap');
        await storage.equipTheme(theme.id);
      }
      return;
    }

    if (theme.eventOnly) {
      HapticService.instance.medium();
      AudioService.instance.playSfx('arrow_blocked');
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Clear all 10 ${theme.eventName ?? 'event'} shapes to unlock!',
              style: AppTextStyles.lilita(fontSize: 14, color: AppColors.white),
            ),
            backgroundColor: AppColors.purplePrimary,
            duration: const Duration(milliseconds: 1600),
          ),
        );
      return;
    }

    if (theme.isCategoryExclusive) {
      HapticService.instance.medium();
      AudioService.instance.playSfx('arrow_blocked');
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Earn ${theme.unlockStarsRequired} stars in Category ${theme.unlockCategoryIndex} to unlock!',
              style: AppTextStyles.lilita(fontSize: 14, color: AppColors.white),
            ),
            backgroundColor: AppColors.purplePrimary,
            duration: const Duration(milliseconds: 1600),
          ),
        );
      return;
    }

    final bought = await storage.purchaseTheme(theme.id, theme.coinCost);
    if (!bought) {
      if (mounted) await _showInsufficientDialog(needsGems: false);
      return;
    }

    AnalyticsService.instance.logShopPurchase(
      item: theme.id,
      currency: 'coins',
    );
    HapticService.instance.medium();
    AudioService.instance.playSfx('reward_claimed');
    if (mounted) {
      setState(() => _sparkleThemeId = theme.id);
      Timer(const Duration(milliseconds: 700), () {
        if (mounted && _sparkleThemeId == theme.id) {
          setState(() => _sparkleThemeId = null);
        }
      });
    }
  }

  Future<void> _buyBooster(BoosterDef b) async {
    final storage = ref.read(storageProvider.notifier);
    final paid = await storage.spendCoins(b.coinCost);
    if (!paid) {
      if (mounted) await _showInsufficientDialog(needsGems: false);
      return;
    }
    await ref.read(extrasProvider.notifier).addBooster(b.kind, 1);
    AnalyticsService.instance.logShopPurchase(
      item: 'booster_${b.kind.name}',
      currency: 'coins',
    );
    AudioService.instance.playSfx('reward_claimed');
    HapticService.instance.medium();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            '+1 ${b.name}!',
            style: AppTextStyles.lilita(fontSize: 15, color: AppColors.white),
          ),
          backgroundColor: AppColors.purplePrimary,
          duration: const Duration(milliseconds: 1200),
        ),
      );
  }

  /// Unlocks (coins or stars) and/or equips a trail or board background.
  Future<void> _onTapCosmetic({
    required String id,
    required String name,
    required bool owned,
    required bool equipped,
    required int coinCost,
    required int starsRequired,
    required bool isTrail,
  }) async {
    final extras = ref.read(extrasProvider.notifier);
    Future<void> equip() =>
        isTrail ? extras.equipTrail(id) : extras.equipBoard(id);
    Future<void> unlock() =>
        isTrail ? extras.unlockTrail(id) : extras.unlockBoard(id);

    if (equipped) return;
    if (owned) {
      HapticService.instance.light();
      AudioService.instance.playSfx('button_tap');
      await equip();
      return;
    }
    if (starsRequired > 0) {
      final stars = ref.read(storageProvider).allModeStars;
      if (stars < starsRequired) {
        AudioService.instance.playSfx('arrow_blocked');
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(
                'Earn $starsRequired stars to unlock $name (you have $stars).',
                style: AppTextStyles.lilita(
                  fontSize: 14,
                  color: AppColors.white,
                ),
              ),
              backgroundColor: AppColors.purplePrimary,
              duration: const Duration(milliseconds: 1700),
            ),
          );
        return;
      }
    } else {
      final paid = await ref
          .read(storageProvider.notifier)
          .spendCoins(coinCost);
      if (!paid) {
        if (mounted) await _showInsufficientDialog(needsGems: false);
        return;
      }
    }
    await unlock();
    await equip();
    AnalyticsService.instance.logShopPurchase(
      item: '${isTrail ? 'trail' : 'board'}_$id',
      currency: starsRequired > 0 ? 'stars' : 'coins',
    );
    AudioService.instance.playSfx('reward_claimed');
    HapticService.instance.medium();
  }

  Widget _buildStyleTab() {
    final extras = ref.watch(extrasProvider);
    final stars = ref.watch(storageProvider.select((s) => s.allModeStars));

    Widget header(String title) => Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: AppTextStyles.lilita(
              fontSize: 14,
              color: AppColors.purpleDeep,
            ),
          ),
        ),
        const Icon(
          Icons.star_rounded,
          size: 16,
          color: AppColors.goldKeyBottom,
        ),
        const SizedBox(width: 2),
        Text(
          '$stars',
          style: AppTextStyles.lilita(
            fontSize: 13,
            color: AppColors.purpleDeep,
          ),
        ),
      ],
    );

    const grid = SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 0.95,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header('ARROW TRAILS'),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: CosmeticsCatalog.trails.length,
          gridDelegate: grid,
          itemBuilder: (context, i) {
            final t = CosmeticsCatalog.trails[i];
            final owned = extras.ownedTrails.contains(t.id);
            final equipped = extras.equippedTrail == t.id;
            return _CosmeticCard(
              key: ValueKey('trail_${t.id}'),
              name: t.name,
              preview: CustomPaint(painter: _TrailPreviewPainter(t)),
              owned: owned,
              equipped: equipped,
              coinCost: t.coinCost,
              starsRequired: t.starsRequired,
              onTap: () => _onTapCosmetic(
                id: t.id,
                name: t.name,
                owned: owned,
                equipped: equipped,
                coinCost: t.coinCost,
                starsRequired: t.starsRequired,
                isTrail: true,
              ),
            );
          },
        ),
        const SizedBox(height: 16),
        header('BOARD BACKGROUNDS'),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: CosmeticsCatalog.boards.length,
          gridDelegate: grid,
          itemBuilder: (context, i) {
            final b = CosmeticsCatalog.boards[i];
            final owned = extras.ownedBoards.contains(b.id);
            final equipped = extras.equippedBoard == b.id;
            return _CosmeticCard(
              key: ValueKey('board_${b.id}'),
              name: b.name,
              preview: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: BoardBackground(
                  def: b,
                  child: CustomPaint(
                    painter: _TrailPreviewPainter(
                      CosmeticsCatalog.trails.first,
                    ),
                  ),
                ),
              ),
              owned: owned,
              equipped: equipped,
              coinCost: b.coinCost,
              starsRequired: b.starsRequired,
              onTap: () => _onTapCosmetic(
                id: b.id,
                name: b.name,
                owned: owned,
                equipped: equipped,
                coinCost: b.coinCost,
                starsRequired: b.starsRequired,
                isTrail: false,
              ),
            );
          },
        ),
      ],
    );
  }

  Future<void> _buyHintPack() async {
    final storage = ref.read(storageProvider.notifier);
    final paid = await storage.spendCoins(ShopCatalog.hintPackCoinCost);
    if (!paid) {
      if (mounted) await _showInsufficientDialog(needsGems: false);
      return;
    }
    await storage.addBonusHints(ShopCatalog.hintPackCount);
    AudioService.instance.playSfx('reward_claimed');
    HapticService.instance.medium();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            '+${ShopCatalog.hintPackCount} Hints added!',
            style: AppTextStyles.lilita(fontSize: 15, color: AppColors.white),
          ),
          backgroundColor: AppColors.purplePrimary,
          duration: const Duration(milliseconds: 1400),
        ),
      );
  }

  /// Shows a rewarded ad for [placement] and grants its Shop reward
  /// (coins, a key, or gems) only when the ad reports a completed reward.
  Future<void> _watchAdForReward(
    AdPlacement placement,
    BuildContext cardCtx,
  ) async {
    if (_watchingAd != null) return;
    final origin = _cardCenter(cardCtx);
    final progress = ref.read(storageProvider);
    final available = switch (placement) {
      AdPlacement.shopFreeKey => progress.canClaimAdKey(),
      AdPlacement.shopFreeGems => progress.canClaimAdGems(),
      _ => progress.canClaimFreeGift(),
    };
    if (!available) return;

    HapticService.instance.light();
    AudioService.instance.playSfx('button_tap');
    setState(() => _watchingAd = placement);
    final adRes = await AdService.instance.showRewardedAd(
      context,
      placement: placement,
      bypassWhenRemoveAds: false,
    );
    if (!mounted) return;
    if (adRes != AdShowStatus.rewarded) {
      setState(() => _watchingAd = null);
      if (adRes == AdShowStatus.notReady) {
        AdService.showNotReadyToast(context, context.l10n.adNotReadyToast);
      }
      return;
    }

    final storage = ref.read(storageProvider.notifier);
    switch (placement) {
      case AdPlacement.shopFreeKey:
        await storage.claimAdKey(
          ShopCatalog.adKeyAmount,
          ShopCatalog.adKeyCooldown,
        );
      case AdPlacement.shopFreeGems:
        await storage.claimAdGems(
          ShopCatalog.adGemsAmount,
          ShopCatalog.adGemsCooldown,
        );
      default:
        await storage.claimFreeGift(
          ShopCatalog.freeGiftCoins,
          ShopCatalog.freeGiftCooldown,
        );
    }
    if (!mounted) return;
    setState(() => _watchingAd = null);
    AnalyticsService.instance.logShopPurchase(
      item: placement.name,
      currency: 'rewarded_ad',
    );
    if (placement == AdPlacement.shopFreeKey) {
      AudioService.instance.playKeyCollect();
    } else {
      AudioService.instance.playSfx('reward_claimed');
    }
    HapticService.instance.medium();

    unawaited(switch (placement) {
      AdPlacement.shopFreeKey => launchKeyFlyAnimation(
        context: context,
        sourceGlobalPosition: origin,
        targetKey: _keyIconKey,
      ),
      AdPlacement.shopFreeGems => launchGemFlyAnimation(
        context: context,
        sourceGlobalPosition: origin,
        targetKey: _gemKey,
        gemCount: 5,
      ),
      _ => launchCoinFlyAnimation(
        context: context,
        sourceGlobalPosition: origin,
        targetKey: _coinKey,
        coinCount: 5,
      ),
    });
  }

  @override
  Widget build(BuildContext context) {
    return ScreenScaffold(
      coinIconKey: _coinKey,
      gemIconKey: _gemKey,
      keyIconKey: _keyIconKey,
      leftButton: RoundIconButton(
        type: RoundIconButtonType.back,
        onPressed: () => context.go('/home'),
      ),
      bottomNavigationBar: BottomNavBar(
        activeTab: NavTab.shop,
        onTabSelected: _onNavTap,
      ),
      body: Column(
        children: [
          const SizedBox(height: 4),
          CyanTicketBanner(
            width: 190,
            height: 40,
            child: OutlinedArcadeText(
              context.l10n.shopTitle,
              style: AppTextStyles.bannerCyanLight,
              strokeColor: AppColors.cyanBannerBorder,
              strokeWidth: 3.0,
              shadowColor: AppColors.cyanBannerBorder,
              shadowOffset: const Offset(0, 1.5),
            ),
          ),
          const SizedBox(height: 12),
          _ShopSegmentedBar(
            active: _activeTab,
            onSelected: (tab) {
              HapticService.instance.selection();
              AudioService.instance.playSfx('button_tap');
              setState(() => _activeTab = tab);
            },
          ),
          const SizedBox(height: 12),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 18),
              child: switch (_activeTab) {
                ShopTab.themes => _buildThemesTab(),
                ShopTab.style => _buildStyleTab(),
                ShopTab.keys => _buildKeysTab(),
                ShopTab.extras => _buildExtrasTab(),
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKeysTab() {
    return Column(
      children: ShopCatalog.keyPacks.map((pack) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Builder(
            builder: (cardCtx) => _PackRowCard(
              badge: pack.badge,
              artwork: Stack(
                alignment: Alignment.center,
                children: [
                  KeyIcon(size: AppSizes.shopIconGlyph(context, 34)),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.purpleDeep,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppColors.white, width: 1.5),
                      ),
                      child: Text(
                        'x${pack.keys}',
                        style: AppTextStyles.lilita(
                          fontSize: 10,
                          color: AppColors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              title: '${pack.keys} KEYS',
              subtitle: 'Open Prize Machine chests',
              buttonLabel: '${pack.gemCost} GEMS',
              onPressed: () => _buyKeyPack(pack, cardCtx),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildThemesTab() {
    final progress = ref.watch(storageProvider);
    final equipped = progress.equippedTheme;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: ShopCatalog.arrowThemes.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.84,
      ),
      itemBuilder: (context, index) {
        final theme = ShopCatalog.arrowThemes[index];
        final isOwned = progress.hasThemeUnlocked(theme);
        final isEquipped = equipped == theme.id;
        final sparkling = _sparkleThemeId == theme.id;

        return _ArrowThemeCard(
          theme: theme,
          isOwned: isOwned,
          isEquipped: isEquipped,
          sparkling: sparkling,
          onTap: () => _onTapTheme(theme),
        );
      },
    );
  }

  static String _hms(Duration d) =>
      '${d.inHours.toString().padLeft(2, '0')}:'
      '${(d.inMinutes % 60).toString().padLeft(2, '0')}:'
      '${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  Widget _adRewardRow({
    required AdPlacement placement,
    required Widget artwork,
    required String title,
    required String readySubtitle,
    required bool ready,
    required Duration remaining,
  }) {
    final l10n = context.l10n;
    final watchingThis = _watchingAd == placement;
    return Builder(
      builder: (cardCtx) => _PackRowCard(
        badge: ready ? 'FREE' : null,
        artwork: artwork,
        title: title,
        subtitle: ready ? readySubtitle : 'Next in ${_hms(remaining)}',
        buttonLabel: watchingThis
            ? 'AD...'
            : (ready ? l10n.dailyRewardsClaim : _hms(remaining)),
        buttonVariant: ready
            ? GameButtonVariant.adPink
            : GameButtonVariant.purple,
        enabled: ready && _watchingAd == null,
        onPressed: () => _watchAdForReward(placement, cardCtx),
      ),
    );
  }

  Widget _buildExtrasTab() {
    final bonusHints = ref.watch(storageProvider.select((s) => s.bonusHints));
    final progress = ref.watch(storageProvider);
    final l10n = context.l10n;
    final glyph = AppSizes.shopIconGlyph(context, 30);

    final extras = ref.watch(extrasProvider);
    return Column(
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            'BOOSTERS',
            style: AppTextStyles.lilita(
              fontSize: 14,
              color: AppColors.purpleDeep,
            ),
          ),
        ),
        const SizedBox(height: 8),
        for (final b in CosmeticsCatalog.boosters) ...[
          _PackRowCard(
            artwork: Icon(b.icon, size: glyph, color: AppColors.purplePrimary),
            title: b.name.toUpperCase(),
            subtitle: '${b.description}\nOwned: ${extras.boosterCount(b.kind)}',
            buttonLabel: '${b.coinCost} ${l10n.shopTabCoins}',
            onPressed: () => _buyBooster(b),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 4),
        _PackRowCard(
          artwork: Icon(
            Icons.lightbulb_rounded,
            size: glyph,
            color: AppColors.goldKeyBottom,
          ),
          title: l10n.shopHintPack(ShopCatalog.hintPackCount),
          subtitle: 'Owned hints: $bonusHints',
          buttonLabel: '${ShopCatalog.hintPackCoinCost} ${l10n.shopTabCoins}',
          onPressed: _buyHintPack,
        ),
        const SizedBox(height: 14),
        Align(
          alignment: Alignment.centerLeft,
          child: Row(
            children: [
              const Icon(
                Icons.ondemand_video_rounded,
                size: 18,
                color: AppColors.pinkHintBtn,
              ),
              const SizedBox(width: 6),
              Text(
                'WATCH AD, GET REWARDS',
                style: AppTextStyles.lilita(
                  fontSize: 14,
                  color: AppColors.purpleDeep,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _adRewardRow(
          placement: AdPlacement.shopFreeGift,
          artwork: CoinStackArtwork(size: AppSizes.shopIconGlyph(context, 34)),
          title: l10n.shopFreeGift(ShopCatalog.freeGiftCoins),
          readySubtitle: 'Watch a quick ad for coins',
          ready: progress.canClaimFreeGift(),
          remaining: progress.freeGiftRemaining(),
        ),
        const SizedBox(height: 10),
        _adRewardRow(
          placement: AdPlacement.shopFreeKey,
          artwork: KeyIcon(size: AppSizes.shopIconGlyph(context, 32)),
          title: '+${ShopCatalog.adKeyAmount} KEY',
          readySubtitle: 'Watch a quick ad for a golden key',
          ready: progress.canClaimAdKey(),
          remaining: progress.adKeyRemaining(),
        ),
        const SizedBox(height: 10),
        _adRewardRow(
          placement: AdPlacement.shopFreeGems,
          artwork: GemIcon(size: AppSizes.shopIconGlyph(context, 30)),
          title: '+${ShopCatalog.adGemsAmount} GEMS',
          readySubtitle: 'Watch a quick ad for gems',
          ready: progress.canClaimAdGems(),
          remaining: progress.adGemsRemaining(),
        ),
      ],
    );
  }
}

class _ShopSegmentedBar extends StatelessWidget {
  const _ShopSegmentedBar({required this.active, required this.onSelected});

  final ShopTab active;
  final ValueChanged<ShopTab> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final items = <({ShopTab tab, String label})>[
      (tab: ShopTab.themes, label: l10n.shopTabThemes),
      (tab: ShopTab.style, label: 'STYLE'),
      (tab: ShopTab.keys, label: l10n.shopTabKeys),
      (tab: ShopTab.extras, label: l10n.shopTabExtras),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.lavenderSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.purpleBorder, width: 1.5),
      ),
      child: Row(
        children: items.map((item) {
          final isSel = item.tab == active;
          return Expanded(
            child: GestureDetector(
              onTap: () => onSelected(item.tab),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
                decoration: BoxDecoration(
                  color: isSel ? AppColors.purplePrimary : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    item.label,
                    style: AppTextStyles.lilita(
                      fontSize: 12,
                      color: isSel ? AppColors.white : AppColors.purpleInk,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _PackRowCard extends StatelessWidget {
  const _PackRowCard({
    required this.artwork,
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.onPressed,
    this.badge,
    this.buttonVariant = GameButtonVariant.green,
    this.enabled = true,
  });

  final Widget artwork;
  final String title;
  final String subtitle;
  final String buttonLabel;
  final VoidCallback onPressed;
  final String? badge;
  final GameButtonVariant buttonVariant;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final iconBox = AppSizes.shopIconBox(context);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          decoration: BoxDecoration(
            color: AppColors.purplePrimary,
            borderRadius: BorderRadius.circular(18),
          ),
          padding: const EdgeInsets.only(bottom: 4),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Stack(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.purpleBorder, width: 2),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: iconBox + 6,
                        height: iconBox + 4,
                        child: Center(child: artwork),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: AppTextStyles.lilita(
                                fontSize: 16.5,
                                color: AppColors.purpleDeep,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              subtitle,
                              style: AppTextStyles.dialogBody.copyWith(
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      GameButton(
                        label: buttonLabel,
                        width: 96,
                        height: 38,
                        fontSize: 13,
                        variant: buttonVariant,
                        enabled: enabled,
                        onPressed: enabled ? onPressed : null,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (badge != null)
          Positioned(
            top: -8,
            right: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.pinkHintBtn,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.white, width: 1.5),
              ),
              child: Text(
                badge!,
                style: AppTextStyles.lilita(
                  fontSize: 10,
                  color: AppColors.white,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ArrowThemeCard extends StatelessWidget {
  const _ArrowThemeCard({
    required this.theme,
    required this.isOwned,
    required this.isEquipped,
    required this.sparkling,
    required this.onTap,
  });

  final ArrowThemeDef theme;
  final bool isOwned;
  final bool isEquipped;
  final bool sparkling;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final btnLabel = isEquipped
        ? 'EQUIPPED'
        : (isOwned
              ? 'EQUIP'
              : (theme.eventOnly
                    ? 'EVENT'
                    : theme.isCategoryExclusive
                    ? 'Cat ${theme.unlockCategoryIndex} • ${theme.unlockStarsRequired}★'
                    : '${theme.coinCost} COINS'));
    final btnVariant = isEquipped
        ? GameButtonVariant.purple
        : (isOwned
              ? GameButtonVariant.pink
              : (theme.isWorldExclusive
                    ? GameButtonVariant.purple
                    : GameButtonVariant.green));

    return AnimatedScale(
      scale: sparkling ? 1.04 : 1.0,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutBack,
      child: Container(
        decoration: BoxDecoration(
          color: isEquipped ? AppColors.purpleDeep : AppColors.purplePrimary,
          borderRadius: BorderRadius.circular(18),
        ),
        padding: const EdgeInsets.only(bottom: 4),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isEquipped
                  ? AppColors.limePrimary
                  : AppColors.purpleBorder,
              width: isEquipped ? 2.5 : 2,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      theme.name,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.lilita(
                        fontSize: 14,
                        color: AppColors.purpleDeep,
                      ),
                    ),
                  ),
                  if (isEquipped)
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 18,
                      color: AppColors.limePrimary,
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: CustomPaint(
                    painter: ThemeSnakePreviewPainter(theme: theme),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              GameButton(
                label: btnLabel,
                width: double.infinity,
                height: 36,
                fontSize: 12,
                variant: btnVariant,
                onPressed: onTap,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Reusable mini dot-grid snake preview painter shared by Shop Theme Cards and
/// the Profile Equipped Theme card.
class ThemeSnakePreviewPainter extends CustomPainter {
  const ThemeSnakePreviewPainter({required this.theme});

  final ArrowThemeDef theme;

  @override
  void paint(Canvas canvas, Size size) {
    final dotPaint = Paint()..color = AppColors.gridDot;
    const cols = 5;
    const rows = 3;
    final dx = size.width / (cols + 1);
    final dy = size.height / (rows + 1);
    for (var y = 1; y <= rows; y++) {
      for (var x = 1; x <= cols; x++) {
        canvas.drawCircle(Offset(x * dx, y * dy), 1.6, dotPaint);
      }
    }

    final pts = <Offset>[
      Offset(1.4 * dx, 2.4 * dy),
      Offset(2.5 * dx, 2.4 * dy),
      Offset(2.5 * dx, 1.3 * dy),
      Offset(4.5 * dx, 1.3 * dy),
    ];
    final cellSize = math.min(dx, dy) * 1.1;
    final shader = theme.gradientColors != null
        ? LinearGradient(
            colors: theme.gradientColors!,
          ).createShader(Rect.fromLTWH(dx, dy * 0.8, 3.8 * dx, 2.0 * dy))
        : null;

    final shaft = ArrowPathGeometry.buildRoundedPolyline(pts, cellSize * 0.24);
    canvas.drawPath(
      shaft,
      Paint()
        ..color = theme.primaryColor
        ..shader = shader
        ..style = PaintingStyle.stroke
        ..strokeWidth = (cellSize * 0.16).clamp(3.0, 6.0)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    final tri = ArrowPathGeometry.buildTriangleHead(
      headCenter: pts.last,
      angleRadians: 0.0,
      cellSize: cellSize,
    );
    canvas.drawPath(
      tri,
      Paint()
        ..color = theme.primaryColor
        ..shader = shader
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant ThemeSnakePreviewPainter oldDelegate) =>
      oldDelegate.theme.id != theme.id;
}

class _CosmeticCard extends StatelessWidget {
  const _CosmeticCard({
    super.key,
    required this.name,
    required this.preview,
    required this.owned,
    required this.equipped,
    required this.coinCost,
    required this.starsRequired,
    required this.onTap,
  });

  final String name;
  final Widget preview;
  final bool owned;
  final bool equipped;
  final int coinCost;
  final int starsRequired;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = equipped
        ? 'EQUIPPED'
        : (owned
              ? 'EQUIP'
              : (starsRequired > 0 ? '★ $starsRequired' : '$coinCost COINS'));
    final variant = equipped
        ? GameButtonVariant.purple
        : (owned ? GameButtonVariant.green : GameButtonVariant.pink);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: equipped ? AppColors.limePrimary : AppColors.purpleBorder,
          borderRadius: BorderRadius.circular(18),
        ),
        padding: const EdgeInsets.only(bottom: 3),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: equipped ? AppColors.limePrimary : AppColors.purpleBorder,
              width: 2,
            ),
          ),
          child: Column(
            children: [
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.softSurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: preview,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.lilita(
                  fontSize: 13.5,
                  color: AppColors.purpleDeep,
                ),
              ),
              const SizedBox(height: 4),
              IgnorePointer(
                child: GameButton(
                  label: label,
                  width: 120,
                  height: 32,
                  fontSize: 12,
                  variant: variant,
                  onPressed: () {},
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Static preview of an escaping arrow with its trail.
class _TrailPreviewPainter extends CustomPainter {
  const _TrailPreviewPainter(this.trail);

  final TrailDef trail;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    final head = Offset(size.width * 0.82, y);
    final tail = Offset(size.width * 0.50, y);
    final stroke = math.max(4.0, size.height * 0.08);

    // Trail behind the arrow tail.
    final start = size.width * 0.10;
    const n = 7;
    for (var i = 0; i < n; i++) {
      final k = (i + 1) / n;
      final x = start + (tail.dx - start) * i / (n - 1);
      final wobble = math.sin(i * 1.9) * size.height * 0.08;
      final c = Offset(x, y + wobble);
      final color = trail.colors[i % trail.colors.length];
      switch (trail.style) {
        case TrailStyle.none:
          break;
        case TrailStyle.rainbow:
        case TrailStyle.comet:
          final x2 = start + (tail.dx - start) * (i + 1) / n;
          canvas.drawLine(
            Offset(start + (tail.dx - start) * i / n, y),
            Offset(x2, y),
            Paint()
              ..color =
                  (trail.style == TrailStyle.comet
                          ? Color.lerp(
                              trail.colors.last,
                              trail.colors.first,
                              k,
                            )!
                          : color)
                      .withValues(alpha: 0.2 + 0.7 * k)
              ..strokeWidth = trail.style == TrailStyle.comet
                  ? stroke * (0.6 + 1.2 * k)
                  : stroke * 1.4
              ..strokeCap = StrokeCap.round,
          );
        case TrailStyle.sparkle:
          final r = stroke * (0.5 + 0.8 * k);
          final p = Path();
          for (var s = 0; s < 8; s++) {
            final rad = s.isEven ? r : r * 0.35;
            final a = -math.pi / 2 + s * math.pi / 4;
            final pt = c + Offset(math.cos(a) * rad, math.sin(a) * rad);
            s == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
          }
          canvas.drawPath(
            p..close(),
            Paint()..color = color.withValues(alpha: 0.3 + 0.7 * k),
          );
        case TrailStyle.bubbles:
          canvas.drawCircle(
            c,
            stroke * (0.4 + 0.6 * k),
            Paint()
              ..color = color.withValues(alpha: 0.3 + 0.7 * k)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.6,
          );
        case TrailStyle.hearts:
          final r = stroke * (0.4 + 0.6 * k);
          final h = Path()
            ..moveTo(c.dx, c.dy + r * 0.8)
            ..cubicTo(
              c.dx - r * 1.4,
              c.dy - r * 0.2,
              c.dx - r * 0.5,
              c.dy - r * 1.2,
              c.dx,
              c.dy - r * 0.4,
            )
            ..cubicTo(
              c.dx + r * 0.5,
              c.dy - r * 1.2,
              c.dx + r * 1.4,
              c.dy - r * 0.2,
              c.dx,
              c.dy + r * 0.8,
            )
            ..close();
          canvas.drawPath(
            h,
            Paint()..color = color.withValues(alpha: 0.3 + 0.7 * k),
          );
      }
    }

    // The arrow itself.
    canvas.drawLine(
      tail,
      head - Offset(stroke * 0.6, 0),
      Paint()
        ..color = AppColors.inkNavy
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );
    final tri = ArrowPathGeometry.buildTriangleHead(
      headCenter: head,
      angleRadians: 0,
      cellSize: stroke * 7,
    );
    canvas.drawPath(tri, Paint()..color = AppColors.inkNavy);
  }

  @override
  bool shouldRepaint(covariant _TrailPreviewPainter old) =>
      old.trail.id != trail.id;
}
