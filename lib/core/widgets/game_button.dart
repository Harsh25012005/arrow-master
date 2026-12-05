import 'package:flutter/material.dart';

import '../services/audio_service.dart';
import '../services/haptic_service.dart';
import '../theme/app_animations.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

enum GameButtonVariant { green, purple, pink, adPink }

/// Tactile 3D pill button with darker bottom bezel, white outline, subtle
/// diagonal shine highlight, press-down animation, and optional pulse/shimmer.
class GameButton extends StatefulWidget {
  const GameButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = GameButtonVariant.green,
    this.icon,
    this.trailingIcon,
    this.width,
    this.height = 48,
    this.fontSize,
    this.pulse = false,
    this.shimmer = false,
    this.enabled = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final GameButtonVariant variant;
  final Widget? icon;
  final Widget? trailingIcon;
  final double? width;
  final double height;
  final double? fontSize;
  final bool pulse;
  final bool shimmer;
  final bool enabled;

  @override
  State<GameButton> createState() => _GameButtonState();
}

class _GameButtonState extends State<GameButton>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;
  late final AnimationController _idleController;

  @override
  void initState() {
    super.initState();
    _idleController = AnimationController(
      vsync: this,
      duration: AppDurations.homePulse,
    );
    if (widget.pulse || widget.shimmer) {
      _idleController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant GameButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((widget.pulse || widget.shimmer) && !_idleController.isAnimating) {
      _idleController.repeat();
    } else if (!widget.pulse && !widget.shimmer && _idleController.isAnimating) {
      _idleController.stop();
    }
  }

  @override
  void dispose() {
    _idleController.dispose();
    super.dispose();
  }

  _ButtonPalette _palette() {
    if (!widget.enabled || widget.onPressed == null) {
      return const _ButtonPalette(
        face: AppColors.disabledGrey,
        highlight: Color(0x28FFFFFF),
        bottom: AppColors.disabledGreyBottom,
        textColor: AppColors.white,
        radius: 28,
      );
    }
    return switch (widget.variant) {
      GameButtonVariant.green => const _ButtonPalette(
        face: AppColors.limePrimary,
        highlight: Color(0x4DA6F208),
        bottom: AppColors.limeBottom,
        textColor: AppColors.white,
        radius: 28,
      ),
      GameButtonVariant.purple => const _ButtonPalette(
        face: AppColors.purplePrimary,
        highlight: Color(0x38C286FF),
        bottom: AppColors.purpleDeep,
        textColor: AppColors.white,
        radius: 28,
      ),
      GameButtonVariant.pink => const _ButtonPalette(
        face: AppColors.pinkButtonTop,
        highlight: Color(0x45FFFFFF),
        bottom: AppColors.pinkButtonBottom,
        textColor: AppColors.purpleInk,
        radius: 28,
      ),
      GameButtonVariant.adPink => const _ButtonPalette(
        face: AppColors.pinkAdTop,
        highlight: Color(0x30FFFFFF),
        bottom: AppColors.pinkAdBottom,
        textColor: AppColors.white,
        radius: 13,
      ),
    };
  }

  void _handleTapDown(TapDownDetails _) {
    if (!widget.enabled || widget.onPressed == null) return;
    setState(() => _pressed = true);
  }

  void _handleTapCancel() {
    if (_pressed) setState(() => _pressed = false);
  }

  void _handleTapUp(TapUpDetails _) {
    if (_pressed) setState(() => _pressed = false);
  }

  void _handleTap() {
    if (!widget.enabled || widget.onPressed == null) return;
    HapticService.instance.light();
    AudioService.instance.playSfx('button_tap');
    widget.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final p = _palette();
    final reduceMotion = AppAnimations.reduceMotion(context);
    final pressOffset = _pressed ? 3.5 : 0.0;
    final effectiveWidth = widget.width;

    final body = Semantics(
      button: true,
      enabled: widget.enabled && widget.onPressed != null,
      label: widget.label,
      child: GestureDetector(
        onTapDown: _handleTapDown,
      onTapUp: _handleTapUp,
      onTapCancel: _handleTapCancel,
      onTap: _handleTap,
      child: AnimatedScale(
        scale: _pressed && !reduceMotion ? 0.96 : 1.0,
        duration: AppAnimations.orZero(context, AppDurations.buttonPress),
        curve: Curves.easeOutCubic,
        child: SizedBox(
          width: effectiveWidth,
          height: widget.height + 5,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Bottom 3D bezel + drop shadow
              Positioned(
                left: 0,
                right: 0,
                top: 4.5,
                bottom: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: p.bottom,
                    borderRadius: BorderRadius.circular(p.radius),
                    border: Border.all(color: AppColors.white, width: 2.5),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x26000000),
                        offset: Offset(0, 3),
                        blurRadius: 3,
                      ),
                    ],
                  ),
                ),
              ),
              // Top tactile pill face
              AnimatedPositioned(
                duration: AppAnimations.orZero(context, AppDurations.buttonPress),
                left: 0,
                right: 0,
                top: pressOffset,
                height: widget.height,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(p.radius),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: p.face,
                      borderRadius: BorderRadius.circular(p.radius),
                      border: Border.all(color: AppColors.white, width: 2.5),
                    ),
                    child: CustomPaint(
                      painter: _GlossShinePainter(
                        highlightColor: p.highlight,
                        shimmerProgress:
                            widget.shimmer && !reduceMotion
                                ? _idleController.value
                                : -1,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          mainAxisSize: effectiveWidth == null
                              ? MainAxisSize.min
                              : MainAxisSize.max,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (widget.icon != null) ...[
                              widget.icon!,
                              const SizedBox(width: 8),
                            ],
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  widget.label,
                                  maxLines: 1,
                                  style: AppTextStyles.lilita(
                                    fontSize: widget.fontSize ??
                                        (widget.height >= 46 ? 20 : 17),
                                    color: p.textColor,
                                    letterSpacing: 0.4,
                                    shadows: p.textColor == AppColors.white
                                        ? const [
                                            Shadow(
                                              color: Color(0x2B000000),
                                              offset: Offset(0, 1.5),
                                            ),
                                          ]
                                        : null,
                                  ),
                                ),
                              ),
                            ),
                            if (widget.trailingIcon != null) ...[
                              const SizedBox(width: 6),
                              widget.trailingIcon!,
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    );

    if ((!widget.pulse && !widget.shimmer) || reduceMotion) {
      return body;
    }

    return AnimatedBuilder(
      animation: _idleController,
      builder: (context, child) {
        final t = _idleController.value;
        final breath = widget.pulse
            ? 1.0 + 0.022 * (1.0 - (2 * t - 1).abs())
            : 1.0;
        return Transform.scale(scale: breath, child: body);
      },
    );
  }
}

