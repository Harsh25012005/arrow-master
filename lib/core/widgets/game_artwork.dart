import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_text_styles.dart';

/// Single gold coin matching the CurrencyBar coin icon in Figma.
class CoinIcon extends StatelessWidget {
  const CoinIcon({super.key, this.size = 18});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _SingleCoinPainter()),
    );
  }
}

class _SingleCoinPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final rx = size.width * 0.38;
    final ry = size.height * 0.45;

    // White outline halo
    final outlinePaint = Paint()
      ..color = AppColors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.14;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx + size.width * 0.04, cy),
        width: rx * 2,
        height: ry * 2,
      ),
      outlinePaint,
    );

    // 3D orange-red rim offset slightly right/down
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx + size.width * 0.10, cy + size.height * 0.03),
        width: rx * 1.9,
        height: ry * 1.95,
      ),
      Paint()..color = AppColors.coinRim,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx + size.width * 0.06, cy + size.height * 0.08),
        width: rx * 1.6,
        height: ry * 1.75,
      ),
      Paint()..color = AppColors.coinRimDark,
    );

    // Bright yellow front face
    final frontRect = Rect.fromCenter(
      center: Offset(cx - size.width * 0.05, cy),
      width: rx * 1.85,
      height: ry * 1.95,
    );
    canvas.drawOval(frontRect, Paint()..color = AppColors.coinFace);

    // Inner recessed orange oval
    canvas.drawOval(
      Rect.fromCenter(
        center: frontRect.center,
        width: rx * 1.25,
        height: ry * 1.38,
      ),
      Paint()..color = AppColors.coinInner,
    );

    // Highlight crescent on left side
    canvas.drawArc(
      Rect.fromCenter(
        center: frontRect.center,
        width: rx * 1.18,
        height: ry * 1.3,
      ),
      math.pi * 0.65,
      math.pi * 0.7,
      false,
      Paint()
        ..color = AppColors.coinFace.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.07
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Three-coin stack artwork matching Complete, Daily Rewards, and Prize tiles.
class CoinStackArtwork extends StatelessWidget {
  const CoinStackArtwork({
    super.key,
    this.size = 44,
    this.showRays = false,
    this.rayColor = const Color(0x38FFFFFF),
  });

  final double size;
  final bool showRays;
  final Color rayColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _CoinStackPainter(showRays: showRays, rayColor: rayColor),
      ),
    );
  }
}

class _CoinStackPainter extends CustomPainter {
  const _CoinStackPainter({required this.showRays, required this.rayColor});

  final bool showRays;
  final Color rayColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    if (showRays) {
      final rayPaint = Paint()..color = rayColor;
      const count = 8;
      for (var i = 0; i < count; i++) {
        final angle = (i * math.pi * 2 / count) - math.pi / 2;
        final spread = 0.16;
        final r = size.width * 0.50;
        final path = Path()
          ..moveTo(center.dx, center.dy)
          ..lineTo(
            center.dx + math.cos(angle - spread) * r,
            center.dy + math.sin(angle - spread) * r,
          )
          ..lineTo(
            center.dx + math.cos(angle + spread) * r,
            center.dy + math.sin(angle + spread) * r,
          )
          ..close();
        canvas.drawPath(path, rayPaint);
      }
    }

    // Draw 3 layered flat-tilted coins like Figma Group 30 / coin_img
    _drawFlatCoin(
      canvas,
      Offset(size.width * 0.34, size.height * 0.64),
      size.width * 0.22,
      size.height * 0.13,
      tilt: -0.35,
    );
    _drawFlatCoin(
      canvas,
      Offset(size.width * 0.65, size.height * 0.61),
      size.width * 0.22,
      size.height * 0.12,
      tilt: 0.0,
      stackLayers: 2,
    );
    _drawFlatCoin(
      canvas,
      Offset(size.width * 0.49, size.height * 0.40),
      size.width * 0.23,
      size.height * 0.13,
      tilt: 0.08,
      stackLayers: 2,
    );
  }

  void _drawFlatCoin(
    Canvas canvas,
    Offset c,
    double rx,
    double ry, {
    double tilt = 0,
    int stackLayers = 1,
  }) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(tilt);

    for (var l = stackLayers - 1; l >= 0; l--) {
      final dy = l * ry * 0.72;
      // Rim shadow
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(0, dy + ry * 0.42),
          width: rx * 2,
          height: ry * 2,
        ),
        Paint()..color = AppColors.coinRim,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(0, dy + ry * 0.28),
          width: rx * 2,
          height: ry * 2,
        ),
        Paint()..color = AppColors.coinRimDark,
      );
    }

    // Top face
    final topRect = Rect.fromCenter(
      center: Offset.zero,
      width: rx * 2,
      height: ry * 2,
    );
    canvas.drawOval(topRect, Paint()..color = AppColors.coinFace);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: rx * 1.42, height: ry * 1.38),
      Paint()..color = AppColors.coinInner,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CoinStackPainter oldDelegate) =>
      oldDelegate.showRays != showRays || oldDelegate.rayColor != rayColor;
}

/// Faceted pink/magenta gem matching CurrencyBar gem icon.
class GemIcon extends StatelessWidget {
  const GemIcon({super.key, this.size = 18});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _GemPainter()),
    );
  }
}

class _GemPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final topY = h * 0.14;
    final midY = h * 0.41;
    final botY = h * 0.92;
    final cx = w * 0.50;

    final outer = Path()
      ..moveTo(w * 0.24, topY)
      ..lineTo(w * 0.76, topY)
      ..lineTo(w * 0.94, midY)
      ..lineTo(cx, botY)
      ..lineTo(w * 0.06, midY)
      ..close();

    // White outline halo
    canvas.drawPath(
      outer,
      Paint()
        ..color = AppColors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.13
        ..strokeJoin = StrokeJoin.round,
    );

    canvas.drawPath(outer, Paint()..color = AppColors.gemMid);

    // Top center facet
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.50, topY)
        ..lineTo(w * 0.27, midY)
        ..lineTo(w * 0.73, midY)
        ..close(),
      Paint()..color = AppColors.gemTop,
    );

    // Top right light facet
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.50, topY)
        ..lineTo(w * 0.76, topY)
        ..lineTo(w * 0.94, midY)
        ..lineTo(w * 0.73, midY)
        ..close(),
      Paint()..color = AppColors.gemLight,
    );

    // Bottom deep center facet
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.27, midY)
        ..lineTo(w * 0.73, midY)
        ..lineTo(cx, botY)
        ..close(),
      Paint()..color = AppColors.gemDeep,
    );

    // Tiny white specular dot
    canvas.drawCircle(
      Offset(w * 0.70, h * 0.43),
      w * 0.06,
      Paint()..color = AppColors.white,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Golden or used-purple diagonal key matching Prize Machine's key pill.
class KeyIcon extends StatelessWidget {
  const KeyIcon({super.key, this.size = 26, this.active = true});

  final double size;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _KeyPainter(active: active)),
    );
  }
}

