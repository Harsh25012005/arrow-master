import 'dart:math' as math;

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';

import '../../core/services/audio_service.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/performance_service.dart';
import '../../core/theme/app_animations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/game_artwork.dart';
import '../../core/widgets/game_button.dart';
import '../../core/widgets/optional_lottie.dart';
import '../../core/widgets/ribbon_dialog.dart';

enum PrizeClaimedAction { backToTray, backToHome }

/// Screen 8 — Prize Claimed summary dialog: displays total Coins and/or Gems
/// won across the 3-pick Prize Machine round, optional `GET X3` rewarded ad
/// button multiplying coin winnings by 3 (Gems are never multiplied),
/// `BACK TO TRAY`, and `Back to home`.
Future<PrizeClaimedAction?> showPrizeClaimedDialog({
  required BuildContext context,
  required int coins,
  int gems = 0,
  Future<int?> Function()? onMultiplyCoinsAd,
}) {
  if (gems <= 0) {
    AudioService.instance.playSfx('reward_claimed');
  }
  return showRibbonDialog<PrizeClaimedAction>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => _PrizeClaimedDialog(
      coins: coins,
      gems: gems,
      onMultiplyCoinsAd: onMultiplyCoinsAd,
    ),
  );
}

class _PrizeClaimedDialog extends StatefulWidget {
  const _PrizeClaimedDialog({
    required this.coins,
    required this.gems,
    this.onMultiplyCoinsAd,
  });

  final int coins;
  final int gems;
  final Future<int?> Function()? onMultiplyCoinsAd;

  @override
  State<_PrizeClaimedDialog> createState() => _PrizeClaimedDialogState();
}

class _PrizeClaimedDialogState extends State<_PrizeClaimedDialog> {
  late final ConfettiController _confetti;
  late int _coins;
  bool _multiplying = false;
  bool _multiplied = false;

  @override
  void initState() {
    super.initState();
    _coins = widget.coins;
    _confetti = ConfettiController(
      duration: const Duration(milliseconds: 1400),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _confetti.play();
    });
  }

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  Future<void> _handleMultiply() async {
    final cb = widget.onMultiplyCoinsAd;
    if (cb == null || _multiplying || _multiplied || _coins <= 0) return;
    setState(() => _multiplying = true);
    final updatedCoins = await cb();
    if (!mounted) return;
    setState(() {
      _multiplying = false;
      if (updatedCoins != null) {
        _coins = updatedCoins;
        _multiplied = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final wonDiamond = widget.gems > 0;
    final reduce = AppAnimations.reduceMotion(context);

    return Stack(
      alignment: Alignment.center,
      children: [
        RibbonDialog(
          title: 'PRIZE CLAIMED!',
          topArtwork: OptionalLottie(
            assetPath: 'assets/lottie/coin_burst.json',
            width: 98,
            height: 88,
            fallback: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 96,
                  height: 84,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        (wonDiamond
                                ? AppColors.goldKeyTop
                                : AppColors.pinkBurst)
                            .withValues(alpha: 0.36),
                        AppColors.pinkBurst.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
                wonDiamond
                    ? const GemIcon(size: 62)
                    : const ChestArtwork(width: 72, height: 64, isOpen: true),
              ],
            ),
          ),
          topArtworkOverlap: 14,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                wonDiamond
                    ? 'Round complete with\nthe Diamond Jackpot!'
                    : 'Your chest rewards have\nbeen added to your\nbalance.',
                textAlign: TextAlign.center,
                style: AppTextStyles.dialogBody,
              ),
              if (_coins > 0) ...[
                const SizedBox(height: 12),
                Container(
                  width: 196,
                  padding: const EdgeInsets.symmetric(
                    vertical: 7,
                    horizontal: 14,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.lavenderSurface,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const CoinIcon(size: 20),
                      const SizedBox(width: 8),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '+$_coins COINS',
                            style: AppTextStyles.rewardPill,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (widget.gems > 0) ...[
                const SizedBox(height: 8),
                Container(
                  width: 196,
                  padding: const EdgeInsets.symmetric(
                    vertical: 7,
                    horizontal: 14,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.pinkRibbonTop.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const GemIcon(size: 20),
                      const SizedBox(width: 8),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '+${widget.gems} GEMS',
                            style: AppTextStyles.rewardPill,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          actions: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_coins > 0 &&
                  widget.onMultiplyCoinsAd != null &&
                  !_multiplied) ...[
                GameButton(
                  label: _multiplying ? 'LOADING...' : 'GET',
                  width: 210,
                  height: 44,
                  variant: GameButtonVariant.adPink,
                  enabled: !_multiplying,
                  onPressed: _multiplying ? null : _handleMultiply,
                  icon: const Icon(
                    Icons.ondemand_video_rounded,
                    color: AppColors.white,
                    size: 18,
                  ),
                  trailingIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'X3',
                        style: AppTextStyles.buttonLarge.copyWith(fontSize: 18),
                      ),
                      const SizedBox(width: 3),
                      const CoinIcon(size: 16),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
              GameButton(
                label: 'BACK TO TRAY',
                width: 210,
                height: 44,
                variant: GameButtonVariant.purple,
                onPressed: () =>
                    Navigator.of(context).pop(PrizeClaimedAction.backToTray),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () {
                  HapticService.instance.light();
                  AudioService.instance.playSfx('button_tap');
                  Navigator.of(context).pop(PrizeClaimedAction.backToHome);
                },
                child: Text('Back to home', style: AppTextStyles.textLink),
              ),
            ],
          ),
        ),
        Positioned(
          top: 90,
          child: IgnorePointer(
            child: OptionalLottie(
              assetPath: 'assets/lottie/confetti.json',
              width: 220,
              height: 220,
              fallback: ValueListenableBuilder<bool>(
                valueListenable:
                    PerformanceService.instance.lowPerformanceNotifier,
                builder: (context, lowPerf, _) {
                  return ConfettiWidget(
                    confettiController: _confetti,
                    blastDirection: -math.pi / 2,
                    blastDirectionality: BlastDirectionality.explosive,
                    emissionFrequency: 0.08,
                    numberOfParticles: (lowPerf || reduce) ? 8 : 16,
                    gravity: 0.25,
                    colors: const [
                      AppColors.goldTileTop,
                      AppColors.pinkRibbonTop,
                      AppColors.cyanTileTop,
                      AppColors.purpleMedium,
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}
