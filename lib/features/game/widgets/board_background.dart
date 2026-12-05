import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../shop/cosmetics_catalog.dart';

/// Paints an equipped board background (soft gradient + light pattern).
class BoardBackground extends StatelessWidget {
  const BoardBackground({super.key, required this.def, this.child});

  final BoardBgDef def;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: def.colors,
        ),
      ),
      child: CustomPaint(
        painter: def.pattern == BoardPattern.none
            ? null
            : _PatternPainter(def.pattern, def.patternColor),
        child: child ?? const SizedBox.expand(),
      ),
    );
  }
}

class _PatternPainter extends CustomPainter {
  const _PatternPainter(this.pattern, this.color);

  final BoardPattern pattern;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    const step = 22.0;
    switch (pattern) {
      case BoardPattern.none:
        return;
      case BoardPattern.dots:
        for (var y = step / 2; y < size.height; y += step) {
          final shift = ((y / step).floor().isOdd) ? step / 2 : 0.0;
          for (var x = step / 2 + shift; x < size.width; x += step) {
            canvas.drawCircle(Offset(x, y), 2.0, paint);
          }
        }
      case BoardPattern.grid:
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0;
        for (var x = 0.0; x < size.width; x += step) {
          canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
        }
        for (var y = 0.0; y < size.height; y += step) {
          canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
        }
      case BoardPattern.waves:
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0;
        for (var y = step; y < size.height; y += step * 1.6) {
          final path = Path()..moveTo(0, y);
          for (var x = 0.0; x <= size.width; x += 6) {
            path.lineTo(x, y + math.sin(x / 18) * 4);
          }
          canvas.drawPath(path, paint);
        }
      case BoardPattern.stars:
        final rnd = math.Random(7);
        for (var i = 0; i < (size.width * size.height / 2600).round(); i++) {
          final c = Offset(
            rnd.nextDouble() * size.width,
            rnd.nextDouble() * size.height,
          );
          final r = 2.0 + rnd.nextDouble() * 3.0;
          final path = Path();
          for (var k = 0; k < 8; k++) {
            final rad = k.isEven ? r : r * 0.4;
            final a = -math.pi / 2 + k * math.pi / 4;
            final p = c + Offset(math.cos(a) * rad, math.sin(a) * rad);
            if (k == 0) {
              path.moveTo(p.dx, p.dy);
            } else {
              path.lineTo(p.dx, p.dy);
            }
          }
          canvas.drawPath(path..close(), paint);
        }
    }
  }

  @override
  bool shouldRepaint(covariant _PatternPainter old) =>
      old.pattern != pattern || old.color != color;
}
