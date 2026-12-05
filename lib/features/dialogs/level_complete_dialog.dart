import 'dart:async';
import 'dart:math' as math;

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/services/audio_service.dart';
import '../../core/services/performance_service.dart';
import '../../core/theme/app_animations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/coin_fly_overlay.dart';
import '../../core/widgets/game_artwork.dart';
import '../../core/widgets/game_button.dart';
import '../../core/widgets/optional_lottie.dart';
import '../../core/widgets/ribbon_dialog.dart';
import '../../l10n/l10n_ext.dart';
import '../game/models/arrow_puzzle_models.dart';
import '../game/models/level_display_info.dart';

/// Screen 5 — Level Complete dialog (`5 - Complete`): elastic bounce pop-in,
/// sequential 3 gold stars with rising-pitch `star_pop`, confetti burst,
/// animated score count-up, staggered coin fly to CurrencyBar, and OK CTA.
Future<bool?> showLevelCompleteDialog({
  required BuildContext context,
  required int levelNumber,
  GameMode mode = GameMode.world,
  bool isDaily = false,
  required int score,
  required int coinReward,
  int stars = 3,
  GlobalKey? coinTargetKey,
  VoidCallback? onCoinsLanded,
  Future<bool> Function()? onDoubleCoins,
  String? friendCode,
}) {
  AudioService.instance.playSfx('level_complete');
  return showRibbonDialog<bool>(
    context: context,
    elasticEnter: true,
    builder: (ctx) => _LevelCompleteDialog(
      levelNumber: levelNumber,
      mode: mode,
      isDaily: isDaily,
      score: score,
      coinReward: coinReward,
      stars: stars.clamp(1, 3),
      coinTargetKey: coinTargetKey,
      onCoinsLanded: onCoinsLanded,
      onDoubleCoins: onDoubleCoins,
      friendCode: friendCode,
    ),
  );
}

class _LevelCompleteDialog extends StatefulWidget {
  const _LevelCompleteDialog({
    required this.levelNumber,
    required this.mode,
    required this.isDaily,
    required this.score,
    required this.coinReward,
    required this.stars,
    this.coinTargetKey,
    this.onCoinsLanded,
    this.onDoubleCoins,
    this.friendCode,
  });

  final int levelNumber;
  final GameMode mode;
  final bool isDaily;
  final int score;
  final int coinReward;
  final int stars;
  final GlobalKey? coinTargetKey;
  final VoidCallback? onCoinsLanded;

  /// Shows a rewarded ad and grants the reward a second time. Returns `true`
  /// when the extra coins were granted.
  final Future<bool> Function()? onDoubleCoins;

  /// Shareable code so a friend can play this exact board and beat the time.
  final String? friendCode;

  @override
  State<_LevelCompleteDialog> createState() => _LevelCompleteDialogState();
}

