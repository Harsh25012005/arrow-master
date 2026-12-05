import 'package:flutter/material.dart';

import '../services/audio_service.dart';
import '../services/haptic_service.dart';
import '../theme/app_animations.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

enum LevelTileState { current, completed, locked }

/// Level selection tile inside the 4-column World detail grid: displays level
/// number, 0-3 stars, locked/current/completed states, and subtle current pulse.
class LevelTile extends StatefulWidget {
  const LevelTile({
    super.key,
    required this.levelNumber,
    required this.state,
    required this.onTap,
    this.stars = 0,
    this.isNewlyUnlocked = false,
    this.isResume = false,
    this.numberLabel,
    this.showBossMarker = true,
  });

  final int levelNumber;
  final LevelTileState state;
  final int stars;
  final VoidCallback onTap;
  final bool isNewlyUnlocked;
  final bool isResume;

  /// Text shown instead of the zero-padded [levelNumber] (e.g. a stage "1").
  final String? numberLabel;

  /// Whether every-10th "boss" levels get the pink border + flame marker.
  final bool showBossMarker;

  @override
  State<LevelTile> createState() => _LevelTileState();
}

class _LevelTileState extends State<LevelTile>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    if (widget.state == LevelTileState.current || widget.isNewlyUnlocked) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant LevelTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    final shouldPulse =
        widget.state == LevelTileState.current || widget.isNewlyUnlocked;
    if (shouldPulse && !_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    } else if (!shouldPulse && _pulseController.isAnimating) {
      _pulseController.stop();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLocked = widget.state == LevelTileState.locked;
    final isCurrent = widget.state == LevelTileState.current;
    final isBoss = widget.showBossMarker && widget.levelNumber % 10 == 0;
    final reduce = AppAnimations.reduceMotion(context);

    final bgColor = isLocked
        ? AppColors.lavenderSurface
        : isCurrent
        ? AppColors.limePrimary
        : AppColors.limePrimary.withValues(alpha: 0.80);

    final numColor = isLocked ? AppColors.purpleMuted : AppColors.purpleInk;

    Widget tile = GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: () {
        HapticService.instance.light();
        AudioService.instance.playSfx(
          isLocked ? 'arrow_blocked' : 'button_tap',
        );
        widget.onTap();
      },
      child: AnimatedScale(
        scale: _pressed && !reduce ? 0.94 : 1.0,
        duration: AppAnimations.orZero(context, AppDurations.buttonPress),
        child: Container(
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(16),
            border: isCurrent
                ? Border.all(color: AppColors.purplePrimary, width: 2.5)
                : (isBoss && !isLocked
                      ? Border.all(color: AppColors.pinkHintBtn, width: 2.0)
                      : null),
          ),
          padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 4),
          child: Stack(
            alignment: Alignment.center,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.numberLabel ??
                          widget.levelNumber.toString().padLeft(2, '0'),
                      style: AppTextStyles.levelTileNumber.copyWith(
                        fontSize: 20,
                        color: numColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    if (widget.isResume && !isLocked)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.purplePrimary,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'RESUME',
                          style: AppTextStyles.lilita(
                            fontSize: 8.5,
                            color: AppColors.white,
                          ),
                        ),
                      )
                    else if (isLocked)
                      const Icon(
                        Icons.lock_rounded,
                        size: 13,
                        color: AppColors.purpleMuted,
                      )
                    else
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(3, (i) {
                          final earned = i < widget.stars;
                          return Icon(
                            Icons.star_rounded,
                            size: 13,
                            color: earned
                                ? AppColors.goldKeyBottom
                                : AppColors.purpleInk.withValues(alpha: 0.22),
                          );
                        }),
                      ),
                  ],
                ),
              ),
              if (isBoss && !isLocked)
                const Positioned(
                  top: 0,
                  right: 2,
                  child: Icon(
                    Icons.whatshot_rounded,
                    size: 13,
                    color: AppColors.pinkHintBtn,
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    if (isCurrent && !reduce) {
      tile = AnimatedBuilder(
        animation: _pulseController,
        builder: (context, child) {
          final scale = 1.0 + 0.035 * _pulseController.value;
          return Transform.scale(scale: scale, child: child);
        },
        child: tile,
      );
    }

    return tile;
  }
}
