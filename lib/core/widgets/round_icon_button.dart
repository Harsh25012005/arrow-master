import 'package:flutter/material.dart';

import '../services/audio_service.dart';
import '../services/haptic_service.dart';
import '../theme/app_animations.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';

enum RoundIconButtonType {
  settings,
  home,
  back,
  forward,
  hint,
  undo,
  restart,
  removeArrow,
  shield,
  showPath,
}

/// Circular 3D arcade button matching Settings (purple), Home (cyan), Back
/// (yellow), and Game helper controls (Hint pink, Undo purple, Restart lime).
class RoundIconButton extends StatefulWidget {
  const RoundIconButton({
    super.key,
    required this.type,
    required this.onPressed,
    this.size,
    this.enabled = true,
  });

  final RoundIconButtonType type;
  final VoidCallback? onPressed;
  final double? size;
  final bool enabled;

  @override
  State<RoundIconButton> createState() => _RoundIconButtonState();
}

class _RoundIconButtonState extends State<RoundIconButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final btnSize = widget.size ?? AppSizes.roundButton(context);
    final palette = _colors();
    final isEnabled = widget.enabled && widget.onPressed != null;
    final reduceMotion = AppAnimations.reduceMotion(context);
    final drop = _pressed && isEnabled ? 2.5 : 0.0;

    final semanticLabel = switch (widget.type) {
      RoundIconButtonType.settings => 'Settings',
      RoundIconButtonType.home => 'Home',
      RoundIconButtonType.back => 'Back',
      RoundIconButtonType.forward => 'Forward',
      RoundIconButtonType.hint => 'Hint',
      RoundIconButtonType.undo => 'Undo',
      RoundIconButtonType.restart => 'Restart',
      RoundIconButtonType.removeArrow => 'Remove arrow',
      RoundIconButtonType.shield => 'Shield',
      RoundIconButtonType.showPath => 'Show path',
    };

    return Semantics(
      button: true,
      enabled: isEnabled,
      label: semanticLabel,
      child: GestureDetector(
        onTapDown: (_) {
        if (isEnabled) setState(() => _pressed = true);
      },
      onTapUp: (_) {
        if (_pressed) setState(() => _pressed = false);
      },
      onTapCancel: () {
        if (_pressed) setState(() => _pressed = false);
      },
      onTap: isEnabled
          ? () {
              HapticService.instance.light();
              AudioService.instance.playSfx('button_tap');
              widget.onPressed?.call();
            }
          : null,
      child: AnimatedScale(
        scale: _pressed && isEnabled && !reduceMotion ? 0.92 : 1.0,
        duration: AppAnimations.orZero(context, AppDurations.buttonPress),
        child: SizedBox(
          width: btnSize,
          height: btnSize + 4,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // 3D bottom lip
              Positioned(
                left: 0,
                right: 0,
                top: 3.5,
                bottom: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: palette.bottom,
                  ),
                ),
              ),
              // Main circle face
              AnimatedPositioned(
                duration: AppAnimations.orZero(context, AppDurations.buttonPress),
                left: 0,
                right: 0,
                top: drop,
                height: btnSize,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: palette.fill,
                    border: Border.all(color: AppColors.white, width: 2.5),
                  ),
                  child: Center(
                    child: _RoundGlyph(
                      type: widget.type,
                      size: btnSize * 0.54,
                      strokeColor: palette.glyphStroke,
                      iconColor: palette.glyphColor,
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
  }

  _RoundPalette _colors() {
    if (!widget.enabled || widget.onPressed == null) {
      return const _RoundPalette(
        fill: AppColors.disabledGrey,
        bottom: AppColors.disabledGreyBottom,
        glyphStroke: AppColors.disabledGreyBottom,
        glyphColor: AppColors.purpleMuted,
      );
    }
    return switch (widget.type) {
      RoundIconButtonType.settings ||
      RoundIconButtonType.undo ||
      RoundIconButtonType.removeArrow => const _RoundPalette(
          fill: AppColors.purpleMedium,
          bottom: AppColors.purpleShadow,
          glyphStroke: AppColors.purpleOutline,
        ),
      RoundIconButtonType.forward => const _RoundPalette(
          fill: AppColors.purplePrimary,
          bottom: AppColors.purpleDeep,
          glyphStroke: AppColors.purpleDeep,
        ),
      RoundIconButtonType.home || RoundIconButtonType.shield =>
        const _RoundPalette(
          fill: AppColors.cyanTileTop,
          bottom: AppColors.cyanHomeShadow,
          glyphStroke: AppColors.cyanHomeStroke,
        ),
      RoundIconButtonType.back => const _RoundPalette(
          fill: AppColors.yellowBackTop,
          bottom: AppColors.yellowBackShadow,
          glyphStroke: AppColors.yellowBackStroke,
        ),
      RoundIconButtonType.hint => const _RoundPalette(
          fill: AppColors.pinkHintBtn,
          bottom: AppColors.pinkHintShadow,
          glyphStroke: AppColors.pinkRibbonFold,
        ),
      RoundIconButtonType.restart || RoundIconButtonType.showPath =>
        const _RoundPalette(
          fill: AppColors.limePrimary,
          bottom: AppColors.limeBottom,
          glyphStroke: AppColors.limeBottom,
        ),
    };
  }
}

class _RoundPalette {
  const _RoundPalette({
    required this.fill,
    required this.bottom,
    required this.glyphStroke,
    this.glyphColor = AppColors.white,
  });

  final Color fill;
  final Color bottom;
  final Color glyphStroke;
  final Color glyphColor;
}

class _RoundGlyph extends StatelessWidget {
  const _RoundGlyph({
    required this.type,
    required this.size,
    required this.strokeColor,
    required this.iconColor,
  });

  final RoundIconButtonType type;
  final double size;
  final Color strokeColor;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final icon = switch (type) {
      RoundIconButtonType.settings => Icons.settings_rounded,
      RoundIconButtonType.home => Icons.home_rounded,
      RoundIconButtonType.back => Icons.arrow_back_rounded,
      RoundIconButtonType.forward => Icons.arrow_forward_rounded,
      RoundIconButtonType.hint => Icons.lightbulb_outline_rounded,
      RoundIconButtonType.undo => Icons.undo_rounded,
      RoundIconButtonType.restart => Icons.refresh_rounded,
      RoundIconButtonType.removeArrow => Icons.auto_fix_high_rounded,
      RoundIconButtonType.shield => Icons.shield_rounded,
      RoundIconButtonType.showPath => Icons.route_rounded,
    };

    return Stack(
      alignment: Alignment.center,
      children: [
        Transform.translate(
          offset: const Offset(0, 1.2),
          child: Icon(icon, size: size + 2, color: strokeColor),
        ),
        Icon(icon, size: size, color: iconColor),
      ],
    );
  }
}
