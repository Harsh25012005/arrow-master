import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_animations.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text_styles.dart';
import 'game_artwork.dart';

/// Treasure chest cell for Prize Machine (`6 - Prize` / `7 - No Key`):
/// uniform closed chest while secret, flip-revealing either weighted coins
/// or the secret Diamond jackpot (`gems > 0`).
class ChestWidget extends StatefulWidget {
  const ChestWidget({
    super.key,
    required this.revealed,
    this.coinAmount = 0,
    this.gemAmount = 0,
    this.isPreview = false,
    this.onTap,
    this.isOpening = false,
    this.idlePhase = 0,
    this.dimmed = false,
  });

  final bool revealed;
  final int coinAmount;
  final int gemAmount;
  final bool isPreview;
  final VoidCallback? onTap;
  final bool isOpening;
  final double idlePhase;
  final bool dimmed;

  @override
  State<ChestWidget> createState() => _ChestWidgetState();
}

class _ChestWidgetState extends State<ChestWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _wobbleController;

  @override
  void initState() {
    super.initState();
    _wobbleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
  }

  @override
  void dispose() {
    _wobbleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = AppAnimations.reduceMotion(context);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.revealed ? null : widget.onTap,
      child: SizedBox.expand(
        child: AnimatedSwitcher(
          duration: AppAnimations.simplified(
            context,
            AppDurations.chestOpen,
            reduced: const Duration(milliseconds: 200),
          ),
          switchInCurve: Curves.easeOutBack,
          transitionBuilder: (child, anim) {
            if (reduce) {
              return ScaleTransition(
                scale: Tween<double>(begin: 0.90, end: 1.0).animate(anim),
                child: FadeTransition(opacity: anim, child: child),
              );
            }
            return AnimatedBuilder(
              animation: anim,
              builder: (context, inner) {
                final angleY = (1.0 - anim.value) * (math.pi * 0.5);
                return Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.0015)
                    ..rotateY(angleY),
                  child: ScaleTransition(
                    scale: Tween<double>(begin: 0.88, end: 1.0).animate(anim),
                    child: inner,
                  ),
                );
              },
              child: child,
            );
          },
          child: widget.revealed
              ? _RevealedTile(
                  key: ValueKey(
                    'open-${widget.coinAmount}-${widget.gemAmount}-${widget.isPreview}',
                  ),
                  coins: widget.coinAmount,
                  gems: widget.gemAmount,
                  isPreview: widget.isPreview,
                )
              : _ClosedTile(
                  key: const ValueKey('closed'),
                  wobbleController: _wobbleController,
                  phase: widget.idlePhase,
                  isOpening: widget.isOpening,
                  dimmed: widget.dimmed,
                  reduceMotion: reduce,
                ),
        ),
      ),
    );
  }
}

class _ClosedTile extends StatelessWidget {
  const _ClosedTile({
    super.key,
    required this.wobbleController,
    required this.phase,
    required this.isOpening,
    required this.dimmed,
    required this.reduceMotion,
  });

  final AnimationController wobbleController;
  final double phase;
  final bool isOpening;
  final bool dimmed;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: dimmed
            ? AppColors.chestTileBg.withValues(alpha: 0.55)
            : AppColors.chestTileBg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            bottom: 11,
            child: Container(
              width: 50,
              height: 12,
              decoration: BoxDecoration(
                color: AppColors.purpleChestShadow,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          AnimatedBuilder(
            animation: wobbleController,
            builder: (context, child) {
              if (reduceMotion) return child!;
              final t = (wobbleController.value + phase) % 1.0;
              double angle = 0;
              double scale = 1.0;
              if (isOpening) {
                angle = math.sin(t * math.pi * 24) * 0.14;
                scale = 1.12;
              } else if (!dimmed && t < 0.22) {
                angle = math.sin((t / 0.22) * math.pi * 2) * 0.055;
              }
              return Transform.rotate(
                angle: angle,
                child: Transform.scale(scale: scale, child: child),
              );
            },
            child: ChestArtwork(
              width: AppSizes.chestTileArtworkW(context),
              height: AppSizes.chestTileArtworkH(context),
              isOpen: false,
            ),
          ),
          if (isOpening)
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [Color(0x99FFEE37), Color(0x00FFEE37)],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RevealedTile extends StatelessWidget {
  const _RevealedTile({
    super.key,
    required this.coins,
    required this.gems,
    required this.isPreview,
  });

  final int coins;
  final int gems;
  final bool isPreview;

  @override
  Widget build(BuildContext context) {
    final isDiamond = gems > 0;
    final baseColor =
        isDiamond ? AppColors.pinkButtonBottom : AppColors.purpleChestTile;
    final borderColor = isDiamond
        ? AppColors.goldKeyTop
        : AppColors.purpleChestTileBorder;

    return Container(
      decoration: BoxDecoration(
        color: isPreview ? baseColor.withValues(alpha: 0.45) : baseColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isPreview ? borderColor.withValues(alpha: 0.45) : borderColor,
          width: isDiamond && !isPreview ? 3.5 : 3,
        ),
        boxShadow: isDiamond && !isPreview
            ? [
                BoxShadow(
                  color: AppColors.goldKeyTop.withValues(alpha: 0.65),
                  blurRadius: 12,
                  spreadRadius: 1.5,
                ),
              ]
            : null,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (isDiamond && !isPreview)
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  gradient: RadialGradient(
                    colors: [
                      AppColors.white.withValues(alpha: 0.50),
                      AppColors.goldKeyTop.withValues(alpha: 0.16),
                      const Color(0x00FFFFFF),
                    ],
                  ),
                ),
              ),
            ),
          Positioned(
            top: isDiamond ? 5 : 2,
            child: isDiamond
                ? GemIcon(size: isPreview ? 32 : 38)
                : const CoinStackArtwork(
                    size: 46,
                    showRays: true,
                    rayColor: Color(0x4DFFFFFF),
                  ),
          ),
          Positioned(
            bottom: 3,
            left: 4,
            right: 4,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: OutlinedArcadeText(
                isDiamond ? '+$gems' : '+$coins',
                style: AppTextStyles.chestCoinValue.copyWith(
                  fontSize: isDiamond ? 16 : 17,
                ),
                strokeColor: AppColors.white,
                strokeWidth: 3.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