class _KeyPainter extends CustomPainter {
  const _KeyPainter({required this.active});

  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final fillPaint = Paint()
      ..shader = active
          ? AppColors.goldKeyGradient.createShader(Rect.fromLTWH(0, 0, w, h))
          : null
      ..color = active ? AppColors.goldTileTop : AppColors.purpleKeyUsed;

    canvas.save();
    canvas.translate(w * 0.5, h * 0.5);
    canvas.rotate(-math.pi / 4);
    canvas.translate(-w * 0.5, -h * 0.5);

    final headCenter = Offset(w * 0.68, h * 0.50);
    final headR = w * 0.24;

    final shape = Path()
      ..addOval(Rect.fromCircle(center: headCenter, radius: headR))
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.14, h * 0.43, w * 0.44, h * 0.14),
          Radius.circular(h * 0.07),
        ),
      )
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.18, h * 0.52, w * 0.10, h * 0.16),
          Radius.circular(h * 0.04),
        ),
      )
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.31, h * 0.52, w * 0.09, h * 0.13),
          Radius.circular(h * 0.04),
        ),
      );

    // Shadow + white outline
    canvas.drawPath(
      shape.shift(Offset(0, h * 0.06)),
      Paint()..color = const Color(0x28000000),
    );
    canvas.drawPath(
      shape,
      Paint()
        ..color = AppColors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.11
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(shape, fillPaint);

    // Inner key hole
    canvas.drawCircle(
      headCenter,
      headR * 0.36,
      Paint()..color = AppColors.white,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _KeyPainter oldDelegate) =>
      oldDelegate.active != active;
}

/// 5-point rounded arcade star (Gold for win, Purple for fail).
class StarArtwork extends StatelessWidget {
  const StarArtwork({super.key, this.size = 48, this.gold = true});

  final double size;
  final bool gold;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _StarPainter(gold: gold)),
    );
  }
}

class _StarPainter extends CustomPainter {
  const _StarPainter({required this.gold});

  final bool gold;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final outerR = size.width * 0.44;
    final innerR = outerR * 0.50;

    final path = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? outerR : innerR;
      final angle = -math.pi / 2 + i * (math.pi / 5);
      final pt = Offset(cx + math.cos(angle) * r, cy + math.sin(angle) * r);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();

    // Thick white outline
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.14
        ..strokeJoin = StrokeJoin.round,
    );

    // Bottom warm shadow lip for gold stars
    if (gold) {
      canvas.drawPath(
        path.shift(Offset(0, size.height * 0.05)),
        Paint()
          ..color = AppColors.goldStarShadow
          ..style = PaintingStyle.fill,
      );
    }

    final fillPaint = Paint()
      ..shader = gold
          ? AppColors.goldStarGradient.createShader(
              Rect.fromLTWH(0, 0, size.width, size.height),
            )
          : null
      ..color = gold ? AppColors.goldTileTop : AppColors.purpleStar;

    canvas.drawPath(path, fillPaint);
  }

  @override
  bool shouldRepaint(covariant _StarPainter oldDelegate) =>
      oldDelegate.gold != gold;
}

/// 3-star cluster displayed above Complete and Failed dialogs.
class StarRowArtwork extends StatelessWidget {
  const StarRowArtwork({super.key, required this.gold, this.visibleCount = 3});

  final bool gold;
  final int visibleCount;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 156,
      height: 70,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _StarGlowPainter(gold: gold)),
          ),
          Positioned(
            left: 10,
            bottom: 4,
            child: Transform.rotate(
              angle: -0.14,
              child: StarArtwork(size: 44, gold: visibleCount >= 1 && gold),
            ),
          ),
          Positioned(
            right: 10,
            bottom: 4,
            child: Transform.rotate(
              angle: 0.14,
              child: StarArtwork(size: 44, gold: visibleCount >= 3 && gold),
            ),
          ),
          Positioned(
            bottom: 12,
            child: StarArtwork(size: 56, gold: visibleCount >= 2 && gold),
          ),
        ],
      ),
    );
  }
}

class _StarGlowPainter extends CustomPainter {
  const _StarGlowPainter({required this.gold});

  final bool gold;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.72);
    final color = gold
        ? AppColors.goldTileTop.withValues(alpha: 0.22)
        : AppColors.goldTileTop.withValues(alpha: 0.14);
    final paint = Paint()
      ..shader = RadialGradient(colors: [color, color.withValues(alpha: 0.0)])
          .createShader(
            Rect.fromCircle(center: center, radius: size.width * 0.65),
          );

    for (var i = 0; i < 5; i++) {
      final angle = -math.pi + 0.35 + i * 0.56;
      const spread = 0.16;
      final r = size.width * 0.68;
      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(
          center.dx + math.cos(angle - spread) * r,
          center.dy + math.sin(angle - spread) * r,
        )
        ..lineTo(
          center.dx + math.cos(angle + spread) * r,
          center.dy + math.sin(angle + spread) * r,
        )
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _StarGlowPainter oldDelegate) =>
      oldDelegate.gold != gold;
}

/// Circular purple gradient emblem with lighter lavender ring border and two
/// chunky rounded-end white opposing arrows (`Home` screen focal mark).
class LogoArrowEmblem extends StatelessWidget {
  const LogoArrowEmblem({super.key, this.size = 148});

  final double size;

  @override
  Widget build(BuildContext context) {
    final ringW = (size * 0.048).clamp(4.0, 8.0);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFBA73FF),
            AppColors.purpleMedium,
            AppColors.purplePrimary,
          ],
        ),
        border: Border.all(color: AppColors.white, width: ringW),
        boxShadow: [
          BoxShadow(
            color: AppColors.purpleShadow.withValues(alpha: 0.36),
            offset: const Offset(0, 7),
            blurRadius: 14,
          ),
          const BoxShadow(
            color: AppColors.purpleDeep,
            offset: Offset(0, 4),
            blurRadius: 0,
          ),
        ],
      ),
      child: ClipOval(child: CustomPaint(painter: _LogoArrowsPainter())),
    );
  }
}

