import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/services/audio_service.dart';
import '../../../core/theme/app_animations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/game_artwork.dart';
import '../../../core/widgets/optional_lottie.dart';
import '../../../core/widgets/round_icon_button.dart';

/// Top-center row of hearts with visible crack/shake/fall/shard burst animation
/// and impact pulse on surviving hearts.
class GameHeartsRow extends StatefulWidget {
  const GameHeartsRow({
    super.key,
    required this.lives,
    this.maxLives = 3,
    required this.lossNonce,
    this.reviveNonce = 0,
  });

  final int lives;
  final int maxLives;
  final int lossNonce;
  final int reviveNonce;

  @override
  State<GameHeartsRow> createState() => _GameHeartsRowState();
}

class _GameHeartsRowState extends State<GameHeartsRow>
    with TickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final AnimationController _breakController;
  final List<Timer> _reviveTimers = <Timer>[];
  int _breakingIndex = -1;
  int _revivedVisibleLimit = 99;
  int _justPoppedIdx = -1;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _breakController =
        AnimationController(vsync: this, duration: AppDurations.heartBreak)
          ..addStatusListener((s) {
            if (s == AnimationStatus.completed && mounted) {
              setState(() => _breakingIndex = -1);
            }
          });
  }

  void _cancelReviveTimers() {
    for (final t in _reviveTimers) {
      t.cancel();
    }
    _reviveTimers.clear();
  }

  @override
  void didUpdateWidget(covariant GameHeartsRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.lossNonce != oldWidget.lossNonce &&
        widget.lives < oldWidget.lives) {
      _cancelReviveTimers();
      _revivedVisibleLimit = 99;
      _justPoppedIdx = -1;
      _breakingIndex = widget.lives;
      final reduce = AppAnimations.reduceMotion(context);
      _pulseController.duration = Duration(milliseconds: reduce ? 160 : 280);
      _breakController.duration = AppAnimations.simplified(
        context,
        AppDurations.heartBreak,
        reduced: const Duration(milliseconds: 240),
      );
      _pulseController.forward(from: 0);
      _breakController.forward(from: 0);
    } else if (widget.reviveNonce != oldWidget.reviveNonce &&
        widget.lives > 0) {
      _cancelReviveTimers();
      _breakingIndex = -1;
      _revivedVisibleLimit = 0;
      for (var i = 0; i < widget.lives; i++) {
        _reviveTimers.add(
          Timer(Duration(milliseconds: 110 + i * 210), () {
            if (!mounted) return;
            AudioService.instance.playStarPop(i);
            setState(() {
              _revivedVisibleLimit = i + 1;
              _justPoppedIdx = i;
            });
            _pulseController.forward(from: 0);
          }),
        );
      }
      _reviveTimers.add(
        Timer(Duration(milliseconds: 160 + widget.lives * 210), () {
          if (mounted) {
            setState(() {
              _revivedVisibleLimit = 99;
              _justPoppedIdx = -1;
            });
          }
        }),
      );
    }
  }

  @override
  void dispose() {
    _cancelReviveTimers();
    _pulseController.dispose();
    _breakController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final heartSize = AppSizes.heart(context, maxLives: widget.maxLives);
    return RepaintBoundary(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(widget.maxLives.clamp(1, 5), (index) {
          final filled = index < widget.lives && index < _revivedVisibleLimit;
          final isBreaking = index == _breakingIndex;

          Widget heart;
          if (isBreaking) {
            heart = OptionalLottie(
              assetPath: 'assets/lottie/heart_break.json',
              width: 30,
              height: 30,
              fallback: AnimatedBuilder(
                animation: _breakController,
                builder: (context, child) {
                  final t = _breakController.value;
                  final alpha = (1.0 - Curves.easeIn.transform(t)).clamp(
                    0.0,
                    1.0,
                  );
                  final shake = math.sin(t * math.pi * 8) * 3.2 * (1.0 - t);
                  final fall = Curves.easeIn.transform(t) * 20.0;
                  final rot = t * 0.45;
                  final scale = t < 0.2 ? 1.0 + t * 1.2 : 1.24 - t * 0.4;
                  return SizedBox(
                    width: heartSize + 6,
                    height: heartSize + 6,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: [
                        // Empty outline behind breaking heart so lost slot stays clear
                        HeartIcon(size: heartSize, filled: false),
                        Opacity(
                          opacity: alpha,
                          child: Transform.translate(
                            offset: Offset(shake, fall),
                            child: Transform.rotate(
                              angle: rot,
                              child: Transform.scale(
                                scale: scale,
                                child: child,
                              ),
                            ),
                          ),
                        ),
                        if (t < 0.85) ...[
                          _ShardDot(t: t, dx: -10, dy: 14),
                          _ShardDot(t: t, dx: 11, dy: 16),
                        ],
                      ],
                    ),
                  );
                },
                child: HeartIcon(size: heartSize, filled: true, cracking: true),
              ),
            );
          } else {
            heart = AnimatedBuilder(
              animation: _pulseController,
              builder: (context, child) {
                final scale =
                    filled &&
                        _pulseController.isAnimating &&
                        (_justPoppedIdx < 0 || _justPoppedIdx == index)
                    ? 1.0 + 0.24 * math.sin(_pulseController.value * math.pi)
                    : 1.0;
                return Transform.scale(scale: scale, child: child);
              },
              child: HeartIcon(size: heartSize, filled: filled),
            );
          }

          return Padding(
            padding: EdgeInsets.only(
              right: index < widget.maxLives - 1
                  ? (widget.maxLives >= 4 ? 7 : 12)
                  : 0,
            ),
            child: heart,
          );
        }),
      ),
    );
  }
}

