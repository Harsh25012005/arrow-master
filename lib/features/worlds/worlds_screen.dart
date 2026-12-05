import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/audio_service.dart';
import '../../core/services/extras_store.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_animations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/bottom_nav_bar.dart';
import '../../core/widgets/coin_fly_overlay.dart';
import '../../core/widgets/game_artwork.dart';
import '../../core/widgets/game_button.dart';
import '../../core/widgets/level_tile.dart';
import '../../core/widgets/ribbon_painter.dart';
import '../../core/widgets/round_icon_button.dart';
import '../../core/widgets/screen_scaffold.dart';
import '../../l10n/l10n_ext.dart';
import '../achievements/achievements_models.dart';
import '../dialogs/simple_reward_dialog.dart';
import '../event/event_screen.dart';
import '../game/data/event_catalog.dart';
import '../game/data/world_catalog.dart';
import '../game/models/arrow_puzzle_models.dart';
import '../game/models/level_display_info.dart';
import '../shop/shop_catalog.dart';

/// Shape Cards browser (26 Categories x 10 Shapes x 4 Stages):
/// - Featured CONTINUE card pointing to the next unfinished shape stage
/// - 26 lazy-built Category cards with a 2x2 shape preview, shape progress,
///   and the 50% unlock rule
/// - Hero expansion into 2-column shape cards (tinted silhouette -> full color
///   when all 4 stages are cleared) and a bottom 4-stage picker.
/// No level numbers are shown anywhere in this mode: shapes and stages only.
class WorldsScreen extends ConsumerStatefulWidget {
  const WorldsScreen({super.key});

  @override
  ConsumerState<WorldsScreen> createState() => _WorldsScreenState();
}