class _LogoArrowsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    void drawFullBleedArrow({
      required bool pointRight,
      required double yCenter,
    }) {
      final stroke = Paint()
        ..color = AppColors.purpleOutline.withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.036
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round;
      final drop = Paint()
        ..color = AppColors.purpleDeep.withValues(alpha: 0.28)
        ..style = PaintingStyle.fill;
      final fill = Paint()
        ..color = AppColors.white
        ..style = PaintingStyle.fill;

      final shaftH = h * 0.138;
      final headHalf = h * 0.205;
      // Tails extend past circle edge so ClipOval cleanly clips them at the ring.
      final outerStart = pointRight ? -w * 0.08 : w * 1.08;
      final neckX = pointRight ? w * 0.55 : w * 0.45;
      final tipX = pointRight ? w * 0.85 : w * 0.15;

      final shaft = RRect.fromRectAndRadius(
        Rect.fromLTRB(
          math.min(outerStart, neckX),
          yCenter - shaftH / 2,
          math.max(outerStart, neckX) + (pointRight ? w * 0.04 : -w * 0.04),
          yCenter + shaftH / 2,
        ),
        Radius.circular(shaftH / 2),
      );

      final head = Path();
      if (pointRight) {
        final baseLeft = neckX - w * 0.03;
        head
          ..moveTo(baseLeft, yCenter - headHalf + h * 0.025)
          ..quadraticBezierTo(
            baseLeft,
            yCenter - headHalf,
            baseLeft + w * 0.038,
            yCenter - headHalf * 0.88,
          )
          ..lineTo(tipX - w * 0.028, yCenter - h * 0.03)
          ..quadraticBezierTo(
            tipX + w * 0.012,
            yCenter,
            tipX - w * 0.028,
            yCenter + h * 0.03,
          )
          ..lineTo(baseLeft + w * 0.038, yCenter + headHalf * 0.88)
          ..quadraticBezierTo(
            baseLeft,
            yCenter + headHalf,
            baseLeft,
            yCenter + headHalf - h * 0.025,
          )
          ..close();
      } else {
        final baseRight = neckX + w * 0.03;
        head
          ..moveTo(baseRight, yCenter - headHalf + h * 0.025)
          ..quadraticBezierTo(
            baseRight,
            yCenter - headHalf,
            baseRight - w * 0.038,
            yCenter - headHalf * 0.88,
          )
          ..lineTo(tipX + w * 0.028, yCenter - h * 0.03)
          ..quadraticBezierTo(
            tipX - w * 0.012,
            yCenter,
            tipX + w * 0.028,
            yCenter + h * 0.03,
          )
          ..lineTo(baseRight - w * 0.038, yCenter + headHalf * 0.88)
          ..quadraticBezierTo(
            baseRight,
            yCenter + headHalf,
            baseRight,
            yCenter + headHalf - h * 0.025,
          )
          ..close();
      }

      final combined = Path.combine(
        PathOperation.union,
        Path()..addRRect(shaft),
        head,
      );
      canvas.drawPath(combined.shift(Offset(0, h * 0.022)), drop);
      canvas.drawPath(combined, stroke);
      canvas.drawPath(combined, fill);
    }

    drawFullBleedArrow(pointRight: true, yCenter: h * 0.345);
    drawFullBleedArrow(pointRight: false, yCenter: h * 0.655);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Complete Home screen circular emblem paired with the curved white-filled,
/// pink-outlined `"ARROW MASTER"` banner arcing directly above it.
class HomeArrowEmblem extends StatelessWidget {
  const HomeArrowEmblem({super.key, required this.circleDiameter});

  final double circleDiameter;

  @override
  Widget build(BuildContext context) {
    final totalW = circleDiameter * 1.48;
    final arcH = circleDiameter * 0.30;
    final totalH = circleDiameter + arcH * 0.56;

    return SizedBox(
      width: totalW,
      height: totalH,
      child: Stack(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.none,
        children: [
          LogoArrowEmblem(size: circleDiameter),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ArchedLogoTitle(
              radius: circleDiameter * 0.57,
              fontSize: (circleDiameter * 0.148).clamp(17.5, 25.5),
            ),
          ),
        ],
      ),
    );
  }
}

/// Arched curved "ARROW MASTER" logo banner shown above the Home circle emblem:
/// crisp white front face, bold magenta-pink outline, and soft purple drop shadow.
class ArchedLogoTitle extends StatelessWidget {
  const ArchedLogoTitle({super.key, this.radius = 96, this.fontSize = 23});

  final double radius;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: radius * 2.42,
      height: radius * 0.82,
      child: CustomPaint(
        painter: _ArchedTitlePainter(radius: radius, fontSize: fontSize),
      ),
    );
  }
}

class _ArchedTitlePainter extends CustomPainter {
  const _ArchedTitlePainter({required this.radius, required this.fontSize});

  final double radius;
  final double fontSize;

  @override
  void paint(Canvas canvas, Size size) {
    const text = 'ARROW MASTER';
    final center = Offset(size.width / 2, radius + fontSize * 0.64);
    const totalArc = 2.04;
    final startAngle = -math.pi / 2 - totalArc / 2;
    final step = totalArc / (text.length - 1);

    for (var i = 0; i < text.length; i++) {
      final ch = text[i];
      if (ch == ' ') continue;
      final angle = startAngle + i * step;
      final pos = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius,
      );

      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(angle + math.pi / 2);

      // Soft purple/pink sticker drop shadow
      _paintChar(
        canvas,
        ch,
        const Offset(0, 2.4),
        AppColors.purpleDeep.withValues(alpha: 0.30),
        isStroke: true,
        strokeWidth: 5.8,
      );
      // Bold magenta-pink outline matching Figma 18:2
      _paintChar(
        canvas,
        ch,
        Offset.zero,
        AppColors.pinkRibbonEdge,
        isStroke: true,
        strokeWidth: 5.4,
      );
      // Crisp white letter front fill
      _paintChar(canvas, ch, Offset.zero, AppColors.white, isStroke: false);

      canvas.restore();
    }
  }

  void _paintChar(
    Canvas canvas,
    String ch,
    Offset offset,
    Color color, {
    required bool isStroke,
    double strokeWidth = 3.0,
  }) {
    final style = AppTextStyles.lilita(fontSize: fontSize, color: color)
        .copyWith(
          foreground: isStroke
              ? (Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = strokeWidth
                  ..strokeJoin = StrokeJoin.round
                  ..strokeCap = StrokeCap.round
                  ..color = color)
              : null,
        );
    final tp = TextPainter(
      text: TextSpan(text: ch, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset(offset.dx - tp.width / 2, offset.dy - tp.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _ArchedTitlePainter oldDelegate) =>
      oldDelegate.radius != radius || oldDelegate.fontSize != fontSize;
}

/// Purple & gold treasure chest (closed or open overflowing with gold coins).
class ChestArtwork extends StatelessWidget {
  const ChestArtwork({
    super.key,
    this.width = 48,
    this.height = 40,
    this.isOpen = false,
  });

  final double width;
  final double height;
  final bool isOpen;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(painter: _ChestPainter(isOpen: isOpen)),
    );
  }
}

class _ChestPainter extends CustomPainter {
  const _ChestPainter({required this.isOpen});

