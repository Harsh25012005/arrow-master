import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/extras_store.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/game_artwork.dart';
import '../../core/widgets/game_button.dart';
import '../../core/widgets/ribbon_painter.dart';
import '../../core/widgets/round_icon_button.dart';
import '../../core/widgets/screen_scaffold.dart';
import '../dialogs/simple_reward_dialog.dart';
import '../game/data/world_catalog.dart';

/// Sticker-book of every finished shape: one page per category, full-colour
/// stickers for completed shapes, and a reward for each completed page.
class AlbumScreen extends ConsumerWidget {
  const AlbumScreen({super.key});

  static const int pageCoins = 150;
  static const int pageGems = 5;

  Future<void> _claimPage(
    BuildContext context,
    WidgetRef ref,
    CategoryDef category,
  ) async {
    final extras = ref.read(extrasProvider);
    if (extras.albumPagesClaimed.contains(category.index)) return;
    HapticService.instance.medium();
    await ref
        .read(extrasProvider.notifier)
        .markAlbumPageClaimed(category.index);
    final storage = ref.read(storageProvider.notifier);
    await storage.addCoins(pageCoins);
    await storage.addGems(pageGems);
    if (!context.mounted) return;
    await showSimpleRewardDialog(
      context: context,
      title: 'PAGE COMPLETE',
      subLabel: category.name.toUpperCase(),
      artwork: const Icon(
        Icons.menu_book_rounded,
        size: 56,
        color: AppColors.purplePrimary,
      ),
      message: '+$pageCoins coins  •  +$pageGems gems',
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(storageProvider);
    final extras = ref.watch(extrasProvider);
    final total = CategoryCatalog.totalItems;
    final done = CategoryCatalog.allCategories.fold<int>(
      0,
      (sum, c) => sum + c.items.where(progress.isItemCompleted).length,
    );

    return ScreenScaffold(
      edgeToEdgeBody: true,
      leftButton: RoundIconButton(
        type: RoundIconButtonType.back,
        onPressed: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/worlds');
          }
        },
      ),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            sliver: SliverToBoxAdapter(
              child: Column(
                children: [
                  CyanTicketBanner(
                    width: 190,
                    height: 40,
                    child: OutlinedArcadeText(
                      'ALBUM',
                      style: AppTextStyles.bannerCyanLight,
                      strokeColor: AppColors.cyanBannerBorder,
                      strokeWidth: 3.0,
                      shadowColor: AppColors.cyanBannerBorder,
                      shadowOffset: const Offset(0, 1.5),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.lavenderSurface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColors.purpleBorder,
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.collections_bookmark_rounded,
                          color: AppColors.purplePrimary,
                          size: 26,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '$done / $total stickers',
                                style: AppTextStyles.lilita(
                                  fontSize: 17,
                                  color: AppColors.purpleDeep,
                                ),
                              ),
                              Text(
                                'Finish all 10 shapes on a page for '
                                '$pageCoins coins + $pageGems gems',
                                style: AppTextStyles.dialogBody.copyWith(
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const CrownArtwork(size: 20),
                        const SizedBox(width: 3),
                        Text(
                          '${extras.crownedItemKeys.length}',
                          style: AppTextStyles.lilita(
                            fontSize: 15,
                            color: AppColors.purpleDeep,
                          ),
                        ),
                      ],
                    ),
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
                final c = CategoryCatalog.allCategories[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _AlbumPage(
                    category: c,
                    progress: progress,
                    extras: extras,
                    onClaim: () => _claimPage(context, ref, c),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _AlbumPage extends StatelessWidget {
  const _AlbumPage({
    required this.category,
    required this.progress,
    required this.extras,
    required this.onClaim,
  });

  final CategoryDef category;
  final PlayerProgressState progress;
  final ExtrasState extras;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    final c = category;
    final doneCount = c.items.where(progress.isItemCompleted).length;
    final pageComplete = doneCount == c.items.length;
    final claimed = extras.albumPagesClaimed.contains(c.index);

    return Container(
      key: ValueKey('album_page_${c.index}'),
      decoration: BoxDecoration(
        color: c.gradientBottom,
        borderRadius: BorderRadius.circular(22),
      ),
      padding: const EdgeInsets.only(bottom: 4),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: const Color(0xFFFFFCF5),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: c.gradientBottom, width: 2),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(14, 8, 12, 8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [c.gradientTop, c.gradientBottom],
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      c.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.lilita(
                        fontSize: 17,
                        color: AppColors.white,
                      ),
                    ),
                  ),
                  Text(
                    '$doneCount / ${c.items.length}',
                    style: AppTextStyles.lilita(
                      fontSize: 13,
                      color: AppColors.white,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: c.items.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 5,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                ),
                itemBuilder: (context, i) {
                  final item = c.items[i];
                  final done = progress.isItemCompleted(item);
                  final crowned = extras.crownedItemKeys.contains(
                    '${item.categoryIndex}_${item.itemIndex}',
                  );
                  return _Sticker(
                    item: item,
                    done: done,
                    crowned: crowned,
                    tint: c.gradientBottom,
                    tilt: done ? (math.sin(i * 1.7 + c.index) * 0.07) : 0.0,
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: pageComplete
                  ? (claimed
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.verified_rounded,
                                size: 18,
                                color: AppColors.limeBottom,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'PAGE COMPLETE',
                                style: AppTextStyles.lilita(
                                  fontSize: 13,
                                  color: AppColors.limeBottom,
                                ),
                              ),
                            ],
                          )
                        : GameButton(
                            label: 'CLAIM PAGE REWARD',
                            width: 220,
                            height: 40,
                            fontSize: 14,
                            variant: GameButtonVariant.green,
                            pulse: true,
                            icon: const CoinStackArtwork(size: 20),
                            onPressed: onClaim,
                          ))
                  : Text(
                      '${c.items.length - doneCount} more to complete this page',
                      style: AppTextStyles.dialogBody.copyWith(fontSize: 11),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Sticker extends StatelessWidget {
  const _Sticker({
    required this.item,
    required this.done,
    required this.crowned,
    required this.tint,
    required this.tilt,
  });

  final ItemDef item;
  final bool done;
  final bool crowned;
  final Color tint;
  final double tilt;

  @override
  Widget build(BuildContext context) {
    final art = CustomPaint(
      painter: ItemVectorPainter(
        layers: item.layers,
        aspectRatio: item.aspectRatio,
        fullColor: done,
        mutedColor: tint.withValues(alpha: 0.18),
      ),
      child: const SizedBox.expand(),
    );
    return Tooltip(
      message: done ? item.name : '???',
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Transform.rotate(
              angle: tilt,
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: done ? AppColors.white : tint.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: done
                        ? AppColors.white
                        : tint.withValues(alpha: 0.35),
                    width: done ? 2.5 : 1.2,
                  ),
                  boxShadow: done
                      ? const [
                          BoxShadow(
                            color: Color(0x2A141B34),
                            offset: Offset(0, 2),
                            blurRadius: 4,
                          ),
                        ]
                      : null,
                ),
                child: done
                    ? art
                    : Stack(
                        alignment: Alignment.center,
                        children: [
                          art,
                          Text(
                            '?',
                            style: AppTextStyles.lilita(
                              fontSize: 16,
                              color: tint.withValues(alpha: 0.55),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
          if (crowned)
            const Positioned(top: -6, right: -4, child: CrownArtwork(size: 16)),
        ],
      ),
    );
  }
}
