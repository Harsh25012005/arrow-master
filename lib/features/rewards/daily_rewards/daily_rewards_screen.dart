import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:go_router/go_router.dart';

import '../../../core/services/audio_service.dart';
import '../../../core/services/haptic_service.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/theme/app_animations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/bottom_nav_bar.dart';
import '../../../core/widgets/coin_fly_overlay.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/ribbon_painter.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../../../core/widgets/screen_scaffold.dart';
import '../../../l10n/l10n_ext.dart';
import '../../dialogs/reward_claimed_dialog.dart';
import 'day_reward_cell.dart';

/// Screen 13 — Daily Rewards (`14 - Daily Rewards`, `34:699`): 7-day calendar
/// grid (Day 1 +50, Day 2..6 +75, Day 7 Chest), pulsing highlight on today's
/// cell, stamped checkmark on claimed days, green CLAIM CTA, and BottomNavBar.
class DailyRewardsScreen extends ConsumerStatefulWidget {
  const DailyRewardsScreen({super.key});

  @override
  ConsumerState<DailyRewardsScreen> createState() => _DailyRewardsScreenState();
}

class _DailyRewardsScreenState extends ConsumerState<DailyRewardsScreen>
    with SingleTickerProviderStateMixin {
  final GlobalKey _coinTargetKey = GlobalKey();
  final GlobalKey _claimButtonKey = GlobalKey();
  late final AnimationController _glowController;
  int? _justClaimedDay;

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AudioService.instance.playMusic(MusicTrack.rewardsLoop);
    });
  }

  @override
  void dispose() {
    _glowController.dispose();
    super.dispose();
  }

  void _onNavTap(NavTab tab) {
    switch (tab) {
      case NavTab.home:
        context.go('/home');
      case NavTab.worlds:
        context.go('/worlds');
      case NavTab.shop:
        context.go('/shop');
      case NavTab.profile:
        context.go('/profile');
    }
  }

  Future<void> _claimToday() async {
    final res = await ref.read(storageProvider.notifier).claimDailyReward();
    if (res == null || !mounted) return;

    HapticService.instance.medium();
    setState(() => _justClaimedDay = res.day);

    final box =
        _claimButtonKey.currentContext?.findRenderObject() as RenderBox?;
    final origin = box != null && box.hasSize
        ? box.localToGlobal(box.size.center(Offset.zero))
        : Offset(
            MediaQuery.sizeOf(context).width / 2,
            MediaQuery.sizeOf(context).height * 0.65,
          );

    unawaited(
      launchCoinFlyAnimation(
        context: context,
        sourceGlobalPosition: origin,
        targetKey: _coinTargetKey,
        coinCount: 5,
      ),
    );

    await Future<void>.delayed(const Duration(milliseconds: 220));
    if (!mounted) return;
    await showRewardClaimedDialog(
      context: context,
      day: res.day,
      coins: res.coins,
      bonusKeys: res.bonusKeys,
    );
    if (!mounted) return;
    // Request Android 13+ notification permission ONLY after the user's first
    // Daily Reward claim (never at cold app start).
    if (ref.read(storageProvider).remindersEnabled) {
      unawaited(
        NotificationService.instance.requestPermissionAfterFirstDailyClaim(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(storageProvider);
    final canClaim = progress.canClaimDailyToday;
    final effectiveStreak = progress.effectiveStreak();
    final todayDay = progress.currentDailyDay();
    final reduce = AppAnimations.reduceMotion(context);

    return ScreenScaffold(
      coinIconKey: _coinTargetKey,
      leftButton: RoundIconButton(
        type: RoundIconButtonType.back,
        onPressed: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/home');
          }
        },
      ),
      bottomNavigationBar: BottomNavBar(onTabSelected: _onNavTap),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          children: [
            Text(
              context.l10n.dailyRewardsSubtitle,
              style: AppTextStyles.screenSubtitle,
            ),
            const SizedBox(height: 8),
            CyanTicketBanner(
              width: 222,
              child: Text(
                context.l10n.dailyRewardsTitle,
                style: AppTextStyles.bannerCyanDark,
              ),
            ),
            const SizedBox(height: 18),
            // Card with 3D purple bottom edge
            Container(
              decoration: BoxDecoration(
                color: AppColors.purplePrimary,
                borderRadius: BorderRadius.circular(20),
              ),
              padding: const EdgeInsets.only(bottom: 4.5),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: AppColors.purplePrimary,
                    width: 2.5,
                  ),
                ),
                child: AnimationLimiter(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildRow(
                        days: const [1, 2, 3],
                        todayDay: todayDay,
                        effectiveStreak: effectiveStreak,
                        canClaim: canClaim,
                        reduce: reduce,
                        startOffset: 0,
                      ),
                      const SizedBox(height: 6),
                      _buildRow(
                        days: const [4, 5, 6],
                        todayDay: todayDay,
                        effectiveStreak: effectiveStreak,
                        canClaim: canClaim,
                        reduce: reduce,
                        startOffset: 3,
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 96,
                            child: _wrapStagger(
                              index: 6,
                              reduce: reduce,
                              child: DayRewardCell(
                                day: 7,
                                rewardLabel: 'CHEST',
                                isChest: true,
                                isToday: canClaim && todayDay == 7,
                                isClaimed: !canClaim && effectiveStreak == 7,
                                justStamped: _justClaimedDay == 7,
                                glowAnimation: _glowController,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      KeyedSubtree(
                        key: _claimButtonKey,
                        child: GameButton(
                          label: canClaim
                              ? '${context.l10n.dailyRewardsClaim} DAY $todayDay'
                              : context.l10n.dailyRewardsClaimedToday,
                          width: double.infinity,
                          height: 46,
                          fontSize: 20,
                          variant: GameButtonVariant.green,
                          enabled: canClaim,
                          onPressed: canClaim ? _claimToday : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRow({
    required List<int> days,
    required int todayDay,
    required int effectiveStreak,
    required bool canClaim,
    required bool reduce,
    required int startOffset,
  }) {
    final claimedInCycle = canClaim ? (effectiveStreak % 7) : effectiveStreak;
    return Row(
      children: [
        for (var i = 0; i < days.length; i++) ...[
          Expanded(
            child: _wrapStagger(
              index: startOffset + i,
              reduce: reduce,
              child: DayRewardCell(
                day: days[i],
                rewardLabel: days[i] == 1 ? '+50' : '+75',
                isChest: false,
                isToday: canClaim && todayDay == days[i],
                isClaimed: days[i] <= claimedInCycle,
                justStamped: _justClaimedDay == days[i],
                glowAnimation: _glowController,
              ),
            ),
          ),
          if (i < days.length - 1) const SizedBox(width: 6),
        ],
      ],
    );
  }

  Widget _wrapStagger({
    required int index,
    required bool reduce,
    required Widget child,
  }) {
    if (reduce) return child;
    return AnimationConfiguration.staggeredGrid(
      position: index,
      duration: const Duration(milliseconds: 280),
      columnCount: 3,
      child: ScaleAnimation(scale: 0.88, child: FadeInAnimation(child: child)),
    );
  }
}