  final bool isOpen;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    if (isOpen) {
      // Open lid tilted up at the back
      final openLid = RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.12, h * 0.04, w * 0.76, h * 0.30),
        Radius.circular(w * 0.12),
      );
      canvas.drawRRect(openLid, Paint()..color = AppColors.chestLidGold);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.18, h * 0.09, w * 0.64, h * 0.18),
          Radius.circular(w * 0.08),
        ),
        Paint()
          ..shader = AppColors.chestLidPurpleGradient.createShader(
            Rect.fromLTWH(0, 0, w, h * 0.32),
          ),
      );

      // Dark interior cavity + coin pile
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.10, h * 0.30, w * 0.80, h * 0.22),
          Radius.circular(w * 0.06),
        ),
        Paint()..color = AppColors.purpleInk,
      );

      const coinOffsets = <Offset>[
        Offset(0.26, 0.39),
        Offset(0.42, 0.35),
        Offset(0.58, 0.36),
        Offset(0.73, 0.40),
        Offset(0.35, 0.44),
        Offset(0.50, 0.43),
        Offset(0.66, 0.44),
      ];
      for (final o in coinOffsets) {
        final cx = w * o.dx;
        final cy = h * o.dy;
        canvas.drawCircle(
          Offset(cx, cy),
          w * 0.085,
          Paint()..color = AppColors.coinRim,
        );
        canvas.drawCircle(
          Offset(cx, cy - h * 0.015),
          w * 0.072,
          Paint()..color = AppColors.coinFace,
        );
      }

      _drawChestBase(canvas, w, h, topY: h * 0.46, baseH: h * 0.50);
      return;
    }

    // Closed chest lid
    final lidPath = Path()
      ..moveTo(w * 0.12, h * 0.06)
      ..quadraticBezierTo(w * 0.50, -h * 0.02, w * 0.88, h * 0.06)
      ..lineTo(w * 0.96, h * 0.44)
      ..lineTo(w * 0.04, h * 0.44)
      ..close();

    canvas.drawPath(
      lidPath,
      Paint()
        ..shader = AppColors.chestLidPurpleGradient.createShader(
          Rect.fromLTWH(0, 0, w, h * 0.46),
        ),
    );
    // Horizontal lid rib lines
    canvas.drawLine(
      Offset(w * 0.12, h * 0.17),
      Offset(w * 0.88, h * 0.17),
      Paint()
        ..color = AppColors.purpleChestStripe
        ..strokeWidth = 1.2,
    );
    canvas.drawLine(
      Offset(w * 0.09, h * 0.30),
      Offset(w * 0.91, h * 0.30),
      Paint()
        ..color = AppColors.purpleChestStripe
        ..strokeWidth = 1.2,
    );
    // Gold lid frame
    canvas.drawPath(
      lidPath,
      Paint()
        ..color = AppColors.chestLidGold
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.075
        ..strokeJoin = StrokeJoin.round,
    );

    _drawChestBase(canvas, w, h, topY: h * 0.43, baseH: h * 0.52);
  }

  void _drawChestBase(
    Canvas canvas,
    double w,
    double h, {
    required double topY,
    required double baseH,
  }) {
    final basePath = Path()
      ..moveTo(w * 0.04, topY)
      ..lineTo(w * 0.96, topY)
      ..lineTo(w * 0.89, topY + baseH)
      ..lineTo(w * 0.11, topY + baseH)
      ..close();

    canvas.drawPath(
      basePath,
      Paint()
        ..shader = AppColors.chestPurpleBodyGradient.createShader(
          Rect.fromLTWH(0, topY, w, baseH),
        ),
    );

    // Subtle horizontal plank line
    canvas.drawLine(
      Offset(w * 0.11, topY + baseH * 0.55),
      Offset(w * 0.89, topY + baseH * 0.55),
      Paint()
        ..color = AppColors.purpleChestStripe
        ..strokeWidth = 1.2,
    );

    // Gold frame
    canvas.drawPath(
      basePath,
      Paint()
        ..shader = AppColors.chestGoldFrameGradient.createShader(
          Rect.fromLTWH(0, topY, w, baseH),
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.085
        ..strokeJoin = StrokeJoin.round,
    );

    // Top gold rim bar
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.02, topY - h * 0.02, w * 0.96, h * 0.09),
        Radius.circular(h * 0.04),
      ),
      Paint()..color = AppColors.chestLidGold,
    );

    // Gold studs along bottom
    for (var i = 0; i < 6; i++) {
      final sx = w * (0.16 + i * 0.136);
      canvas.drawCircle(
        Offset(sx, topY + baseH - h * 0.02),
        w * 0.024,
        Paint()..color = AppColors.chestStudGold,
      );
    }

    // Center padlock clasp
    final lockRect = Rect.fromCenter(
      center: Offset(w * 0.50, topY + h * 0.05),
      width: w * 0.18,
      height: h * 0.18,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        lockRect.shift(Offset(0, h * 0.02)),
        Radius.circular(w * 0.04),
      ),
      Paint()..color = AppColors.chestLockBottom,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(lockRect, Radius.circular(w * 0.04)),
      Paint()..color = AppColors.chestLockTop,
    );
    // Keyhole
    canvas.drawCircle(
      Offset(w * 0.50, lockRect.center.dy - h * 0.01),
      w * 0.024,
      Paint()..color = AppColors.purpleInk,
    );
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(w * 0.50, lockRect.center.dy + h * 0.03),
        width: w * 0.022,
        height: h * 0.045,
      ),
      Paint()..color = AppColors.purpleInk,
    );
  }

  @override
  bool shouldRepaint(covariant _ChestPainter oldDelegate) =>
      oldDelegate.isOpen != isOpen;
}

/// Heart icon with an optional animated fracture state when losing a life.
class HeartIcon extends StatelessWidget {
  const HeartIcon({
    super.key,
    this.size = 24,
    this.filled = true,
    this.cracking = false,
  });

  final double size;
  final bool filled;
  final bool cracking;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _HeartPainter(filled: filled, cracking: cracking),
      ),
    );
  }
}

class _HeartPainter extends CustomPainter {
  const _HeartPainter({required this.filled, required this.cracking});

  final bool filled;
  final bool cracking;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final path = Path()
      ..moveTo(w * 0.50, h * 0.88)
      ..cubicTo(w * 0.12, h * 0.62, w * 0.04, h * 0.34, w * 0.22, h * 0.17)
      ..cubicTo(w * 0.36, h * 0.06, w * 0.48, h * 0.18, w * 0.50, h * 0.27)
      ..cubicTo(w * 0.52, h * 0.18, w * 0.64, h * 0.06, w * 0.78, h * 0.17)
      ..cubicTo(w * 0.96, h * 0.34, w * 0.88, h * 0.62, w * 0.50, h * 0.88)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..color = filled ? AppColors.heartPink : AppColors.toggleOff
        ..style = PaintingStyle.fill,
    );

    if (cracking) {
      final crack = Path()
        ..moveTo(w * 0.50, h * 0.26)
        ..lineTo(w * 0.42, h * 0.45)
        ..lineTo(w * 0.56, h * 0.58)
        ..lineTo(w * 0.46, h * 0.82);
      canvas.drawPath(
        crack,
        Paint()
          ..color = AppColors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.10
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HeartPainter oldDelegate) =>
      oldDelegate.filled != filled || oldDelegate.cracking != cracking;
}

