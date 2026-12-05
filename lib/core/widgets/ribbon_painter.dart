import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Paints the pink folded-tail ribbon header seen across all dialog modals
/// (COMPLETE, FAILED!, PAUSED, RESTART LEVEL?, LEAVE GAME?, PRIZE CLAIMED!,
/// REWARD CLAIMED), matching `31:2777` in Figma.
class PinkRibbonPainter extends CustomPainter {
  const PinkRibbonPainter({this.hasLevelTag = false});

  final bool hasLevelTag;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final bodyW = w * 0.68;
    final bodyH = hasLevelTag ? h * 0.78 : h * 0.74;
    final bodyLeft = (w - bodyW) / 2;
    final bodyRight = bodyLeft + bodyW;

    final tailW = w * 0.23;
    final tailH = h * 0.66;
    final tailTop = h * 0.24;

    // Soft lavender drop shadow beneath entire ribbon
    void drawRibbonLayer(Offset offset, Color? overrideColor) {
      // Left tail
      final leftTail = Path()
        ..moveTo(offset.dx + tailW * 0.16, offset.dy + tailTop)
        ..lineTo(offset.dx + bodyLeft + w * 0.04, offset.dy + tailTop)
        ..lineTo(offset.dx + bodyLeft + w * 0.04, offset.dy + tailTop + tailH)
        ..lineTo(offset.dx + tailW * 0.16, offset.dy + tailTop + tailH)
        ..quadraticBezierTo(
          offset.dx,
          offset.dy + tailTop + tailH,
          offset.dx + tailW * 0.06,
          offset.dy + tailTop + tailH * 0.84,
        )
        ..lineTo(offset.dx + tailW * 0.36, offset.dy + tailTop + tailH * 0.50)
        ..lineTo(offset.dx + tailW * 0.06, offset.dy + tailTop + tailH * 0.16)
        ..quadraticBezierTo(
          offset.dx,
          offset.dy + tailTop,
          offset.dx + tailW * 0.16,
          offset.dy + tailTop,
        )
        ..close();

      // Right tail
      final rightStart = w - tailW * 0.16;
      final rightTail = Path()
        ..moveTo(offset.dx + rightStart, offset.dy + tailTop)
        ..lineTo(offset.dx + bodyRight - w * 0.04, offset.dy + tailTop)
        ..lineTo(offset.dx + bodyRight - w * 0.04, offset.dy + tailTop + tailH)
        ..lineTo(offset.dx + rightStart, offset.dy + tailTop + tailH)
        ..quadraticBezierTo(
          offset.dx + w,
          offset.dy + tailTop + tailH,
          offset.dx + w - tailW * 0.06,
          offset.dy + tailTop + tailH * 0.84,
        )
        ..lineTo(
          offset.dx + w - tailW * 0.36,
          offset.dy + tailTop + tailH * 0.50,
        )
        ..lineTo(
          offset.dx + w - tailW * 0.06,
          offset.dy + tailTop + tailH * 0.16,
        )
        ..quadraticBezierTo(
          offset.dx + w,
          offset.dy + tailTop,
          offset.dx + rightStart,
          offset.dy + tailTop,
        )
        ..close();

      final frontRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(offset.dx + bodyLeft, offset.dy, bodyW, bodyH),
        const Radius.circular(13),
      );

      if (overrideColor != null) {
        final p = Paint()..color = overrideColor;
        canvas.drawPath(leftTail, p);
        canvas.drawPath(rightTail, p);
        canvas.drawRRect(frontRect, p);
        return;
      }

      // Tail bottom depth lip
      canvas.drawPath(
        leftTail.shift(const Offset(0, 2.5)),
        Paint()..color = AppColors.pinkRibbonFold,
      );
      canvas.drawPath(
        rightTail.shift(const Offset(0, 2.5)),
        Paint()..color = AppColors.pinkRibbonFold,
      );

