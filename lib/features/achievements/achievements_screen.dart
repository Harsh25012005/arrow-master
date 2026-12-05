import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/audio_service.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/theme/app_animations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/coin_fly_overlay.dart';
import '../../core/widgets/game_artwork.dart';
import '../../core/widgets/game_button.dart';
import '../../core/widgets/ribbon_painter.dart';
import '../../core/widgets/round_icon_button.dart';
import '../../core/widgets/screen_scaffold.dart';
import 'achievements_models.dart';

enum _AchievementsTab { daily, weekly }

/// Full-screen Achievements hub (`/achievements`):
/// - ScreenScaffold with Back button & live Coin/Gem/Key CurrencyBar targets
/// - 2-tab sliding pill switch (`DAILY` & `WEEKLY`)
/// - DAILY: reset countdown to local midnight + 3 Daily Goals + Bonus Chest
/// - WEEKLY: reset countdown to Monday 00:00 local + 5 Weekly Goals + Weekly
///   Gems Bonus Chest + lifetime MILESTONES list
class AchievementsScreen extends ConsumerStatefulWidget {
  const AchievementsScreen({super.key});

  @override
  ConsumerState<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends ConsumerState<AchievementsScreen> {
  final GlobalKey _coinKey = GlobalKey();
  final GlobalKey _gemKey = GlobalKey();
  _AchievementsTab _activeTab = _AchievementsTab.daily;
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  String _formatDailyCountdown(Duration d) {
    final safe = d.isNegative ? Duration.zero : d;
    final h = safe.inHours.toString().padLeft(2, '0');
    final m = (safe.inMinutes % 60).toString().padLeft(2, '0');
    final s = (safe.inSeconds % 60).toString().padLeft(2, '0');
    return 'Resets in $h:$m:$s';
  }

  String _formatWeeklyCountdown(Duration d) {
    final safe = d.isNegative ? Duration.zero : d;
    final days = safe.inDays;
    final hours = (safe.inHours % 24).toString().padLeft(2, '0');
    final mins = (safe.inMinutes % 60).toString().padLeft(2, '0');
    if (days > 0) {
      return 'Resets in ${days}d ${hours}h ${mins}m';
    }
    return 'Resets in $hours:$mins';
  }

  Offset _globalCenter(BuildContext rowCtx) {
    final box = rowCtx.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize && box.attached) {
      return box.localToGlobal(box.size.center(Offset.zero));
    }
    final size = MediaQuery.sizeOf(context);
    return Offset(size.width / 2, size.height * 0.5);
  }

  void _flyRewards({
    required BuildContext originCtx,
    int coins = 0,
    int gems = 0,
  }) {
    final origin = _globalCenter(originCtx);
    if (coins > 0) {
      unawaited(
        launchCoinFlyAnimation(
          context: context,
          sourceGlobalPosition: origin,
          targetKey: _coinKey,
          coinCount: 5,
        ),
      );
    }
    if (gems > 0) {
      unawaited(
        launchGemFlyAnimation(
          context: context,
          sourceGlobalPosition: origin,
          targetKey: _gemKey,
          gemCount: 4,
        ),
      );
    }
  }

  String _dailyTitle(DailyAchievementSlot slot) => switch (slot.kind) {
    DailyAchievementKind.clearLevels => 'Clear ${slot.target} levels',
    DailyAchievementKind.flawlessWin =>
      'Clear ${slot.target} ${slot.target == 1 ? 'level' : 'levels'} without losing a heart',
    DailyAchievementKind.collectKey =>
      'Collect ${slot.target} golden ${slot.target == 1 ? 'key' : 'keys'}',
    DailyAchievementKind.noHintWins =>
      'Clear ${slot.target} levels using 0 hints',
    DailyAchievementKind.claimDailyReward => "Claim today's Daily Reward",
    DailyAchievementKind.winDailyPuzzle => "Complete today's Daily Puzzle",
    DailyAchievementKind.earnStars => 'Earn ${slot.target} stars today',
    DailyAchievementKind.finishPuzzles => 'Finish ${slot.target} puzzles today',
  };