/// Calendar gift badge artwork matching [ChestArtwork] dimensions for the Home
/// screen's Daily shortcut button.
class DailyCalendarArtwork extends StatelessWidget {
  const DailyCalendarArtwork({super.key, this.width = 48, this.height = 38});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(painter: _DailyCalendarPainter()),
    );
  }
}

class _DailyCalendarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.14, h * 0.18, w * 0.72, h * 0.74),
      Radius.circular(w * 0.14),
    );
    canvas.drawRRect(
      bodyRect.shift(Offset(0, h * 0.06)),
      Paint()..color = AppColors.purpleDeep,
    );
    canvas.drawRRect(bodyRect, Paint()..color = AppColors.white);
    canvas.drawRRect(
      bodyRect,
      Paint()
        ..color = AppColors.purplePrimary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );

    final headerRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(w * 0.14, h * 0.18, w * 0.72, h * 0.25),
      topLeft: Radius.circular(w * 0.14),
      topRight: Radius.circular(w * 0.14),
    );
    canvas.drawRRect(
      headerRect,
      Paint()
        ..shader = AppColors.pinkRibbonFrontGradient.createShader(
          headerRect.outerRect,
        ),
    );

    // Calendar rings
    for (final rx in [w * 0.34, w * 0.66]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(rx, h * 0.18),
            width: w * 0.10,
            height: h * 0.20,
          ),
          Radius.circular(w * 0.04),
        ),
        Paint()..color = AppColors.goldTileTop,
      );
    }

    // Center gold star emblem
    final star = StarArtwork(size: h * 0.34);
    final cx = w * 0.50;
    final cy = h * 0.64;
    final r = star.size * 0.50;
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final radius = i.isEven ? r : r * 0.48;
      final a = -math.pi / 2 + i * math.pi / 5;
      final pt = Offset(cx + math.cos(a) * radius, cy + math.sin(a) * radius);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = AppColors.goldTileBottom);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Mystery Gift box artwork used inside Prize Machine's special surprise slot.
class MysteryGiftArtwork extends StatelessWidget {
  const MysteryGiftArtwork({super.key, this.width = 48, this.height = 42});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(painter: _MysteryGiftPainter()),
    );
  }
}

class _MysteryGiftPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final box = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.14, h * 0.34, w * 0.72, h * 0.56),
      Radius.circular(w * 0.10),
    );
    canvas.drawRRect(
      box,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.pinkButtonTop, AppColors.pinkRibbonEdge],
        ).createShader(box.outerRect),
    );

    final lid = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.09, h * 0.20, w * 0.82, h * 0.20),
      Radius.circular(w * 0.08),
    );
    canvas.drawRRect(lid, Paint()..color = AppColors.pinkRibbonTop);

    // Gold vertical & horizontal ribbon
    canvas.drawRect(
      Rect.fromLTWH(w * 0.44, h * 0.20, w * 0.12, h * 0.70),
      Paint()..color = AppColors.goldTileTop,
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.14, h * 0.54, w * 0.72, h * 0.10),
      Paint()..color = AppColors.goldTileTop,
    );

    // Bow loops
    for (final sign in [-1.0, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(w * 0.50 + sign * w * 0.12, h * 0.14),
          width: w * 0.22,
          height: h * 0.14,
        ),
        Paint()
          ..color = AppColors.goldTileTop
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }

    // Center badge with '?'
    final tp = TextPainter(
      text: const TextSpan(
        text: '?',
        style: TextStyle(
          color: AppColors.purpleInk,
          fontWeight: FontWeight.w900,
          fontSize: 15,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.drawCircle(
      Offset(w * 0.50, h * 0.59),
      w * 0.14,
      Paint()..color = AppColors.white,
    );
    tp.paint(canvas, Offset(w * 0.50 - tp.width / 2, h * 0.59 - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Displays `assets/images/logo.png` cleanly preserving aspect ratio, falling
/// back gracefully to [fallback] or [LogoArrowEmblem] if missing.
class BrandLogoImage extends StatelessWidget {
  const BrandLogoImage({
    super.key,
    this.width,
    this.height,
    double? size,
    this.fallback,
  }) : _legacySize = size;

  static const String assetPath = 'assets/images/logo.png';

  final double? width;
  final double? height;
  final double? _legacySize;
  final Widget? fallback;

  @override
  Widget build(BuildContext context) {
    final w = width ?? _legacySize ?? 160.0;
    final h = height ?? _legacySize ?? 160.0;
    return SizedBox(
      width: w,
      height: h,
      child: Image.asset(
        assetPath,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        errorBuilder: (_, _, _) =>
            fallback ?? LogoArrowEmblem(size: math.min(w, h)),
      ),
    );
  }
}

/// Detailed 3D golden trophy/medal icon matching `ChestArtwork` and
/// `DailyCalendarArtwork` outline weight, specular highlights, and shading.
class TrophyMedalArtwork extends StatelessWidget {
  const TrophyMedalArtwork({super.key, this.width = 46, this.height = 36});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(painter: _TrophyMedalPainter()),
    );
  }
}

class _TrophyMedalPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;

    final outline = Paint()
      ..color = AppColors.purplePrizeStroke
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeJoin = StrokeJoin.round;

    // Ground soft shadow
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, h * 0.90),
        width: w * 0.62,
        height: h * 0.14,
      ),
      Paint()..color = const Color(0x33000000),
    );

    // Side handles
    final handleStroke = Paint()
      ..color = AppColors.goldKeyBottom
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    final leftHandle = Rect.fromCenter(
      center: Offset(cx - w * 0.23, h * 0.34),
      width: w * 0.18,
      height: h * 0.30,
    );
    final rightHandle = Rect.fromCenter(
      center: Offset(cx + w * 0.23, h * 0.34),
      width: w * 0.18,
      height: h * 0.30,
    );
    for (final rect in [leftHandle, rightHandle]) {
      canvas.drawOval(
        rect,
        Paint()
          ..color = AppColors.purplePrizeStroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5.4,
      );
      canvas.drawOval(rect, handleStroke);
    }

    // Cup bowl path
    final cup = Path()
      ..moveTo(cx - w * 0.22, h * 0.14)
      ..lineTo(cx + w * 0.22, h * 0.14)
      ..quadraticBezierTo(cx + w * 0.22, h * 0.54, cx + w * 0.06, h * 0.58)
      ..lineTo(cx + w * 0.05, h * 0.72)
      ..lineTo(cx + w * 0.17, h * 0.78)
      ..lineTo(cx + w * 0.19, h * 0.88)
      ..lineTo(cx - w * 0.19, h * 0.88)
      ..lineTo(cx - w * 0.17, h * 0.78)
      ..lineTo(cx - w * 0.05, h * 0.72)
      ..lineTo(cx - w * 0.06, h * 0.58)
      ..quadraticBezierTo(cx - w * 0.22, h * 0.54, cx - w * 0.22, h * 0.14)
      ..close();

    canvas.drawPath(cup, outline);
    final cupFill = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: const <Color>[
          AppColors.goldKeyTop,
          AppColors.chestGoldTop,
          AppColors.goldKeyBottom,
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawPath(cup, cupFill);

    // Top rim highlight bar
    final rimRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx, h * 0.16),
        width: w * 0.48,
        height: h * 0.13,
      ),
      const Radius.circular(6),
    );
    canvas.drawRRect(rimRect, outline);
    canvas.drawRRect(rimRect, Paint()..color = AppColors.chestLidGold);

    // Glossy white shine streak on left side of cup
    canvas.drawLine(
      Offset(cx - w * 0.12, h * 0.25),
      Offset(cx - w * 0.09, h * 0.47),
      Paint()
        ..color = AppColors.white.withValues(alpha: 0.78)
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );

    // Base plate
    final baseRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx, h * 0.83),
        width: w * 0.40,
        height: h * 0.13,
      ),
      const Radius.circular(4),
    );
    canvas.drawRRect(baseRect, outline);
    canvas.drawRRect(baseRect, Paint()..color = AppColors.goldKeyBottom);

    // Small star emblem centered on cup
    final starCenter = Offset(cx + w * 0.01, h * 0.36);
    final starPath = Path();
    const outerR = 5.4;
    const innerR = 2.4;
    for (var i = 0; i < 10; i++) {
      final rad = i.isEven ? outerR : innerR;
      final angle = -math.pi / 2 + i * math.pi / 5;
      final pt = Offset(
        starCenter.dx + math.cos(angle) * rad,
        starCenter.dy + math.sin(angle) * rad,
      );
      if (i == 0) {
        starPath.moveTo(pt.dx, pt.dy);
      } else {
        starPath.lineTo(pt.dx, pt.dy);
      }
    }
    starPath.close();
    canvas.drawPath(starPath, Paint()..color = AppColors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Daily Challenge tile artwork: a pink bullseye target with a purple arrow
/// in the center, painted in the same outlined style as the Prize chest,
/// Daily calendar and Achievements trophy tiles.
class ChallengeTargetArtwork extends StatelessWidget {
  const ChallengeTargetArtwork({super.key, this.width = 46, this.height = 36});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(painter: _ChallengeTargetPainter()),
    );
  }
}

