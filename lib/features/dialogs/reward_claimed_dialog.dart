import 'package:flutter/material.dart';

import '../../core/services/audio_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/game_artwork.dart';
import '../../core/widgets/game_button.dart';
import '../../core/widgets/optional_lottie.dart';
import '../../core/widgets/ribbon_dialog.dart';
import '../../l10n/l10n_ext.dart';

/// Screen 14 — Reward Claimed dialog (`15 - Daily Reward Claimed`, `34:763`):
/// coin stack (or chest for Day 7) on top, pink ribbon "REWARD CLAIMED",
/// day completion text, "+XX COINS" pill, and green DONE button.
Future<void> showRewardClaimedDialog({
  required BuildContext context,
  required int day,
  required int coins,
  int bonusKeys = 0,
}) {
  AudioService.instance.playSfx('reward_claimed');
  return showRibbonDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) =>
        _RewardClaimedDialog(day: day, coins: coins, bonusKeys: bonusKeys),
  );
}

class _RewardClaimedDialog extends StatelessWidget {
  const _RewardClaimedDialog({
    required this.day,
    required this.coins,
    required this.bonusKeys,
  });

  final int day;
  final int coins;
  final int bonusKeys;

  @override
  Widget build(BuildContext context) {
    final pillText = bonusKeys > 0
        ? '+$coins COINS  +$bonusKeys KEY'
        : '+$coins COINS';

    return RibbonDialog(
      title: context.l10n.dialogRewardClaimed,
      topArtwork: OptionalLottie(
        assetPath: 'assets/lottie/coin_burst.json',
        width: 92,
        height: 84,
        fallback: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 88,
              height: 82,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.pinkBurst.withValues(alpha: 0.25),
                    AppColors.pinkBurst.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
            day == 7
                ? const ChestArtwork(width: 68, height: 60, isOpen: true)
                : const CoinStackArtwork(size: 72, showRays: true),
          ],
        ),
      ),
      topArtworkOverlap: 14,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Day $day is complete. Come\nback tomorrow for your\nnext reward.',
            textAlign: TextAlign.center,
            style: AppTextStyles.dialogBody,
          ),
          const SizedBox(height: 14),
          Container(
            width: 190,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.lavenderSurface,
              borderRadius: BorderRadius.circular(999),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                pillText,
                textAlign: TextAlign.center,
                style: AppTextStyles.rewardPill,
              ),
            ),
          ),
        ],
      ),
      actions: GameButton(
        label: 'DONE',
        width: 210,
        height: 46,
        variant: GameButtonVariant.green,
        onPressed: () => Navigator.of(context).pop(),
      ),
    );
  }
}
