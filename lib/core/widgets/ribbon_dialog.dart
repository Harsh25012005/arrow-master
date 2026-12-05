import 'package:flutter/material.dart';

import '../services/audio_service.dart';
import '../theme/app_animations.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'ribbon_painter.dart';

/// Shows a [RibbonDialog] via `showGeneralDialog` with backdrop dim/blur,
/// scale 0.8 -> 1.0 + fade-in animation, and optional soft shake on failure.
Future<T?> showRibbonDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = false,
  bool playShakeOnEnter = false,
  bool elasticEnter = true,
}) {
  AudioService.instance.playSfx('dialog_open');
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: 'Dialog',
    barrierColor: AppColors.inkNavy.withValues(alpha: 0.48),
    transitionDuration: AppAnimations.simplified(
      context,
      AppDurations.dialogIn,
      reduced: const Duration(milliseconds: 140),
    ),
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      return builder(dialogContext);
    },
    transitionBuilder: (dialogContext, animation, secondaryAnimation, child) {
      final reduce = AppAnimations.reduceMotion(dialogContext);
      if (reduce) {
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.92, end: 1.0).animate(animation),
            child: child,
          ),
        );
      }

      final curved = CurvedAnimation(
        parent: animation,
        curve: elasticEnter ? AppCurves.dialogPop : Curves.easeOutCubic,
        reverseCurve: Curves.easeIn,
      );

      return FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.8, end: 1.0).animate(curved),
          child: playShakeOnEnter
              ? _DropShakeTransition(animation: animation, child: child)
              : child,
        ),
      );
    },
  ).whenComplete(() {
    AudioService.instance.playSfx('dialog_close');
  });
}

class _DropShakeTransition extends StatelessWidget {
  const _DropShakeTransition({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final v = animation.value;
        final dropY = (1.0 - v) * -28.0;
        final shake = v > 0.65 && v < 1.0
            ? ((v - 0.65) * 40).abs() % 2 < 1
                ? 4.0 * (1.0 - v)
                : -4.0 * (1.0 - v)
            : 0.0;
        return Transform.translate(offset: Offset(shake, dropY), child: child);
      },
    );
  }
}

/// Reusable white purple-bordered dialog card topped with a pink folded-tail
/// ribbon and optional star row or decorative header artwork (chest / coins).
class RibbonDialog extends StatefulWidget {
  const RibbonDialog({
    super.key,
    required this.title,
    required this.content,
    required this.actions,
    this.levelLabel,
    this.topArtwork,
    this.maxWidth = 290,
    this.cardBorderColor = AppColors.purplePrimary,
    this.cardEdgeColor = AppColors.purplePrimary,
    this.cardRadius = 20,
    this.ribbonWidth = 264,
    this.topArtworkOverlap = 18,
  });

  final String title;
  final String? levelLabel;
  final Widget? topArtwork;
  final Widget content;
  final Widget actions;
  final double maxWidth;
  final Color cardBorderColor;
  final Color cardEdgeColor;
  final double cardRadius;
  final double ribbonWidth;
  final double topArtworkOverlap;

  @override
  State<RibbonDialog> createState() => _RibbonDialogState();
}

class _RibbonDialogState extends State<RibbonDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ribbonController;

  @override
  void initState() {
    super.initState();
    _ribbonController = AnimationController(
      vsync: this,
      duration: AppDurations.ribbonSlide,
    )..forward();
  }

  @override
  void dispose() {
    _ribbonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.sizeOf(context).width;
    final cardW = widget.maxWidth.clamp(240.0, screenW - 36);
    final ribbonW = (widget.ribbonWidth).clamp(210.0, screenW - 24);
    final hasLevel = widget.levelLabel != null;
    final ribbonH = hasLevel ? 64.0 : 58.0;
    final reduce = AppAnimations.reduceMotion(context);

    return Center(
      child: Material(
        color: Colors.transparent,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: SizedBox(
            width: ribbonW > cardW ? ribbonW : cardW,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.topArtwork != null)
                  Transform.translate(
                    offset: Offset(0, widget.topArtworkOverlap),
                    child: widget.topArtwork!,
                  ),
                Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.topCenter,
                  children: [
                    // White bordered card with 3D bottom edge
                    Padding(
                      padding: EdgeInsets.only(top: ribbonH * 0.44),
                      child: Container(
                        width: cardW,
                        decoration: BoxDecoration(
                          color: widget.cardEdgeColor,
                          borderRadius: BorderRadius.circular(widget.cardRadius),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x26141B34),
                              offset: Offset(0, 10),
                              blurRadius: 20,
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.only(bottom: 4.5),
                        child: Container(
                          width: cardW,
                          padding: EdgeInsets.fromLTRB(
                            18,
                            ribbonH * 0.62 + 16,
                            18,
                            20,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(widget.cardRadius),
                            border: Border.all(
                              color: widget.cardBorderColor,
                              width: 2.5,
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              widget.content,
                              const SizedBox(height: 18),
                              widget.actions,
                            ],
                          ),
                        ),
                      ),
                    ),
                    // Animated pink folded ribbon
                    AnimatedBuilder(
                      animation: _ribbonController,
                      builder: (context, child) {
                        final t = reduce ? 1.0 : _ribbonController.value;
                        final dy = (1.0 - Curves.easeOutBack.transform(t)) * -10.0;
                        return Transform.translate(
                          offset: Offset(0, dy),
                          child: child,
                        );
                      },
                      child: SizedBox(
                        width: ribbonW,
                        height: ribbonH,
                        child: Stack(
                          alignment: Alignment.topCenter,
                          children: [
                            CustomPaint(
                              size: Size(ribbonW, ribbonH),
                              painter: PinkRibbonPainter(hasLevelTag: hasLevel),
                            ),
                            SizedBox(
                              width: ribbonW * 0.66,
                              height: ribbonH * (hasLevel ? 0.78 : 0.74),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (widget.levelLabel != null)
                                    Text(
                                      widget.levelLabel!,
                                      style: AppTextStyles.ribbonLevelTag,
                                    ),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: OutlinedArcadeText(
                                      widget.title,
                                      style: AppTextStyles.ribbonTitle,
                                      strokeColor: AppColors.pinkRibbonFold,
                                      strokeWidth: 2.8,
                                      shadowColor: AppColors.pinkRibbonFold,
                                      shadowOffset: const Offset(0, 1.5),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