class _ChallengeTargetPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w * 0.46, h * 0.50);
    final r = math.min(w, h) * 0.42;

    // Ground soft shadow
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx, h * 0.93),
        width: w * 0.58,
        height: h * 0.12,
      ),
      Paint()..color = const Color(0x33000000),
    );

    // Outer outline + rings
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = AppColors.purplePrizeStroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2,
    );
    final ringColors = <Color>[
      AppColors.pinkRibbonBottom,
      AppColors.white,
      AppColors.pinkRibbonBottom,
      AppColors.white,
    ];
    for (var i = 0; i < ringColors.length; i++) {
      final rr = r * (1.0 - i * 0.24);
      canvas.drawCircle(
        center,
        rr,
        Paint()
          ..shader =
              (ringColors[i] == AppColors.white
                      ? const RadialGradient(
                          colors: [AppColors.white, Color(0xFFFCE7F8)],
                        )
                      : const RadialGradient(
                          colors: [
                            AppColors.pinkRibbonTop,
                            AppColors.pinkRibbonBottom,
                          ],
                        ))
                  .createShader(Rect.fromCircle(center: center, radius: rr)),
      );
    }
    // Gold bullseye
    canvas.drawCircle(
      center,
      r * 0.20,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.goldKeyTop, AppColors.goldKeyBottom],
        ).createShader(Rect.fromCircle(center: center, radius: r * 0.2)),
    );

    // Glossy shine on the upper-left of the target
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r * 0.82),
      math.pi * 1.05,
      math.pi * 0.35,
      false,
      Paint()
        ..color = AppColors.white.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );

    // Arrow stuck in the bullseye, coming from the upper right
    final tail = Offset(w * 0.96, h * 0.10);
    final tip = center;
    final dir = (tip - tail) / (tip - tail).distance;
    final perp = Offset(-dir.dy, dir.dx);
    final shaftEnd = tip - dir * (r * 0.12);
    final shaftOutline = Paint()
      ..color = AppColors.purplePrizeStroke
      ..strokeWidth = 5.0
      ..strokeCap = StrokeCap.round;
    final shaftFill = Paint()
      ..color = AppColors.purplePrimary
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(tail, shaftEnd, shaftOutline);
    canvas.drawLine(tail, shaftEnd, shaftFill);

    // Fletching (two gold feathers at the tail)
    for (final side in [1.0, -1.0]) {
      final base = tail + dir * (r * 0.30);
      final feather = Path()
        ..moveTo(tail.dx, tail.dy)
        ..lineTo(
          tail.dx + perp.dx * side * r * 0.22,
          tail.dy + perp.dy * side * r * 0.22,
        )
        ..lineTo(
          base.dx + perp.dx * side * r * 0.10,
          base.dy + perp.dy * side * r * 0.10,
        )
        ..lineTo(base.dx, base.dy)
        ..close();
      canvas.drawPath(
        feather,
        Paint()
          ..color = AppColors.purplePrizeStroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.drawPath(feather, Paint()..color = AppColors.goldKeyTop);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Lucky Spin tile artwork: a colourful prize wheel with a gold pointer.
class SpinWheelArtwork extends StatelessWidget {
  const SpinWheelArtwork({super.key, this.width = 46, this.height = 36});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(painter: _SpinWheelTilePainter()),
    );
  }
}

