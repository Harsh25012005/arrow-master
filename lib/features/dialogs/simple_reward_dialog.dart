import 'package:flutter/material.dart';

import '../../core/services/audio_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/game_button.dart';
import '../../core/widgets/ribbon_dialog.dart';

/// Small ribbon popup for one-off celebrations (crown earned, event complete,
/// friend challenge result, spin prize, rush result...).
Future<void> showSimpleRewardDialog({
  required BuildContext context,
  required String title,
  required Widget artwork,
  required String message,
  String? subLabel,
  String buttonLabel = 'AWESOME',
  String sound = 'reward_claimed',
}) {
  AudioService.instance.playSfx(sound);
  return showRibbonDialog<void>(
    context: context,
    elasticEnter: true,
    builder: (ctx) => RibbonDialog(
      title: title,
      levelLabel: subLabel,
      topArtwork: artwork,
      cardBorderColor: AppColors.purpleBorder,
      cardEdgeColor: AppColors.dialogShadowEdge,
      content: Text(
        message,
        textAlign: TextAlign.center,
        style: AppTextStyles.dialogBody,
      ),
      actions: GameButton(
        label: buttonLabel,
        width: 160,
        height: 44,
        variant: GameButtonVariant.green,
        onPressed: () => Navigator.of(ctx).pop(),
      ),
    ),
  );
}

/// Gold crown artwork used for Shape mastery.
class CrownArtwork extends StatelessWidget {
  const CrownArtwork({super.key, this.size = 56, this.dim = false});

  final double size;

  /// Greyed-out crown for shapes not mastered yet.
  final bool dim;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * 0.78,
      child: CustomPaint(painter: _CrownPainter(dim: dim)),
    );
  }
}

class _CrownPainter extends CustomPainter {
  const _CrownPainter({required this.dim});

  final bool dim;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final crown = Path()
      ..moveTo(w * 0.10, h * 0.88)
      ..lineTo(w * 0.06, h * 0.28)
      ..lineTo(w * 0.30, h * 0.52)
      ..lineTo(w * 0.50, h * 0.12)
      ..lineTo(w * 0.70, h * 0.52)
      ..lineTo(w * 0.94, h * 0.28)
      ..lineTo(w * 0.90, h * 0.88)
      ..close();
    final outline = Paint()
      ..color = dim ? const Color(0xFFB9C4D6) : AppColors.purplePrizeStroke
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.07).clamp(1.5, 4.0)
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(crown, outline);
    canvas.drawPath(
      crown,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dim
              ? const [Color(0xFFEEF1F6), Color(0xFFD9E0EC)]
              : const [AppColors.goldKeyTop, AppColors.goldKeyBottom],
        ).createShader(Offset.zero & size),
    );
    for (final x in [0.06, 0.50, 0.94]) {
      final y = x == 0.50 ? 0.12 : 0.28;
      canvas.drawCircle(
        Offset(w * x, h * y),
        w * 0.07,
        Paint()..color = dim ? const Color(0xFFD9E0EC) : AppColors.pinkHintBtn,
      );
    }
    canvas.drawRect(
      Rect.fromLTWH(w * 0.14, h * 0.70, w * 0.72, h * 0.07),
      Paint()..color = AppColors.white.withValues(alpha: dim ? 0.5 : 0.7),
    );
  }

  @override
  bool shouldRepaint(covariant _CrownPainter old) => old.dim != dim;
}
