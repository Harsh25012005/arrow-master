import 'package:flutter/material.dart';

import '../../../core/theme/app_animations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/game_artwork.dart';

/// Single day cell inside the 7-day Daily Rewards grid (`14 - Daily Rewards`).
class DayRewardCell extends StatelessWidget {
  const DayRewardCell({
    super.key,
    required this.day,
    required this.rewardLabel,
    required this.isChest,
    required this.isToday,
    required this.isClaimed,
    required this.justStamped,
    required this.glowAnimation,
  });

  final int day;
  final String rewardLabel;
  final bool isChest;
  final bool isToday;
  final bool isClaimed;
  final bool justStamped;
  final Animation<double> glowAnimation;

  @override
  Widget build(BuildContext context) {
    final reduce = AppAnimations.reduceMotion(context);

    return AnimatedBuilder(
      animation: glowAnimation,
      builder: (context, child) {
        final glowAlpha = isToday && !reduce
            ? 0.22 + 0.25 * glowAnimation.value
            : 0.0;
        return Container(
          height: 92,
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
          decoration: BoxDecoration(
            color: isToday ? AppColors.lavenderSurface : AppColors.softSurface,
            borderRadius: BorderRadius.circular(16),
            border: isToday
                ? Border.all(color: AppColors.purplePrimary, width: 2)
                : null,
            boxShadow: isToday && glowAlpha > 0
                ? [
                    BoxShadow(
                      color: AppColors.purplePrimary.withValues(
                        alpha: glowAlpha,
                      ),
                      blurRadius: 10,
                      spreadRadius: 1,
                    ),
                  ]
                : null,
          ),
          child: child,
        );
      },
      child: Stack(
        alignment: Alignment.center,
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'DAY $day',
                style: AppTextStyles.dailyTileTitle.copyWith(
                  color: isClaimed
                      ? AppColors.purpleMuted
                      : AppTextStyles.dailyTileTitle.color,
                ),
              ),
              isChest
                  ? const ChestArtwork(width: 38, height: 32, isOpen: true)
                  : const CoinStackArtwork(size: 36, showRays: true),
              Text(
                rewardLabel,
                style: AppTextStyles.dailyTileTitle.copyWith(
                  color: isClaimed
                      ? AppColors.purpleMuted
                      : AppTextStyles.dailyTileTitle.color,
                ),
              ),
            ],
          ),
          if (isClaimed)
            Positioned(
              right: 2,
              bottom: 2,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: justStamped ? 0.3 : 1.0, end: 1.0),
                duration: AppAnimations.simplified(
                  context,
                  const Duration(milliseconds: 340),
                  reduced: const Duration(milliseconds: 180),
                ),
                curve: Curves.elasticOut,
                builder: (context, scale, child) {
                  return Transform.scale(scale: scale, child: child);
                },
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: AppColors.limePrimary,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.white, width: 2),
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    size: 14,
                    color: AppColors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