class _WorldsScreenState extends ConsumerState<WorldsScreen> {
  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<double> _scrollOffset = ValueNotifier<double>(0.0);

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      _scrollOffset.value = _scrollController.hasClients
          ? _scrollController.offset
          : 0.0;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AudioService.instance.playMusic(MusicTrack.menuTheme);
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _scrollOffset.dispose();
    super.dispose();
  }

  void _onNavTap(NavTab tab) {
    switch (tab) {
      case NavTab.worlds:
        break;
      case NavTab.home:
        context.go('/home');
      case NavTab.shop:
        context.go('/shop');
      case NavTab.profile:
        context.go('/profile');
    }
  }

  void _openCategoryDetail(CategoryDef category, bool isUnlocked) {
    if (!isUnlocked) {
      HapticService.instance.medium();
      AudioService.instance.playSfx('arrow_blocked');
      final prev = CategoryCatalog.categoryForIndex(category.index - 1);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Clear ${prev.levelsNeededToUnlockNext} stages in ${prev.name} to unlock ${category.name}!',
              style: AppTextStyles.lilita(
                fontSize: 13.5,
                color: AppColors.white,
              ),
            ),
            backgroundColor: AppColors.purplePrimary,
            duration: const Duration(milliseconds: 1600),
          ),
        );
      return;
    }
    HapticService.instance.light();
    AudioService.instance.playSfx('button_tap');
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: AppAnimations.simplified(
          context,
          const Duration(milliseconds: 360),
          reduced: const Duration(milliseconds: 200),
        ),
        reverseTransitionDuration: AppAnimations.simplified(
          context,
          const Duration(milliseconds: 280),
          reduced: const Duration(milliseconds: 160),
        ),
        pageBuilder: (ctx, animation, secondaryAnimation) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.06),
                end: Offset.zero,
              ).animate(curved),
              child: _ExpandedCategoryOverlay(category: category),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(storageProvider);
    final savedBoard = progress.savedBoard;
    final reduce = AppAnimations.reduceMotion(context);
    final hasSavedCampaign =
        savedBoard != null &&
        !savedBoard.isDaily &&
        savedBoard.resolvedMode == GameMode.world;

    final activeLevel = hasSavedCampaign
        ? savedBoard.levelNumber.clamp(1, CategoryCatalog.totalLevels)
        : progress.nextCampaignLevel;
    final activeCategory = CategoryCatalog.categoryForLevel(activeLevel);
    final activeItem = CategoryCatalog.itemForLevel(activeLevel);
    final extrasState = ref.watch(extrasProvider);
    final crowns = extrasState.crownedItemKeys.length;
    final activeEvent = EventCatalog.activeAt(DateTime.now());
    final shapesDone = CategoryCatalog.allCategories.fold<int>(
      0,
      (sum, c) => sum + c.items.where(progress.isItemCompleted).length,
    );

    return ScreenScaffold(
      edgeToEdgeBody: true,
      leftButton: RoundIconButton(
        type: RoundIconButtonType.back,
        onPressed: () => context.go('/home'),
      ),
      bottomNavigationBar: BottomNavBar(
        activeTab: NavTab.worlds,
        onTabSelected: _onNavTap,
      ),
      body: CustomScrollView(
        controller: _scrollController,
        scrollCacheExtent: const ScrollCacheExtent.pixels(640),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  CyanTicketBanner(
                    width: 210,
                    height: 40,
                    child: OutlinedArcadeText(
                      context.l10n.navWorlds,
                      style: AppTextStyles.bannerCyanLight,
                      strokeColor: AppColors.cyanBannerBorder,
                      strokeWidth: 3.0,
                      shadowColor: AppColors.cyanBannerBorder,
                      shadowOffset: const Offset(0, 1.5),
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (activeEvent != null) ...[
                    EventHeroCard(
                      key: const ValueKey('worlds_event_card'),
                      ev: activeEvent,
                      done: extrasState.clearedInEvent(activeEvent.id).length,
                      now: DateTime.now(),
                      rewardClaimed: extrasState.eventRewardClaimed.contains(
                        activeEvent.id,
                      ),
                      playLabel: 'OPEN',
                      onPlay: () => context.push('/event'),
                    ),
                    const SizedBox(height: 12),
                  ],
                  RepaintBoundary(
                    child: _ContinueFeaturedCard(
                      displayInfo: LevelDisplayInfo.fromCampaignLevel(
                        activeLevel,
                      ),
                      category: activeCategory,
                      item: activeItem,
                      isResume: hasSavedCampaign,
                      onPlay: () => context.push('/game/world/$activeLevel'),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'SHAPE CARDS',
                          style: AppTextStyles.lilita(
                            fontSize: 18,
                            color: AppColors.purpleDeep,
                          ),
                        ),
                      ),
                      Flexible(
                        child: GestureDetector(
                          onTap: () {
                            HapticService.instance.light();
                            AudioService.instance.playSfx('button_tap');
                            context.push('/album');
                          },
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(8, 4, 10, 4),
                            decoration: BoxDecoration(
                              color: AppColors.lavenderSurface,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: AppColors.purpleBorder,
                                width: 1.5,
                              ),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.menu_book_rounded,
                                    size: 16,
                                    color: AppColors.purplePrimary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'ALBUM $shapesDone/${CategoryCatalog.totalItems}',
                                    style: AppTextStyles.lilita(
                                      fontSize: 12,
                                      color: AppColors.purplePrimary,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const CrownArtwork(size: 16),
                                  const SizedBox(width: 2),
                                  Text(
                                    '$crowns',
                                    style: AppTextStyles.lilita(
                                      fontSize: 12,
                                      color: AppColors.purplePrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            sliver: SliverList.builder(
              itemCount: CategoryCatalog.totalCategories,
              itemBuilder: (context, index) {
                final category = CategoryCatalog.allCategories[index];
                final isUnlocked = progress.isCategoryUnlocked(category.index);
                Widget card = Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: RepaintBoundary(
                    child: _CategoryTodayCard(
                      category: category,
                      index: index,
                      isUnlocked: isUnlocked,
                      scrollOffset: _scrollOffset,
                      onOpen: () => _openCategoryDetail(category, isUnlocked),
                    ),
                  ),
                );
                if (!reduce && index < 5) {
                  card = card
                      .animate(delay: Duration(milliseconds: index * 45))
                      .fadeIn(duration: const Duration(milliseconds: 240))
                      .slideY(
                        begin: 0.08,
                        end: 0,
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                      );
                }
                return card;
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ContinueFeaturedCard extends StatelessWidget {
  const _ContinueFeaturedCard({
    required this.displayInfo,
    required this.category,
    required this.item,
    this.isResume = false,
    required this.onPlay,
  });

  final LevelDisplayInfo displayInfo;
  final CategoryDef category;
  final ItemDef item;
  final bool isResume;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [category.gradientTop, category.gradientBottom],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.purpleBorder, width: 2.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x28141B34),
            offset: Offset(0, 8),
            blurRadius: 14,
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.white.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'CONTINUE',
                    style: AppTextStyles.lilita(
                      fontSize: 11,
                      color: AppColors.white,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    displayInfo.primaryLabel,
                    maxLines: 1,
                    style: AppTextStyles.lilita(
                      fontSize: 28,
                      color: AppColors.white,
                    ),
                  ),
                ),
                Text(
                  displayInfo.secondaryLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.lilita(
                    fontSize: 13,
                    color: AppColors.white.withValues(alpha: 0.92),
                  ),
                ),
                const SizedBox(height: 12),
                GameButton(
                  label: isResume ? 'RESUME' : 'PLAY',
                  width: 126,
                  height: 42,
                  fontSize: 18,
                  variant: GameButtonVariant.green,
                  pulse: true,
                  onPressed: onPlay,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 96,
            height: 96,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(22),
            ),
            child: CustomPaint(
              painter: ItemVectorPainter(
                layers: item.layers,
                aspectRatio: item.aspectRatio,
                fullColor: true,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryTodayCard extends ConsumerStatefulWidget {
  const _CategoryTodayCard({
    required this.category,
    required this.index,
    required this.isUnlocked,
    required this.scrollOffset,
    required this.onOpen,
  });

  final CategoryDef category;
  final int index;
  final bool isUnlocked;
  final ValueNotifier<double> scrollOffset;
  final VoidCallback onOpen;

  @override
  ConsumerState<_CategoryTodayCard> createState() => _CategoryTodayCardState();
}

class _CategoryTodayCardState extends ConsumerState<_CategoryTodayCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.category;
    final progress = ref.watch(storageProvider);
    final shapesDone = c.items.where(progress.isItemCompleted).length;
    final stars = progress.starsInCategory(c.index);
    final reduce = AppAnimations.reduceMotion(context);
    final prevCat = c.index > 1
        ? CategoryCatalog.categoryForIndex(c.index - 1)
        : null;
    final pct = (shapesDone / c.items.length).clamp(0.0, 1.0);

    Widget pill(Widget child) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.inkNavy.withValues(alpha: 0.26),
        borderRadius: BorderRadius.circular(999),
      ),
      child: child,
    );

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onOpen,
      child: AnimatedScale(
        scale: _pressed && !reduce ? 0.97 : 1.0,
        duration: AppAnimations.simplified(context, AppDurations.buttonPress),
        curve: Curves.easeOutCubic,
        child: Hero(
          tag: 'category_card_${c.index}',
          child: Material(
            color: Colors.transparent,
            child: Container(
              decoration: BoxDecoration(
                color: c.gradientBottom,
                borderRadius: BorderRadius.circular(26),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x24141B34),
                    offset: Offset(0, 6),
                    blurRadius: 10,
                  ),
                ],
              ),
              padding: const EdgeInsets.only(bottom: 5),
              child: Container(
                height: 168,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [c.gradientTop, c.gradientBottom],
                  ),
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(
                    color: AppColors.white.withValues(alpha: 0.72),
                    width: 2.5,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  c.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.lilita(
                                    fontSize: 22,
                                    color: AppColors.white,
                                  ),
                                ),
                                Text(
                                  c.subtitle,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.lilita(
                                    fontSize: 11.5,
                                    color: AppColors.white.withValues(
                                      alpha: 0.88,
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      pill(
                                        Text(
                                          '$shapesDone / ${c.items.length} SHAPES',
                                          style: AppTextStyles.lilita(
                                            fontSize: 11.5,
                                            color: AppColors.white,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      pill(
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.star_rounded,
                                              size: 13,
                                              color: AppColors.goldKeyTop,
                                            ),
                                            const SizedBox(width: 2),
                                            Text(
                                              '$stars',
                                              style: AppTextStyles.lilita(
                                                fontSize: 11.5,
                                                color: AppColors.white,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 8),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: LinearProgressIndicator(
                                    value: pct,
                                    minHeight: 7,
                                    backgroundColor: AppColors.white.withValues(
                                      alpha: 0.28,
                                    ),
                                    valueColor:
                                        const AlwaysStoppedAnimation<Color>(
                                          AppColors.white,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          ValueListenableBuilder<double>(
                            valueListenable: widget.scrollOffset,
                            builder: (context, offset, child) {
                              final shift = reduce
                                  ? 0.0
                                  : ((((offset * 0.03) - widget.index * 4.0) %
                                            8.0) -
                                        4.0);
                              return Transform.translate(
                                offset: Offset(0, shift),
                                child: child,
                              );
                            },
                            child: _CategoryShapeGrid(
                              items: c.items.take(4).toList(),
                              progress: progress,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!widget.isUnlocked)
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: AppColors.inkNavy.withValues(alpha: 0.48),
                          ),
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.purpleDeep,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: AppColors.white,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.lock_rounded,
                                        size: 14,
                                        color: AppColors.white,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        prevCat != null
                                            ? 'Clear ${prevCat.levelsNeededToUnlockNext} stages in ${prevCat.name}'
                                            : 'Locked',
                                        style: AppTextStyles.lilita(
                                          fontSize: 11.5,
                                          color: AppColors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tidy 2x2 grid of a category's first four shapes (full color once cleared).
class _CategoryShapeGrid extends StatelessWidget {
  const _CategoryShapeGrid({required this.items, required this.progress});

  final List<ItemDef> items;
  final PlayerProgressState progress;

  @override
  Widget build(BuildContext context) {
    Widget tile(ItemDef item) {
      final done = progress.isItemCompleted(item);
      return Container(
        width: 56,
        height: 56,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: done
              ? AppColors.white.withValues(alpha: 0.95)
              : AppColors.white.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.white.withValues(alpha: 0.65),
            width: 1.5,
          ),
        ),
        child: CustomPaint(
          painter: ItemVectorPainter(
            layers: item.layers,
            aspectRatio: item.aspectRatio,
            fullColor: done,
            mutedColor: AppColors.white.withValues(alpha: 0.95),
          ),
        ),
      );
    }

    final four = items.take(4).toList();
    return SizedBox(
      width: 120,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [for (final item in four) tile(item)],
      ),
    );
  }
}

/// Full-screen expanded Category view showing its 10 Items in a 2-column grid.
class _ExpandedCategoryOverlay extends ConsumerStatefulWidget {
  const _ExpandedCategoryOverlay({required this.category});

  final CategoryDef category;

  @override
  ConsumerState<_ExpandedCategoryOverlay> createState() =>
      _ExpandedCategoryOverlayState();
}

class _ExpandedCategoryOverlayState
    extends ConsumerState<_ExpandedCategoryOverlay> {
  void _openItemLevelsPopup(ItemDef item) {
    HapticService.instance.light();
    AudioService.instance.playSfx('button_tap');
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetCtx) => _ItemLevelsSheet(
        category: widget.category,
        item: item,
        onSelectLevel: (levelNumber) {
          ref
              .read(storageProvider.notifier)
              .setLastCategoryIndex(widget.category.index);
          Navigator.of(sheetCtx).pop();
          Navigator.of(context).pop();
          context.push('/game/world/$levelNumber');
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.category;
    final progress = ref.watch(storageProvider);
    final shapesDone = c.items.where(progress.isItemCompleted).length;
    final stars = progress.starsInCategory(c.index);
    final exclusiveTheme = ShopCatalog.exclusiveThemeForCategory(c.index);
    final pct = (shapesDone / c.items.length).clamp(0.0, 1.0);
    final extras = ref.watch(extrasProvider);

    return Scaffold(
      backgroundColor: AppColors.white,
      body: Column(
        children: [
          // Full-width category header (extends under the status bar).
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [c.gradientTop, c.gradientBottom],
              ),
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(28),
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x22141B34),
                  offset: Offset(0, 4),
                  blurRadius: 10,
                ),
              ],
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 16, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        RoundIconButton(
                          type: RoundIconButtonType.back,
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.inkNavy.withValues(alpha: 0.26),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                size: 15,
                                color: AppColors.goldKeyTop,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                '$stars / 120',
                                style: AppTextStyles.lilita(
                                  fontSize: 13,
                                  color: AppColors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.white.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: CustomPaint(
                            painter: ItemVectorPainter(
                              layers: c.items.first.layers,
                              aspectRatio: c.items.first.aspectRatio,
                              fullColor: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                c.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.lilita(
                                  fontSize: 26,
                                  color: AppColors.white,
                                ),
                              ),
                              Text(
                                c.subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.lilita(
                                  fontSize: 12,
                                  color: AppColors.white.withValues(
                                    alpha: 0.88,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  value: pct,
                                  minHeight: 8,
                                  backgroundColor: AppColors.white.withValues(
                                    alpha: 0.28,
                                  ),
                                  valueColor:
                                      const AlwaysStoppedAnimation<Color>(
                                        AppColors.white,
                                      ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '$shapesDone/${c.items.length} Shapes  •  ★ $stars/120',
                                style: AppTextStyles.lilita(
                                  fontSize: 12.5,
                                  color: AppColors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Category Milestone Chests (40★, 80★, 120★) & Exclusive Theme
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 2),
            child: _CategoryMilestoneBar(
              categoryIndex: c.index,
              stars: stars,
              darkSurface: false,
              exclusiveThemeName: exclusiveTheme?.name,
              exclusiveUnlocked:
                  exclusiveTheme != null &&
                  progress.hasThemeUnlocked(exclusiveTheme),
            ),
          ),
          // 2-column grid of the 10 shape cards
          Expanded(
            child: GridView.builder(
              padding: EdgeInsets.fromLTRB(
                16,
                12,
                16,
                16 + MediaQuery.paddingOf(context).bottom,
              ),
              itemCount: c.items.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 0.86,
              ),
              itemBuilder: (context, idx) {
                final item = c.items[idx];
                return _ItemGridCard(
                  crowned: extras.crownedItemKeys.contains(
                    '${item.categoryIndex}_${item.itemIndex}',
                  ),
                  item: item,
                  tint: c.gradientBottom,
                  progress: progress,
                  onTap: () => _openItemLevelsPopup(item),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemGridCard extends StatelessWidget {
  const _ItemGridCard({
    required this.item,
    required this.tint,
    required this.progress,
    required this.onTap,
    this.crowned = false,
  });

  final ItemDef item;
  final Color tint;
  final PlayerProgressState progress;
  final VoidCallback onTap;

  /// All 4 stages mastered (no hearts lost, no help).
  final bool crowned;

  @override
  Widget build(BuildContext context) {
    final cleared = progress.itemClearedCount(item);
    final completed = progress.isItemCompleted(item);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: completed ? AppColors.limePrimary : AppColors.purpleBorder,
          borderRadius: BorderRadius.circular(22),
        ),
        padding: const EdgeInsets.only(bottom: 4),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: completed ? AppColors.limePrimary : AppColors.purpleBorder,
              width: 2.2,
            ),
          ),
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: completed
                          ? AppColors.limePrimary.withValues(alpha: 0.22)
                          : AppColors.lavenderSurface,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      completed
                          ? 'DONE'
                          : 'STAGE ${(cleared + 1).clamp(1, 4)}/4',
                      style: AppTextStyles.lilita(
                        fontSize: 10.5,
                        color: completed
                            ? AppColors.limeBottom
                            : AppColors.purpleDeep,
                      ),
                    ),
                  ),
                  if (crowned)
                    const CrownArtwork(size: 22)
                  else if (completed)
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 16,
                      color: AppColors.limePrimary,
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Expanded(
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: completed
                        ? AppColors.limePrimary.withValues(alpha: 0.12)
                        : tint.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: CustomPaint(
                    painter: ItemVectorPainter(
                      layers: item.layers,
                      aspectRatio: item.aspectRatio,
                      fullColor: completed,
                      mutedColor: tint.withValues(alpha: 0.55),
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                item.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppTextStyles.lilita(
                  fontSize: 14,
                  color: AppColors.purpleDeep,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(4, (s) {
                  final lv = item.startLevel + s;
                  final lvCleared = progress.starsForLevel(lv) > 0;
                  final lvUnlocked = progress.isLevelUnlocked(lv);
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: lvCleared
                            ? AppColors.limePrimary
                            : (lvUnlocked
                                  ? AppColors.purplePrimary
                                  : AppColors.purpleMuted.withValues(
                                      alpha: 0.28,
                                    )),
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact bottom popup showing the 4 playable levels of an Item (`Lv 1..4`).
class _ItemLevelsSheet extends ConsumerWidget {
  const _ItemLevelsSheet({
    required this.category,
    required this.item,
    required this.onSelectLevel,
  });

  final CategoryDef category;
  final ItemDef item;
  final ValueChanged<int> onSelectLevel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(storageProvider);
    final extras = ref.watch(extrasProvider);
    final cleared = progress.itemClearedCount(item);
    final completed = progress.isItemCompleted(item);
    final nextTier = (cleared + 1).clamp(1, CategoryCatalog.levelsPerItem);
    final nextInfo = LevelDisplayInfo.fromCampaignLevel(
      item.startLevel + nextTier - 1,
    );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.purpleDeep,
            borderRadius: BorderRadius.circular(28),
          ),
          padding: const EdgeInsets.only(bottom: 5),
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: AppColors.purplePrimary, width: 2.5),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.purpleMuted.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Container(
                      width: 62,
                      height: 62,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppColors.lavenderSurface,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: CustomPaint(
                        painter: ItemVectorPainter(
                          layers: item.layers,
                          aspectRatio: item.aspectRatio,
                          fullColor: completed,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            category.name.toUpperCase(),
                            style: AppTextStyles.lilita(
                              fontSize: 11,
                              color: AppColors.purpleMuted,
                            ),
                          ),
                          Text(
                            item.name,
                            style: AppTextStyles.lilita(
                              fontSize: 22,
                              color: AppColors.purpleDeep,
                            ),
                          ),
                          Text(
                            completed
                                ? 'All 4 stages cleared!'
                                : 'Next: ${nextInfo.stageLabel}',
                            style: AppTextStyles.lilita(
                              fontSize: 12,
                              color: AppColors.purplePrimary,
                            ),
                          ),
                          Text(
                            '$cleared / 4 Stages Cleared',
                            style: AppTextStyles.dialogBody.copyWith(
                              fontSize: 11.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              const CrownArtwork(size: 14),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  'Crown: clear all 4 with no hearts lost or help',
                                  maxLines: 2,
                                  style: AppTextStyles.dialogBody.copyWith(
                                    fontSize: 10.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppColors.purpleMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: List.generate(4, (idx) {
                    final lvl = item.startLevel + idx;
                    final stageNum = idx + 1;
                    final starsEarned = progress.starsForLevel(lvl);
                    final unlocked = progress.isLevelUnlocked(lvl);
                    final tileState = starsEarned > 0
                        ? LevelTileState.completed
                        : (unlocked
                              ? LevelTileState.current
                              : LevelTileState.locked);
                    final saved = progress.savedBoard;
                    final tileResume =
                        saved != null &&
                        !saved.isDaily &&
                        saved.resolvedMode == GameMode.world &&
                        saved.levelNumber == lvl;

                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: idx < 3 ? 8 : 0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AspectRatio(
                              aspectRatio: 0.90,
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Positioned.fill(
                                    child: LevelTile(
                                      levelNumber: lvl,
                                      numberLabel: '$stageNum',
                                      showBossMarker: false,
                                      state: tileState,
                                      stars: starsEarned,
                                      isResume: tileResume,
                                      onTap: () {
                                        if (!unlocked) {
                                          ScaffoldMessenger.of(context)
                                            ..hideCurrentSnackBar()
                                            ..showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  stageNum > 1
                                                      ? 'Clear STAGE ${stageNum - 1} to unlock STAGE $stageNum!'
                                                      : 'Unlock STAGE $stageNum!',
                                                  style: AppTextStyles.lilita(
                                                    fontSize: 13.5,
                                                    color: AppColors.white,
                                                  ),
                                                ),
                                                backgroundColor:
                                                    AppColors.purplePrimary,
                                                duration: const Duration(
                                                  milliseconds: 1200,
                                                ),
                                              ),
                                            );
                                          return;
                                        }
                                        onSelectLevel(lvl);
                                      },
                                    ),
                                  ),
                                  if (extras.isMastered(lvl))
                                    const Positioned(
                                      top: -6,
                                      right: -4,
                                      child: CrownArtwork(size: 20),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 4),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'STAGE $stageNum',
                                style: AppTextStyles.lilita(
                                  fontSize: 10.5,
                                  color: unlocked
                                      ? AppColors.purpleDeep
                                      : AppColors.purpleMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryMilestoneBar extends ConsumerWidget {
  const _CategoryMilestoneBar({
    required this.categoryIndex,
    required this.stars,
    required this.darkSurface,
    this.exclusiveThemeName,
    this.exclusiveUnlocked = false,
  });

  final int categoryIndex;
  final int stars;
  final bool darkSurface;
  final String? exclusiveThemeName;
  final bool exclusiveUnlocked;

  Future<void> _tapChest(
    BuildContext context,
    WidgetRef ref,
    int threshold,
    bool claimed,
    bool ready,
  ) async {
    if (claimed) return;
    if (!ready) {
      HapticService.instance.light();
      AudioService.instance.playSfx('arrow_blocked');
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Collect $threshold stars in Category $categoryIndex to open this chest!',
              style: AppTextStyles.lilita(fontSize: 13, color: AppColors.white),
            ),
            backgroundColor: AppColors.purplePrimary,
            duration: const Duration(milliseconds: 1400),
          ),
        );
      return;
    }

    final reward = await ref
        .read(storageProvider.notifier)
        .claimWorldMilestone(categoryIndex, threshold);
    if (reward == null || !context.mounted) return;

    AudioService.instance.playSfx('chest_open');
    AudioService.instance.playSfx('reward_claimed');
    HapticService.instance.heavy();

    final box = context.findRenderObject() as RenderBox?;
    final origin = box != null && box.hasSize && box.attached
        ? box.localToGlobal(box.size.center(Offset.zero))
        : null;
    if (reward.coins > 0 && CurrencyBarTargets.activeCoinKey != null) {
      unawaited(
        launchCoinFlyAnimation(
          context: context,
          sourceGlobalPosition: origin,
          targetKey: CurrencyBarTargets.activeCoinKey,
          coinCount: 4,
        ),
      );
    }
    if (reward.gems > 0 && CurrencyBarTargets.activeGemKey != null) {
      unawaited(
        launchGemFlyAnimation(
          context: context,
          sourceGlobalPosition: origin,
          targetKey: CurrencyBarTargets.activeGemKey,
          gemCount: 3,
        ),
      );
    }
    if (reward.keys > 0 && CurrencyBarTargets.activeKeyIconKey != null) {
      unawaited(
        launchKeyFlyAnimation(
          context: context,
          sourceGlobalPosition: origin,
          targetKey: CurrencyBarTargets.activeKeyIconKey,
        ),
      );
    }

    final parts = <String>[
      if (reward.coins > 0) '+${reward.coins} Coins',
      if (reward.gems > 0) '+${reward.gems} Gems',
      if (reward.keys > 0) '+${reward.keys} Key',
    ];
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Milestone $threshold★ Claimed: ${parts.join(', ')}!',
            style: AppTextStyles.lilita(fontSize: 13.5, color: AppColors.white),
          ),
          backgroundColor: AppColors.purplePrimary,
          duration: const Duration(milliseconds: 1600),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final milestones = ref.watch(
      storageProvider.select((s) => s.worldMilestones),
    );
    final frac = (stars / 120.0).clamp(0.0, 1.0);
    final labelColor = darkSurface ? AppColors.white : AppColors.purpleDeep;
    final barBg = darkSurface
        ? AppColors.inkNavy.withValues(alpha: 0.35)
        : AppColors.lavenderSurface;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: frac,
            minHeight: 6,
            backgroundColor: barBg,
            valueColor: AlwaysStoppedAnimation<Color>(
              darkSurface ? AppColors.goldKeyTop : AppColors.limePrimary,
            ),
          ),
        ),
        const SizedBox(height: 5),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: WorldMilestones.thresholds.map((t) {
              final claimed = WorldMilestones.isClaimed(
                milestones,
                categoryIndex,
                t,
              );
              final ready = !claimed && stars >= t;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: GestureDetector(
                  onTap: () => _tapChest(context, ref, t, claimed, ready),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: ready
                          ? AppColors.goldKeyTop
                          : (claimed
                                ? AppColors.limePrimary.withValues(alpha: 0.25)
                                : barBg),
                      borderRadius: BorderRadius.circular(8),
                      border: ready
                          ? Border.all(color: AppColors.white, width: 1.5)
                          : null,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ChestArtwork(width: 14, height: 12, isOpen: claimed),
                        const SizedBox(width: 3),
                        Text(
                          '$t★',
                          style: AppTextStyles.lilita(
                            fontSize: 9.5,
                            color: ready ? AppColors.inkNavy : labelColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        if (!darkSurface && exclusiveThemeName != null) ...[
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: exclusiveUnlocked
                  ? AppColors.limePrimary.withValues(alpha: 0.16)
                  : AppColors.lavenderSurface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: exclusiveUnlocked
                    ? AppColors.limePrimary
                    : AppColors.purpleBorder,
                width: 1.2,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  exclusiveUnlocked
                      ? Icons.brush_rounded
                      : Icons.lock_outline_rounded,
                  size: 13,
                  color: exclusiveUnlocked
                      ? AppColors.limeBottom
                      : AppColors.purpleMuted,
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    exclusiveUnlocked
                        ? 'Unlocked Exclusive Theme: $exclusiveThemeName'
                        : '90★ Exclusive Theme: $exclusiveThemeName',
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.lilita(
                      fontSize: 11,
                      color: AppColors.purpleDeep,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Legacy painter retained solely for compatibility where a legacy preview shape
/// is rendered outside the 260-item vector catalog.
class WorldShapePreviewPainter extends CustomPainter {
  const WorldShapePreviewPainter({
    required this.shapeKind,
    required this.dotColor,
    required this.arrowColor,
  });

  final BoardShapeKind shapeKind;
  final Color dotColor;
  final Color arrowColor;

  @override
  void paint(Canvas canvas, Size size) {
    const cols = 7;
    const rows = 7;
    final mask = BoardMask.generate(
      cols: cols,
      rows: rows,
      kind: shapeKind,
      seed: shapeKind.index * 97 + 11,
    );

    final cell = math.min(size.width / (cols + 1), size.height / (rows + 1));
    final ox = (size.width - (cols - 1) * cell) / 2.0;
    final oy = (size.height - (rows - 1) * cell) / 2.0;
    Offset pt(int x, int y) => Offset(ox + x * cell, oy + y * cell);

    final dotPaint = Paint()..color = dotColor;
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < cols; x++) {
        if (mask.isActive(x, y)) {
          canvas.drawCircle(pt(x, y), (cell * 0.14).clamp(1.2, 2.2), dotPaint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant WorldShapePreviewPainter oldDelegate) =>
      oldDelegate.shapeKind != shapeKind ||
      oldDelegate.dotColor != dotColor ||
      oldDelegate.arrowColor != arrowColor;
}
