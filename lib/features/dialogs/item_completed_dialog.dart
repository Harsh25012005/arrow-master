import 'dart:math' as math;

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';

import '../../core/services/audio_service.dart';
import '../../core/services/haptic_service.dart';
import '../../core/services/performance_service.dart';
import '../../core/theme/app_animations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/game_button.dart';
import '../../core/widgets/ribbon_dialog.dart';
import '../game/data/world_catalog.dart';

/// Full-color Item Completed reveal shown upon clearing the 4th level of an Item.
/// Transitions the vector silhouette into vibrant object colors with sparkles.
Future<void> showItemCompletedDialog({
  required BuildContext context,
  required ItemDef item,
}) {
  AudioService.instance.playSfx('reward_claimed');
  HapticService.instance.heavy();
  return showRibbonDialog<void>(
    context: context,
    elasticEnter: true,
    builder: (ctx) => _ItemCompletedDialog(item: item),
  );
}

class _ItemCompletedDialog extends StatefulWidget {
  const _ItemCompletedDialog({required this.item});

  final ItemDef item;

  @override
  State<_ItemCompletedDialog> createState() => _ItemCompletedDialogState();
}

class _ItemCompletedDialogState extends State<_ItemCompletedDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _revealController;
  late final ConfettiController _confetti;

  @override
  void initState() {
    super.initState();
    _revealController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
    _confetti = ConfettiController(
      duration: const Duration(milliseconds: 1400),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _confetti.play();
    });
  }

  @override
  void dispose() {
    _revealController.dispose();
    _confetti.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = AppAnimations.reduceMotion(context);
    final cat = CategoryCatalog.categoryForIndex(widget.item.categoryIndex);

    return Stack(
      alignment: Alignment.center,
      children: [
        RibbonDialog(
          title: 'ITEM COMPLETED',
          levelLabel: '${cat.name.toUpperCase()}  •  4 / 4',
          cardBorderColor: AppColors.limePrimary,
          cardEdgeColor: AppColors.limeBottom,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 148,
                height: 148,
                child: AnimatedBuilder(
                  animation: _revealController,
                  builder: (context, _) {
                    final p = reduce
                        ? 1.0
                        : Curves.easeOutBack.transform(_revealController.value);
                    final showColor = reduce || _revealController.value >= 0.35;
                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 128,
                          height: 128,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                widget.item.primaryColor.withValues(
                                  alpha: 0.16,
                                ),
                                widget.item.accentColor.withValues(alpha: 0.22),
                              ],
                            ),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.goldKeyTop,
                              width: 3.0,
                            ),
                          ),
                        ),
                        Transform.scale(
                          scale: 0.72 + 0.28 * p,
                          child: SizedBox(
                            width: 102,
                            height: 102,
                            child: CustomPaint(
                              painter: ItemVectorPainter(
                                layers: widget.item.layers,
                                aspectRatio: widget.item.aspectRatio,
                                fullColor: showColor,
                              ),
                            ),
                          ),
                        ),
                        if (showColor)
                          const Positioned(
                            top: 8,
                            right: 12,
                            child: Icon(
                              Icons.auto_awesome_rounded,
                              size: 24,
                              color: AppColors.goldKeyTop,
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.item.name.toUpperCase(),
                style: AppTextStyles.lilita(
                  fontSize: 24,
                  color: AppColors.purpleDeep,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Full Color Unlocked!',
                style: AppTextStyles.dialogBody.copyWith(fontSize: 13.5),
              ),
            ],
          ),
          actions: GameButton(
            label: 'AWESOME',
            width: 148,
            height: 44,
            fontSize: 19,
            variant: GameButtonVariant.green,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        Positioned(
          top: 90,
          child: IgnorePointer(
            child: ValueListenableBuilder<bool>(
              valueListenable:
                  PerformanceService.instance.lowPerformanceNotifier,
              builder: (context, lowPerf, _) {
                return ConfettiWidget(
                  confettiController: _confetti,
                  blastDirection: -math.pi / 2,
                  blastDirectionality: BlastDirectionality.explosive,
                  emissionFrequency: 0.08,
                  numberOfParticles: (lowPerf || reduce) ? 6 : 18,
                  gravity: 0.25,
                  colors: [
                    widget.item.primaryColor,
                    widget.item.accentColor,
                    AppColors.goldTileTop,
                    AppColors.limePrimary,
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