      // Tail gradients + subtle edge stroke
      final tailPaintL = Paint()
        ..shader = AppColors.pinkRibbonTailGradient
            .createShader(Rect.fromLTWH(0, tailTop, tailW, tailH));
      final tailPaintR = Paint()
        ..shader = AppColors.pinkRibbonTailGradient
            .createShader(Rect.fromLTWH(w - tailW, tailTop, tailW, tailH));
      final tailStroke = Paint()
        ..color = AppColors.pinkRibbonTailStroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;

      canvas.drawPath(leftTail, tailPaintL);
      canvas.drawPath(leftTail, tailStroke);
      canvas.drawPath(rightTail, tailPaintR);
      canvas.drawPath(rightTail, tailStroke);

      // Fold shadow triangles connecting tails underneath the front ribbon
      final foldPaint = Paint()..color = AppColors.pinkRibbonFold;
      canvas.drawPath(
        Path()
          ..moveTo(bodyLeft, bodyH - 2)
          ..lineTo(bodyLeft + w * 0.055, bodyH - 2)
          ..lineTo(bodyLeft + w * 0.055, tailTop + tailH)
          ..close(),
        foldPaint,
      );
      canvas.drawPath(
        Path()
          ..moveTo(bodyRight, bodyH - 2)
          ..lineTo(bodyRight - w * 0.055, bodyH - 2)
          ..lineTo(bodyRight - w * 0.055, tailTop + tailH)
          ..close(),
        foldPaint,
      );

      // Front ribbon 3D edge + gradient face
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(bodyLeft, 2.5, bodyW, bodyH),
          const Radius.circular(13),
        ),
        Paint()..color = AppColors.pinkRibbonEdge,
      );
      canvas.drawRRect(
        frontRect,
        Paint()
          ..shader = AppColors.pinkRibbonFrontGradient
              .createShader(Rect.fromLTWH(bodyLeft, 0, bodyW, bodyH)),
      );
    }

    drawRibbonLayer(const Offset(0, 4), AppColors.dialogShadowEdge);
    drawRibbonLayer(Offset.zero, null);
  }

  @override
  bool shouldRepaint(covariant PinkRibbonPainter oldDelegate) =>
      oldDelegate.hasLevelTag != hasLevelTag;
}

/// Cyan ticket-notched banner ("TOP PRIZE", "DAILY REWARDS", "SETTINGS")
/// matching `34:1336` and `31:3230` in Figma.
class CyanTicketBanner extends StatelessWidget {
  const CyanTicketBanner({
    super.key,
    required this.child,
    this.width = 216,
    this.height = 48,
  });

  final Widget child;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height + 5,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          CustomPaint(
            size: Size(width, height + 5),
            painter: _CyanTicketPainter(),
          ),
          SizedBox(
            width: width,
            height: height,
            child: Center(child: child),
          ),
        ],
      ),
    );
  }
}

class _CyanTicketPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height - 5;
    final notch = h * 0.16;

    Path ticketPath(double dy) {
      return Path()
        ..moveTo(9, dy)
        ..lineTo(w - 9, dy)
        ..quadraticBezierTo(w, dy, w, dy + 8)
        ..quadraticBezierTo(w, dy + h * 0.30, w - notch, dy + h * 0.50)
        ..quadraticBezierTo(w, dy + h * 0.70, w, dy + h - 8)
        ..quadraticBezierTo(w, dy + h, w - 9, dy + h)
        ..lineTo(9, dy + h)
        ..quadraticBezierTo(0, dy + h, 0, dy + h - 8)
        ..quadraticBezierTo(0, dy + h * 0.70, notch, dy + h * 0.50)
        ..quadraticBezierTo(0, dy + h * 0.30, 0, dy + 8)
        ..quadraticBezierTo(0, dy, 9, dy)
        ..close();
    }

    canvas.drawPath(
      ticketPath(4.5),
      Paint()..color = const Color(0x26000000),
    );
    final p = ticketPath(0);
    canvas.drawPath(p, Paint()..color = AppColors.cyanBannerFill);
    canvas.drawPath(
      p,
      Paint()
        ..color = AppColors.cyanBannerBorder
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