class _SpinWheelTilePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final c = Offset(w * 0.5, h * 0.54);
    final r = math.min(w, h) * 0.40;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(c.dx, h * 0.95),
        width: w * 0.5,
        height: h * 0.10,
      ),
      Paint()..color = const Color(0x33000000),
    );
    const colors = <Color>[
      AppColors.pinkRibbonBottom,
      AppColors.goldTileTop,
      AppColors.purplePrimary,
      AppColors.cyanBannerFill,
      AppColors.pinkRibbonBottom,
      AppColors.goldTileTop,
      AppColors.purplePrimary,
      AppColors.limePrimary,
    ];
    final rect = Rect.fromCircle(center: c, radius: r);
    for (var i = 0; i < colors.length; i++) {
      canvas.drawArc(
        rect,
        -math.pi / 2 + i * math.pi / 4,
        math.pi / 4,
        true,
        Paint()..color = colors[i],
      );
    }
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = AppColors.purplePrizeStroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0,
    );
    canvas.drawCircle(c, r * 0.22, Paint()..color = AppColors.white);
    canvas.drawCircle(
      c,
      r * 0.22,
      Paint()
        ..color = AppColors.purplePrizeStroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    final pointer = Path()
      ..moveTo(c.dx - r * 0.24, c.dy - r - r * 0.18)
      ..lineTo(c.dx + r * 0.24, c.dy - r - r * 0.18)
      ..lineTo(c.dx, c.dy - r + r * 0.30)
      ..close();
    canvas.drawPath(
      pointer,
      Paint()
        ..color = AppColors.purplePrizeStroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(pointer, Paint()..color = AppColors.goldKeyTop);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Rush mode tile artwork: a purple stopwatch with a lightning hand.
class StopwatchArtwork extends StatelessWidget {
  const StopwatchArtwork({super.key, this.width = 46, this.height = 36});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(painter: _StopwatchPainter()),
    );
  }
}

class _StopwatchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final c = Offset(w * 0.5, h * 0.58);
    final r = math.min(w, h) * 0.36;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(c.dx, h * 0.96),
        width: w * 0.46,
        height: h * 0.10,
      ),
      Paint()..color = const Color(0x33000000),
    );
    final outline = Paint()
      ..color = AppColors.purplePrizeStroke
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeJoin = StrokeJoin.round;
    // Crown button + side button.
    final top = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(c.dx, c.dy - r - h * 0.06),
        width: w * 0.16,
        height: h * 0.12,
      ),
      const Radius.circular(3),
    );
    canvas.drawRRect(top, outline);
    canvas.drawRRect(top, Paint()..color = AppColors.goldKeyBottom);
    canvas.drawCircle(c, r, outline);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.purpleOkTop, AppColors.purplePrimary],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    canvas.drawCircle(c, r * 0.74, Paint()..color = AppColors.white);
    for (var i = 0; i < 12; i++) {
      final a = i * math.pi / 6;
      final p1 = c + Offset(math.cos(a), math.sin(a)) * r * 0.62;
      final p2 = c + Offset(math.cos(a), math.sin(a)) * r * 0.70;
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = AppColors.purpleMuted
          ..strokeWidth = 1.2,
      );
    }
    // Lightning-bolt hand.
    final bolt = Path()
      ..moveTo(c.dx + r * 0.10, c.dy - r * 0.58)
      ..lineTo(c.dx - r * 0.20, c.dy + r * 0.06)
      ..lineTo(c.dx + r * 0.02, c.dy + r * 0.06)
      ..lineTo(c.dx - r * 0.10, c.dy + r * 0.58)
      ..lineTo(c.dx + r * 0.24, c.dy - r * 0.10)
      ..lineTo(c.dx + r * 0.02, c.dy - r * 0.10)
      ..close();
    canvas.drawPath(bolt, Paint()..color = AppColors.pinkHintBtn);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Multi-color 3D pennant flag artwork used for level-progress stats on Profile.
class LevelFlagArtwork extends StatelessWidget {
  const LevelFlagArtwork({super.key, this.size = 34});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _LevelFlagPainter()),
    );
  }
}

class _LevelFlagPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final outline = Paint()
      ..color = AppColors.inkNavy
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.06).clamp(1.6, 2.5)
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    // Ground oval shadow
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.34, h * 0.89),
        width: w * 0.42,
        height: h * 0.12,
      ),
      Paint()..color = AppColors.purplePrimary.withValues(alpha: 0.20),
    );

    // Waving cyan/blue pennant flag body
    final flagPath = Path()
      ..moveTo(w * 0.28, h * 0.16)
      ..quadraticBezierTo(w * 0.56, h * 0.10, w * 0.86, h * 0.24)
      ..quadraticBezierTo(w * 0.72, h * 0.36, w * 0.82, h * 0.48)
      ..quadraticBezierTo(w * 0.54, h * 0.44, w * 0.28, h * 0.52)
      ..close();

    canvas.drawPath(
      flagPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.cyanTileTop, AppColors.cyanScoreValue],
        ).createShader(Rect.fromLTWH(w * 0.25, h * 0.10, w * 0.65, h * 0.45)),
    );
    canvas.drawPath(flagPath, outline);

    // Gloss highlight stripe across upper edge of flag
    canvas.drawLine(
      Offset(w * 0.36, h * 0.23),
      Offset(w * 0.66, h * 0.22),
      Paint()
        ..color = AppColors.white.withValues(alpha: 0.75)
        ..strokeWidth = (w * 0.07).clamp(1.8, 2.8)
        ..strokeCap = StrokeCap.round,
    );

    // Metallic pole shaft
    final poleRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.21, h * 0.14, w * 0.11, h * 0.75),
      Radius.circular(w * 0.055),
    );
    canvas.drawRRect(
      poleRect,
      Paint()
        ..shader = const LinearGradient(
          colors: [AppColors.white, AppColors.lavenderSurface],
        ).createShader(poleRect.outerRect),
    );
    canvas.drawRRect(poleRect, outline);

    // Golden finial knob atop pole
    final knobCenter = Offset(w * 0.265, h * 0.13);
    canvas.drawCircle(
      knobCenter,
      w * 0.085,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.3),
          colors: [AppColors.goldStarTop, AppColors.goldStarBottom],
        ).createShader(Rect.fromCircle(center: knobCenter, radius: w * 0.09)),
    );
    canvas.drawCircle(knobCenter, w * 0.085, outline);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Multi-color 3D golden/orange streak flame artwork used on Profile stats.
class StreakFlameArtwork extends StatelessWidget {
  const StreakFlameArtwork({super.key, this.size = 34});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _StreakFlamePainter()),
    );
  }
}