class _ShardDot extends StatelessWidget {
  const _ShardDot({required this.t, required this.dx, required this.dy});

  final double t;
  final double dx;
  final double dy;

  @override
  Widget build(BuildContext context) {
    final p = Curves.easeOut.transform(t);
    return Positioned(
      left: 12 + dx * p,
      top: 10 + dy * p * p,
      child: Opacity(
        opacity: (1.0 - t).clamp(0.0, 1.0),
        child: Container(
          width: 4.5,
          height: 4.5,
          decoration: const BoxDecoration(
            color: AppColors.heartPink,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}

/// Bottom action button (Hint / Undo / Restart) with optional coin cost badge.
class GameHelperAction extends StatelessWidget {
  const GameHelperAction({
    super.key,
    required this.type,
    required this.label,
    required this.onTap,
    this.enabled = true,
    this.badgeText,
    this.badgeShowsCoin = true,
    this.active = false,
  });

  final RoundIconButtonType type;
  final String label;
  final VoidCallback onTap;
  final bool enabled;
  final String? badgeText;

  /// Coin icon before the badge text (price). `false` shows a plain count.
  final bool badgeShowsCoin;

  /// Draws a glowing ring (e.g. a booster that is currently switched on).
  final bool active;

  @override
  Widget build(BuildContext context) {
    final btnSize = AppSizes.gameHelperButton(context);
    return MediaQuery.withNoTextScaling(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              if (active)
                Positioned(
                  left: -4,
                  top: -4,
                  child: Container(
                    width: btnSize + 8,
                    height: btnSize + 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.goldKeyTop, width: 3),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x66FFD84A),
                          blurRadius: 8,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                ),
              RoundIconButton(
                type: type,
                size: btnSize,
                enabled: enabled,
                onPressed: enabled ? onTap : null,
              ),
              if (badgeText != null)
                Positioned(
                  top: -5,
                  right: -10,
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
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (badgeShowsCoin) ...[
                          CoinIcon(size: AppSizes.px(context, 10)),
                          const SizedBox(width: 2),
                        ],
                        Text(
                          badgeText!,
                          style: AppTextStyles.lilita(
                            fontSize: 10,
                            color: AppColors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 5),
          Text(label, style: AppTextStyles.helperLabel),
        ],
      ),
    );
  }
}