class _LevelCompleteDialogState extends State<_LevelCompleteDialog>
    with TickerProviderStateMixin {
  final GlobalKey _rewardCoinSourceKey = GlobalKey();
  late final ConfettiController _confetti;
  late final AnimationController _scoreController;
  late final AnimationController _rewardPopController;
  final List<Timer> _timers = <Timer>[];
  int _starsShown = 0;
  bool _showPerfect = false;
  bool _doubling = false;
  bool _doubled = false;

  Future<void> _doubleCoins() async {
    final cb = widget.onDoubleCoins;
    if (cb == null || _doubling || _doubled) return;
    setState(() => _doubling = true);
    final ok = await cb();
    if (!mounted) return;
    setState(() {
      _doubling = false;
      _doubled = ok;
    });
    if (ok) {
      AudioService.instance.playSfx('reward_claimed');
      final size = MediaQuery.sizeOf(context);
      unawaited(
        launchCoinFlyAnimation(
          context: context,
          sourceKey: _rewardCoinSourceKey,
          sourceGlobalPosition: Offset(size.width / 2, size.height * 0.56),
          targetKey: widget.coinTargetKey ?? CurrencyBarTargets.activeCoinKey,
          coinCount: 5,
        ),
      );
    }
  }

  Future<void> _copyFriendCode() async {
    final code = widget.friendCode;
    if (code == null) return;
    await Clipboard.setData(ClipboardData(text: code));
    AudioService.instance.playSfx('button_tap');
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Code $code copied! Send it to a friend.',
            style: AppTextStyles.lilita(fontSize: 13.5, color: AppColors.white),
          ),
          backgroundColor: AppColors.purplePrimary,
          duration: const Duration(milliseconds: 1800),
        ),
      );
  }

  @override
  void initState() {
    super.initState();
    _confetti = ConfettiController(
      duration: const Duration(milliseconds: 1500),
    );
    _scoreController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
    _rewardPopController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final reduce = AppAnimations.reduceMotion(context);
      final stepMs = reduce ? 110 : 210;

      if (reduce) {
        _scoreController.duration = const Duration(milliseconds: 320);
        _rewardPopController.duration = const Duration(milliseconds: 220);
      }

      for (var i = 0; i < widget.stars; i++) {
        _timers.add(
          Timer(Duration(milliseconds: 120 + i * stepMs), () {
            if (!mounted) return;
            setState(() => _starsShown = i + 1);
            AudioService.instance.playStarPop(i);
          }),
        );
      }
      if (widget.stars >= 3) {
        _timers.add(
          Timer(Duration(milliseconds: 160 + 3 * stepMs), () {
            if (!mounted) return;
            setState(() => _showPerfect = true);
            HapticFeedback.mediumImpact();
            _confetti.play();
          }),
        );
      }

      _timers.add(
        Timer(Duration(milliseconds: reduce ? 140 : 220), () {
          if (mounted) _scoreController.forward(from: 0);
        }),
      );

      _timers.add(
        Timer(Duration(milliseconds: reduce ? 200 : 380), () {
          if (!mounted) return;
          _rewardPopController.forward(from: 0);
          _confetti.play();
        }),
      );

      _timers.add(
        Timer(Duration(milliseconds: reduce ? 280 : 540), () {
          if (!mounted) return;
          final target =
              widget.coinTargetKey ?? CurrencyBarTargets.activeCoinKey;
          final size = MediaQuery.sizeOf(context);
          unawaited(
            launchCoinFlyAnimation(
              context: context,
              sourceKey: _rewardCoinSourceKey,
              sourceGlobalPosition: Offset(size.width / 2, size.height * 0.56),
              targetKey: target,
              coinCount: 5,
              onFirstLand: widget.onCoinsLanded,
            ),
          );
        }),
      );
    });
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    _confetti.dispose();
    _scoreController.dispose();
    _rewardPopController.dispose();
    super.dispose();
  }

  String _formatSpacedScore(int value) {
    final s = value.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      final idxFromEnd = s.length - i;
      buf.write(s[i]);
      if (idxFromEnd > 1 && idxFromEnd % 3 == 1) {
        buf.write(' ');
      }
    }
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    final rewardScale = Tween<double>(begin: 0.72, end: 1.0).animate(
      CurvedAnimation(parent: _rewardPopController, curve: Curves.easeOutBack),
    );
    final reduce = AppAnimations.reduceMotion(context);

    final levelInfo = LevelDisplayInfo.resolve(
      levelNumber: widget.levelNumber,
      mode: widget.mode,
      isDaily: widget.isDaily,
    );

    return Stack(
      alignment: Alignment.center,
      children: [
        RibbonDialog(
          title: 'COMPLETE',
          levelLabel: levelInfo.primaryLabel,
          topArtwork: OptionalLottie(
            assetPath: 'assets/lottie/star_pop.json',
            width: 156,
            height: 70,
            fallback: _AnimatedStarRow(
              visibleCount: _starsShown,
              earnedStars: widget.stars,
            ),
          ),
          topArtworkOverlap: 18,
          cardBorderColor: AppColors.purpleBorder,
          cardEdgeColor: AppColors.dialogShadowEdge,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('SCORE', style: AppTextStyles.scoreLabel),
              const SizedBox(height: 5),
              Container(
                width: 156,
                padding: const EdgeInsets.symmetric(
                  vertical: 5,
                  horizontal: 14,
                ),
                decoration: BoxDecoration(
                  color: AppColors.cyanScorePill,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: AnimatedBuilder(
                  animation: _scoreController,
                  builder: (context, _) {
                    final v =
                        (widget.score *
                                Curves.easeOutCubic.transform(
                                  _scoreController.value,
                                ))
                            .round();
                    return Text(
                      _formatSpacedScore(v),
                      textAlign: TextAlign.center,
                      style: AppTextStyles.scoreValue,
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              Text('REWARD', style: AppTextStyles.scoreLabel),
              const SizedBox(height: 6),
              ScaleTransition(
                scale: rewardScale,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    KeyedSubtree(
                      key: _rewardCoinSourceKey,
                      child: const CoinStackArtwork(size: 38),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '+${_doubled ? widget.coinReward * 2 : widget.coinReward}',
                      style: AppTextStyles.scoreValue,
                    ),
                  ],
                ),
              ),
              if (widget.onDoubleCoins != null) ...[
                const SizedBox(height: 10),
                GameButton(
                  label: _doubled
                      ? 'DOUBLED!'
                      : (_doubling ? 'AD...' : '2× COINS'),
                  width: 168,
                  height: 38,
                  fontSize: 15,
                  variant: _doubled
                      ? GameButtonVariant.green
                      : GameButtonVariant.adPink,
                  icon: _doubled
                      ? null
                      : const Icon(
                          Icons.ondemand_video_rounded,
                          color: AppColors.white,
                          size: 17,
                        ),
                  enabled: !_doubling && !_doubled,
                  onPressed: _doubleCoins,
                ),
              ],
            ],
          ),
          actions: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GameButton(
                label: context.l10n.dialogOk,
                width: 120,
                height: 42,
                fontSize: 20,
                variant: GameButtonVariant.purple,
                onPressed: () => Navigator.of(context).pop(true),
              ),
              if (widget.friendCode != null) ...[
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: _copyFriendCode,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.group_add_rounded,
                        size: 17,
                        color: AppColors.purplePrimary,
                      ),
                      const SizedBox(width: 5),
                      Text('CHALLENGE A FRIEND', style: AppTextStyles.textLink),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        // 3-star "PERFECT!" stamp.
        Positioned(
          top: 40,
          child: IgnorePointer(
            child: AnimatedScale(
              scale: _showPerfect ? 1.0 : 0.0,
              duration: AppAnimations.simplified(
                context,
                const Duration(milliseconds: 420),
                reduced: const Duration(milliseconds: 160),
              ),
              curve: Curves.elasticOut,
              child: Transform.rotate(
                angle: -0.12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.goldTileTop, AppColors.goldTileBottom],
                    ),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.white, width: 2.5),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x40141B34),
                        offset: Offset(0, 3),
                        blurRadius: 6,
                      ),
                    ],
                  ),
                  child: OutlinedArcadeText(
                    'PERFECT!',
                    style: AppTextStyles.lilita(
                      fontSize: 20,
                      color: AppColors.white,
                      letterSpacing: 1.2,
                    ),
                    strokeColor: AppColors.purplePrizeStroke,
                    strokeWidth: 3.0,
                    shadowColor: AppColors.purplePrizeStroke,
                    shadowOffset: const Offset(0, 1.5),
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: 90,
          child: IgnorePointer(
            child: OptionalLottie(
              assetPath: 'assets/lottie/confetti.json',
              width: 240,
              height: 240,
              fallback: ValueListenableBuilder<bool>(
                valueListenable:
                    PerformanceService.instance.lowPerformanceNotifier,
                builder: (context, lowPerf, _) {
                  return ConfettiWidget(
                    confettiController: _confetti,
                    blastDirection: -math.pi / 2,
                    blastDirectionality: BlastDirectionality.explosive,
                    emissionFrequency: 0.08,
                    numberOfParticles: (lowPerf || reduce) ? 8 : 20,
                    gravity: 0.25,
                    colors: const [
                      AppColors.goldTileTop,
                      AppColors.pinkRibbonTop,
                      AppColors.cyanTileTop,
                      AppColors.limePrimary,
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

class _AnimatedStarRow extends StatelessWidget {
  const _AnimatedStarRow({
    required this.visibleCount,
    required this.earnedStars,
  });

  final int visibleCount;
  final int earnedStars;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 156,
      height: 70,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Positioned(
            left: 10,
            bottom: 4,
            child: _PopStar(
              earned: earnedStars >= 1,
              visible: visibleCount >= 1,
              angle: -0.14,
              size: 44,
            ),
          ),
          Positioned(
            right: 10,
            bottom: 4,
            child: _PopStar(
              earned: earnedStars >= 3,
              visible: visibleCount >= 3,
              angle: 0.14,
              size: 44,
            ),
          ),
          Positioned(
            bottom: 12,
            child: _PopStar(
              earned: earnedStars >= 2,
              visible: visibleCount >= 2,
              angle: 0,
              size: 56,
            ),
          ),
        ],
      ),
    );
  }
}

class _PopStar extends StatelessWidget {
  const _PopStar({
    required this.earned,
    required this.visible,
    required this.angle,
    required this.size,
  });

  final bool earned;
  final bool visible;
  final double angle;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (!earned) {
      return Transform.rotate(
        angle: angle,
        child: StarArtwork(size: size, gold: false),
      );
    }

    return AnimatedScale(
      scale: visible ? 1.0 : 0.0,
      duration: AppAnimations.simplified(
        context,
        const Duration(milliseconds: 360),
        reduced: const Duration(milliseconds: 180),
      ),
      curve: Curves.easeOutBack,
      child: Transform.rotate(
        angle: angle,
        child: StarArtwork(size: size, gold: true),
      ),
    );
  }
}