class _StreakFlamePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final outline = Paint()
      ..color = const Color(0xFFB33214)
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.062).clamp(1.6, 2.5)
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    final outerFlame = Path()
      ..moveTo(w * 0.52, h * 0.08)
      ..quadraticBezierTo(w * 0.70, h * 0.26, w * 0.66, h * 0.42)
      ..quadraticBezierTo(w * 0.77, h * 0.36, w * 0.78, h * 0.28)
      ..quadraticBezierTo(w * 0.90, h * 0.50, w * 0.80, h * 0.72)
      ..quadraticBezierTo(w * 0.72, h * 0.90, w * 0.50, h * 0.90)
      ..quadraticBezierTo(w * 0.24, h * 0.90, w * 0.18, h * 0.68)
      ..quadraticBezierTo(w * 0.14, h * 0.46, w * 0.34, h * 0.28)
      ..quadraticBezierTo(w * 0.38, h * 0.20, w * 0.52, h * 0.08)
      ..close();

    canvas.drawPath(
      outerFlame,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.goldStarTop,
            AppColors.goldKeyBottom,
            Color(0xFFFB4A28),
          ],
        ).createShader(Rect.fromLTWH(w * 0.15, h * 0.08, w * 0.72, h * 0.84)),
    );
    canvas.drawPath(outerFlame, outline);

    // Bright yellow inner core flame
    final innerCore = Path()
      ..moveTo(w * 0.50, h * 0.38)
      ..quadraticBezierTo(w * 0.66, h * 0.56, w * 0.62, h * 0.74)
      ..quadraticBezierTo(w * 0.58, h * 0.85, w * 0.50, h * 0.85)
      ..quadraticBezierTo(w * 0.38, h * 0.85, w * 0.36, h * 0.72)
      ..quadraticBezierTo(w * 0.35, h * 0.55, w * 0.50, h * 0.38)
      ..close();
    canvas.drawPath(
      innerCore,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.white, AppColors.goldSplashFace],
        ).createShader(Rect.fromLTWH(w * 0.35, h * 0.38, w * 0.30, h * 0.48)),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

enum StatBadgeKind { flag, star, flame, coin, key, trophy }

/// Clean CustomPainter stat icons displayed inside circular badges on Profile.
class StatBadgeIcon extends StatelessWidget {
  const StatBadgeIcon({super.key, required this.kind, this.size = 24});

  final StatBadgeKind kind;
  final double size;

  @override
  Widget build(BuildContext context) {
    final badgeSz = AppSizes.statBadge(context);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _StatBadgePainter(kind, badgeSz: badgeSz)),
    );
  }
}

class _StatBadgePainter extends CustomPainter {
  _StatBadgePainter(this.kind, {this.badgeSz = 36});

  final StatBadgeKind kind;
  final double badgeSz;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final whiteFill = Paint()..color = AppColors.white;

    switch (kind) {
      case StatBadgeKind.flag:
        canvas.drawLine(
          Offset(w * 0.28, h * 0.18),
          Offset(w * 0.28, h * 0.84),
          Paint()
            ..color = AppColors.white
            ..strokeWidth = 2.6
            ..strokeCap = StrokeCap.round,
        );
        final flag = Path()
          ..moveTo(w * 0.30, h * 0.20)
          ..quadraticBezierTo(w * 0.56, h * 0.12, w * 0.78, h * 0.25)
          ..lineTo(w * 0.74, h * 0.52)
          ..quadraticBezierTo(w * 0.54, h * 0.42, w * 0.30, h * 0.50)
          ..close();
        canvas.drawPath(flag, whiteFill);
      case StatBadgeKind.star:
        final p = Path();
        for (var i = 0; i < 10; i++) {
          final r = i.isEven ? w * 0.38 : w * 0.17;
          final a = -math.pi / 2 + i * math.pi / 5;
          final x = w / 2 + math.cos(a) * r;
          final y = h / 2 + math.sin(a) * r;
          if (i == 0) {
            p.moveTo(x, y);
          } else {
            p.lineTo(x, y);
          }
        }
        p.close();
        canvas.drawPath(p, whiteFill);
      case StatBadgeKind.flame:
        final p = Path()
          ..moveTo(w * 0.50, h * 0.14)
          ..quadraticBezierTo(w * 0.82, h * 0.42, w * 0.74, h * 0.68)
          ..quadraticBezierTo(w * 0.68, h * 0.86, w * 0.50, h * 0.86)
          ..quadraticBezierTo(w * 0.30, h * 0.86, w * 0.26, h * 0.66)
          ..quadraticBezierTo(w * 0.22, h * 0.46, w * 0.40, h * 0.34)
          ..quadraticBezierTo(w * 0.44, h * 0.22, w * 0.50, h * 0.14)
          ..close();
        canvas.drawPath(p, whiteFill);
        canvas.drawCircle(
          Offset(w * 0.50, h * 0.66),
          w * 0.11,
          Paint()..color = const Color(0x55FF7A18),
        );
      case StatBadgeKind.coin:
        canvas.drawCircle(Offset(w * 0.50, h * 0.50), w * 0.34, whiteFill);
        canvas.drawCircle(
          Offset(w * 0.50, h * 0.50),
          w * 0.21,
          Paint()
            ..color = const Color(0x66D97706)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
      case StatBadgeKind.key:
        canvas.drawCircle(
          Offset(w * 0.32, h * 0.44),
          w * 0.17,
          Paint()
            ..color = AppColors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6,
        );
        canvas.drawLine(
          Offset(w * 0.46, h * 0.48),
          Offset(w * 0.80, h * 0.68),
          Paint()
            ..color = AppColors.white
            ..strokeWidth = 2.8
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawLine(
          Offset(w * 0.68, h * 0.61),
          Offset(w * 0.62, h * 0.74),
          Paint()
            ..color = AppColors.white
            ..strokeWidth = 2.6
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawLine(
          Offset(w * 0.78, h * 0.67),
          Offset(w * 0.72, h * 0.79),
          Paint()
            ..color = AppColors.white
            ..strokeWidth = 2.6
            ..strokeCap = StrokeCap.round,
        );
      case StatBadgeKind.trophy:
        final cup = Path()
          ..moveTo(w * 0.28, h * 0.22)
          ..lineTo(w * 0.72, h * 0.22)
          ..quadraticBezierTo(w * 0.72, h * 0.56, w * 0.56, h * 0.60)
          ..lineTo(w * 0.56, h * 0.74)
          ..lineTo(w * 0.68, h * 0.80)
          ..lineTo(w * 0.32, h * 0.80)
          ..lineTo(w * 0.44, h * 0.74)
          ..lineTo(w * 0.44, h * 0.60)
          ..quadraticBezierTo(w * 0.28, h * 0.56, w * 0.28, h * 0.22)
          ..close();
        canvas.drawPath(cup, whiteFill);
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(w * 0.24, h * 0.36),
            width: w * 0.16,
            height: h * 0.24,
          ),
          math.pi * 0.5,
          math.pi,
          false,
          Paint()
            ..color = AppColors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2,
        );
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(w * 0.76, h * 0.36),
            width: w * 0.16,
            height: h * 0.24,
          ),
          -math.pi * 0.5,
          math.pi,
          false,
          Paint()
            ..color = AppColors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2,
        );
    }
  }

  @override
  bool shouldRepaint(covariant _StatBadgePainter oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.badgeSz != badgeSz;
}