  IconData _dailyIcon(DailyAchievementKind kind) => switch (kind) {
    DailyAchievementKind.clearLevels => Icons.flag_rounded,
    DailyAchievementKind.flawlessWin => Icons.favorite_rounded,
    DailyAchievementKind.collectKey => Icons.vpn_key_rounded,
    DailyAchievementKind.noHintWins => Icons.psychology_alt_rounded,
    DailyAchievementKind.claimDailyReward => Icons.calendar_today_rounded,
    DailyAchievementKind.winDailyPuzzle => Icons.bolt_rounded,
    DailyAchievementKind.earnStars => Icons.star_rounded,
    DailyAchievementKind.finishPuzzles => Icons.extension_rounded,
  };

  String _weeklyTitle(WeeklyAchievementSlot slot) => switch (slot.kind) {
    WeeklyAchievementKind.clearLevels =>
      'Clear ${slot.target} levels this week',
    WeeklyAchievementKind.flawlessWins =>
      'Win ${slot.target} levels without losing a heart',
    WeeklyAchievementKind.collectKeys => 'Collect ${slot.target} golden keys',
    WeeklyAchievementKind.finishPrizeRounds =>
      'Finish ${slot.target} Prize Machine ${slot.target == 1 ? 'round' : 'rounds'}',
    WeeklyAchievementKind.claimDailyRewards =>
      'Claim the Daily Reward ${slot.target} times',
    WeeklyAchievementKind.earnStars => 'Earn ${slot.target} stars this week',
    WeeklyAchievementKind.winDailyPuzzles => 'Win ${slot.target} Daily Puzzles',
    WeeklyAchievementKind.noHintWins =>
      'Win ${slot.target} levels using 0 hints',
  };