class _ButtonPalette {
  const _ButtonPalette({
    required this.face,
    required this.highlight,
    required this.bottom,
    required this.textColor,
    required this.radius,
  });

  final Color face;
  final Color highlight;
  final Color bottom;
  final Color textColor;
  final double radius;
}

class _GlossShinePainter extends CustomPainter {
  const _GlossShinePainter({
    required this.highlightColor,
    required this.shimmerProgress,
  });

  final Color highlightColor;
  final double shimmerProgress;

  @override
  void paint(Canvas canvas, Size size) {
    // Diagonal left gloss matching Figma's Subtract shine layer
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 0.66, 0)
      ..lineTo(size.width * 0.48, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = highlightColor);

    if (shimmerProgress >= 0 && shimmerProgress < 0.35) {
      final p = shimmerProgress / 0.35;
      final sx = -size.width * 0.2 + size.width * 1.4 * p;
      final shimmerPath = Path()
        ..moveTo(sx, 0)
        ..lineTo(sx + 26, 0)
        ..lineTo(sx + 6, size.height)
        ..lineTo(sx - 20, size.height)
        ..close();
      canvas.drawPath(
        shimmerPath,
        Paint()..color = AppColors.white.withValues(alpha: 0.28),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GlossShinePainter oldDelegate) =>
      oldDelegate.shimmerProgress != shimmerProgress ||
      oldDelegate.highlightColor != highlightColor;
}