  IconData _weeklyIcon(WeeklyAchievementKind kind) => switch (kind) {
    WeeklyAchievementKind.clearLevels => Icons.flag_rounded,
    WeeklyAchievementKind.flawlessWins => Icons.favorite_rounded,
    WeeklyAchievementKind.collectKeys => Icons.vpn_key_rounded,
    WeeklyAchievementKind.finishPrizeRounds => Icons.card_giftcard_rounded,
    WeeklyAchievementKind.claimDailyRewards => Icons.event_available_rounded,
    WeeklyAchievementKind.earnStars => Icons.star_rounded,
    WeeklyAchievementKind.winDailyPuzzles => Icons.bolt_rounded,
    WeeklyAchievementKind.noHintWins => Icons.psychology_alt_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(storageProvider);
    final storage = ref.read(storageProvider.notifier);
    final dq = progress.resolvedDailyAchievements();
    final wq = progress.resolvedWeeklyAchievements();

    return ScreenScaffold(
      coinIconKey: _coinKey,
      gemIconKey: _gemKey,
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
      body: Column(
        children: [
          const SizedBox(height: 4),
          CyanTicketBanner(
            width: 220,
            height: 40,
            child: OutlinedArcadeText(
              kAchievementsDisplayName,
              style: AppTextStyles.bannerCyanLight,
              strokeColor: AppColors.cyanBannerBorder,
              strokeWidth: 3.0,
              shadowColor: AppColors.cyanBannerBorder,
              shadowOffset: const Offset(0, 1.5),
            ),
          ),
          const SizedBox(height: 12),
          _SlidingTwoTabBar(
            active: _activeTab,
            dailyBadge: dq.hasAnyClaimable,
            weeklyBadge: wq.hasAnyClaimable || progress.hasClaimableMilestone,
            onSelected: (tab) {
              HapticService.instance.selection();
              AudioService.instance.playSfx('button_tap');
              setState(() => _activeTab = tab);
            },
          ),
          const SizedBox(height: 10),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 24),
              child: _activeTab == _AchievementsTab.daily
                  ? _buildDailyTab(dq, storage)
                  : _buildWeeklyTab(wq, progress, storage),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyTab(DailyAchievementsState dq, StorageNotifier storage) {
    final countdown = _formatDailyCountdown(
      DailyAchievementsState.timeUntilMidnightReset(),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ResetCountdownPill(text: countdown),
        const SizedBox(height: 10),
        ...List.generate(dq.slots.length, (idx) {
          final slot = dq.slots[idx];
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Builder(
              builder: (rowCtx) => _GoalRowCard(
                icon: _dailyIcon(slot.kind),
                iconColor: AppColors.purplePrimary,
                title: _dailyTitle(slot),
                progress: slot.progress,
                target: slot.target,
                coinReward: slot.coinReward,
                gemReward: 0,
                claimed: slot.claimed,
                canClaim: slot.isClaimable,
                onClaim: () async {
                  HapticService.instance.medium();
                  AudioService.instance.playSfx('reward_claimed');
                  final coins = await storage.claimDailyAchievement(idx);
                  if (coins != null && mounted && rowCtx.mounted) {
                    _flyRewards(originCtx: rowCtx, coins: coins);
                  }
                },
              ),
            ),
          );
        }),
        const SizedBox(height: 2),
        Builder(
          builder: (chestCtx) => _BonusChestCard(
            title: 'ALL 3 BONUS CHEST',
            subtitle:
                '+${DailyAchievementsState.bonusChestCoins} Coins • +${DailyAchievementsState.bonusChestGems} Gems',
            canClaim: dq.canClaimBonusChest,
            claimed: dq.bonusClaimed,
            onClaim: () async {
              HapticService.instance.heavy();
              AudioService.instance.playSfx('big_prize');
              final res = await storage.claimDailyAchievementsBonusChest();
              if (res != null && mounted && chestCtx.mounted) {
                _flyRewards(
                  originCtx: chestCtx,
                  coins: res.coins,
                  gems: res.gems,
                );
              }
            },
          ),
        ),
      ],
    );
  }

  Widget _buildWeeklyTab(
    WeeklyAchievementsState wq,
    PlayerProgressState progress,
    StorageNotifier storage,
  ) {
    final countdown = _formatWeeklyCountdown(
      WeeklyAchievementsState.timeUntilNextMondayReset(),
    );
    final claimedMilestones = AchievementCatalog.all
        .where((a) => progress.achievements.isClaimed(a.index))
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ResetCountdownPill(text: countdown),
        const SizedBox(height: 10),
        ...List.generate(wq.slots.length, (idx) {
          final slot = wq.slots[idx];
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Builder(
              builder: (rowCtx) => _GoalRowCard(
                icon: _weeklyIcon(slot.kind),
                iconColor: AppColors.cyanScoreValue,
                title: _weeklyTitle(slot),
                progress: slot.progress,
                target: slot.target,
                coinReward: slot.coinReward,
                gemReward: slot.gemReward,
                claimed: slot.claimed,
                canClaim: slot.isClaimable,
                onClaim: () async {
                  HapticService.instance.medium();
                  AudioService.instance.playSfx('reward_claimed');
                  final res = await storage.claimWeeklyAchievement(idx);
                  if (res != null && mounted && rowCtx.mounted) {
                    _flyRewards(
                      originCtx: rowCtx,
                      coins: res.coins,
                      gems: res.gems,
                    );
                  }
                },
              ),
            ),
          );
        }),
        const SizedBox(height: 2),
        Builder(
          builder: (chestCtx) => _BonusChestCard(
            title: 'WEEKLY GEMS CHEST',
            subtitle: '+${WeeklyAchievementsState.bonusChestGems} Gems',
            canClaim: wq.canClaimBonusChest,
            claimed: wq.bonusClaimed,
            onClaim: () async {
              HapticService.instance.heavy();
              AudioService.instance.playSfx('big_prize');
              final gems = await storage.claimWeeklyAchievementsBonusChest();
              if (gems != null && mounted && chestCtx.mounted) {
                _flyRewards(originCtx: chestCtx, gems: gems);
              }
            },
          ),
        ),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'MILESTONES',
              style: AppTextStyles.lilita(
                fontSize: 17,
                color: AppColors.purpleDeep,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.lavenderSurface,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$claimedMilestones / ${AchievementCatalog.all.length}',
                style: AppTextStyles.lilita(
                  fontSize: 12,
                  color: AppColors.purplePrimary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...AchievementCatalog.all.map((def) {
          final cur = progress.achievementProgress(def);
          final unlocked = cur >= def.target;
          final claimed = progress.achievements.isClaimed(def.index);
          final canClaim = unlocked && !claimed;

          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Builder(
              builder: (rowCtx) => _GoalRowCard(
                icon: claimed
                    ? Icons.emoji_events_rounded
                    : (unlocked
                          ? Icons.workspace_premium_rounded
                          : Icons.lock_outline_rounded),
                iconColor: unlocked
                    ? AppColors.goldKeyBottom
                    : AppColors.purpleMuted,
                title: def.defaultTitle,
                subtitle: def.defaultDesc,
                progress: cur.clamp(0, def.target),
                target: def.target,
                coinReward: def.rewardCoins,
                gemReward: def.rewardGems,
                claimed: claimed,
                canClaim: canClaim,
                onClaim: () async {
                  HapticService.instance.medium();
                  AudioService.instance.playSfx('reward_claimed');
                  final res = await storage.claimAchievement(def.id);
                  if (res != null && mounted && rowCtx.mounted) {
                    _flyRewards(
                      originCtx: rowCtx,
                      coins: res.coins,
                      gems: res.gems,
                    );
                  }
                },
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _SlidingTwoTabBar extends StatelessWidget {
  const _SlidingTwoTabBar({
    required this.active,
    required this.dailyBadge,
    required this.weeklyBadge,
    required this.onSelected,
  });

  final _AchievementsTab active;
  final bool dailyBadge;
  final bool weeklyBadge;
  final ValueChanged<_AchievementsTab> onSelected;

  @override
  Widget build(BuildContext context) {
    final animDur = AppAnimations.orZero(
      context,
      const Duration(milliseconds: 220),
    );
    return Container(
      height: 46,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.lavenderSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.purpleBorder, width: 1.5),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Stack(
            children: [
              AnimatedAlign(
                duration: animDur,
                curve: Curves.easeOutCubic,
                alignment: active == _AchievementsTab.daily
                    ? Alignment.centerLeft
                    : Alignment.centerRight,
                child: FractionallySizedBox(
                  widthFactor: 0.5,
                  heightFactor: 1.0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.purplePrimary,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x28000000),
                          offset: Offset(0, 2),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: _TabButton(
                      label: 'DAILY',
                      selected: active == _AchievementsTab.daily,
                      showDot: dailyBadge,
                      onTap: () => onSelected(_AchievementsTab.daily),
                    ),
                  ),
                  Expanded(
                    child: _TabButton(
                      label: 'WEEKLY',
                      selected: active == _AchievementsTab.weekly,
                      showDot: weeklyBadge,
                      onTap: () => onSelected(_AchievementsTab.weekly),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.label,
    required this.selected,
    required this.showDot,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool showDot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Center(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: AppTextStyles.lilita(
                fontSize: 15,
                color: selected ? AppColors.white : AppColors.purpleInk,
              ),
            ),
            if (showDot) ...[
              const SizedBox(width: 5),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: AppColors.pinkHintBtn,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.white, width: 1.2),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ResetCountdownPill extends StatelessWidget {
  const _ResetCountdownPill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.softSurface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.purpleBorder, width: 1.2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.schedule_rounded,
              size: 14,
              color: AppColors.purpleMuted,
            ),
            const SizedBox(width: 6),
            Text(
              text,
              style: AppTextStyles.lilita(
                fontSize: 12.5,
                color: AppColors.purpleMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoalRowCard extends StatelessWidget {
  const _GoalRowCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    this.subtitle,
    required this.progress,
    required this.target,
    required this.coinReward,
    required this.gemReward,
    required this.claimed,
    required this.canClaim,
    required this.onClaim,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final int progress;
  final int target;
  final int coinReward;
  final int gemReward;
  final bool claimed;
  final bool canClaim;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    final safeTarget = target <= 0 ? 1 : target;
    final frac = (progress / safeTarget).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: canClaim
            ? AppColors.limePrimary.withValues(alpha: 0.14)
            : AppColors.lavenderSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: canClaim ? AppColors.limePrimary : AppColors.purpleBorder,
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.white,
              shape: BoxShape.circle,
              border: Border.all(
                color: iconColor.withValues(alpha: 0.4),
                width: 1.5,
              ),
            ),
            child: Icon(icon, size: 20, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.lilita(
                    fontSize: 14,
                    color: AppColors.purpleDeep,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: AppTextStyles.dialogBody.copyWith(fontSize: 11),
                  ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: frac,
                          minHeight: 7,
                          backgroundColor: AppColors.white,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            progress >= safeTarget
                                ? AppColors.limePrimary
                                : AppColors.purplePrimary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${progress.clamp(0, safeTarget)} / $safeTarget',
                      style: AppTextStyles.lilita(
                        fontSize: 11,
                        color: AppColors.purpleMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _RewardChip(coins: coinReward, gems: gemReward),
              const SizedBox(height: 4),
              if (claimed)
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.limePrimary,
                  size: 26,
                )
              else if (canClaim)
                GameButton(
                  label: 'CLAIM',
                  width: 68,
                  height: 30,
                  fontSize: 12,
                  variant: GameButtonVariant.green,
                  onPressed: onClaim,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RewardChip extends StatelessWidget {
  const _RewardChip({required this.coins, required this.gems});

  final int coins;
  final int gems;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.purpleBorder, width: 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (coins > 0) ...[
            const CoinIcon(size: 13),
            const SizedBox(width: 3),
            Text(
              '$coins',
              style: AppTextStyles.lilita(
                fontSize: 11.5,
                color: AppColors.purpleDeep,
              ),
            ),
          ],
          if (coins > 0 && gems > 0) const SizedBox(width: 5),
          if (gems > 0) ...[
            const GemIcon(size: 13),
            const SizedBox(width: 3),
            Text(
              '$gems',
              style: AppTextStyles.lilita(
                fontSize: 11.5,
                color: AppColors.purpleDeep,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BonusChestCard extends StatelessWidget {
  const _BonusChestCard({
    required this.title,
    required this.subtitle,
    required this.canClaim,
    required this.claimed,
    required this.onClaim,
  });

  final String title;
  final String subtitle;
  final bool canClaim;
  final bool claimed;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: canClaim
            ? AppColors.goldTileTop.withValues(alpha: 0.22)
            : AppColors.softSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: canClaim ? AppColors.goldKeyBottom : AppColors.purpleBorder,
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          ChestArtwork(width: 42, height: 34, isOpen: claimed),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.lilita(
                    fontSize: 14,
                    color: AppColors.purpleDeep,
                  ),
                ),
                Text(
                  subtitle,
                  style: AppTextStyles.lilita(
                    fontSize: 11.5,
                    color: AppColors.purpleMuted,
                  ),
                ),
              ],
            ),
          ),
          if (claimed)
            const Icon(
              Icons.check_circle_rounded,
              color: AppColors.limePrimary,
              size: 28,
            )
          else
            GameButton(
              label: canClaim ? 'OPEN' : 'LOCKED',
              width: 78,
              height: 34,
              fontSize: 12,
              variant: canClaim
                  ? GameButtonVariant.pink
                  : GameButtonVariant.purple,
              enabled: canClaim,
              onPressed: canClaim ? onClaim : null,
            ),
        ],
      ),
    );
  }
}
