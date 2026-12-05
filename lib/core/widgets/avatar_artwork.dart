import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 12 cute circle characters rendered cleanly with [CustomPainter].
enum PlayerAvatarKind {
  cat('Cat'),
  dog('Dog'),
  fox('Fox'),
  panda('Panda'),
  robot('Robot'),
  owl('Owl'),
  rabbit('Rabbit'),
  bear('Bear'),
  alien('Alien'),
  dragon('Dragon'),
  penguin('Penguin'),
  star('Star');

  const PlayerAvatarKind(this.label);
  final String label;
}

/// 6 curated circular background swatches for the avatar picker.
const List<Color> kAvatarBgPalette = <Color>[
  Color(0xFFA975FF), // Lavender Purple
  Color(0xFF47C4FB), // Sky Cyan
  Color(0xFF72DA4E), // Mint Lime
  Color(0xFFFFC837), // Warm Gold
  Color(0xFFFC66AD), // Coral Pink
  Color(0xFF4D79F6), // Cobalt Blue
];

/// Renders one of the 12 procedural circular character avatars on one of the
/// 6 background colors.
class AvatarArtwork extends StatelessWidget {
  const AvatarArtwork({
    super.key,
    required this.avatarId,
    required this.bgIndex,
    this.size = 64,
    this.borderWidth = 3,
    this.borderColor = Colors.white,
  });

  final int avatarId;
  final int bgIndex;
  final double size;
  final double borderWidth;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final bg = kAvatarBgPalette[bgIndex.clamp(0, kAvatarBgPalette.length - 1)];
    final kind = PlayerAvatarKind.values[avatarId.clamp(0, 11)];

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: bg,
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            offset: Offset(0, 3),
            blurRadius: 4,
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: CustomPaint(
        size: Size.square(size),
        painter: _AvatarPainter(kind: kind),
      ),
    );
  }
}

class _AvatarPainter extends CustomPainter {
  const _AvatarPainter({required this.kind});

  final PlayerAvatarKind kind;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final c = Offset(w / 2, h * 0.56);
    final r = w * 0.30;

    // Subtle top glossy highlight arc on circular badge
    canvas.drawCircle(
      Offset(w * 0.35, h * 0.25),
      w * 0.28,
      Paint()..color = Colors.white.withValues(alpha: 0.14),
    );

    final dark = Paint()..color = const Color(0xFF141B34);
    final white = Paint()..color = Colors.white;

    switch (kind) {
      case PlayerAvatarKind.cat:
        _drawPointyEars(canvas, c, r, const Color(0xFFFFD8A8), const Color(0xFFFF9EC4));
        canvas.drawCircle(c, r, Paint()..color = const Color(0xFFFFD8A8));
        _drawCuteEyesAndSmile(canvas, c, r, noseColor: const Color(0xFFFF7AA8));
        _drawWhiskers(canvas, c, r, const Color(0xAA141B34));

      case PlayerAvatarKind.dog:
        _drawFloppyEars(canvas, c, r, const Color(0xFF8B5A2B));
        canvas.drawCircle(c, r, Paint()..color = const Color(0xFFE5B37E));
        // Eye patch
        canvas.drawCircle(
          Offset(c.dx - r * 0.36, c.dy - r * 0.08),
          r * 0.26,
          Paint()..color = const Color(0xFF9F6836),
        );
        _drawCuteEyesAndSmile(canvas, c, r, noseColor: const Color(0xFF2B1B12));

      case PlayerAvatarKind.fox:
        _drawPointyEars(canvas, c, r, const Color(0xFFEF6C2E), const Color(0xFF1E2238));
        canvas.drawCircle(c, r, Paint()..color = const Color(0xFFFF823D));
        // White cheeks
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(c.dx, c.dy + r * 0.30),
            width: r * 1.65,
            height: r * 0.95,
          ),
          white,
        );
        _drawCuteEyesAndSmile(canvas, c, r, noseColor: const Color(0xFF141B34));

      case PlayerAvatarKind.panda:
        _drawRoundEars(canvas, c, r, const Color(0xFF1E2238));
        canvas.drawCircle(c, r, white);
        // Dark eye patches
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(c.dx - r * 0.36, c.dy - r * 0.08),
            width: r * 0.44,
            height: r * 0.38,
          ),
          dark,
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(c.dx + r * 0.36, c.dy - r * 0.08),
            width: r * 0.44,
            height: r * 0.38,
          ),
          dark,
        );
        canvas.drawCircle(Offset(c.dx - r * 0.35, c.dy - r * 0.10), r * 0.09, white);
        canvas.drawCircle(Offset(c.dx + r * 0.35, c.dy - r * 0.10), r * 0.09, white);
        _drawSmileOnly(canvas, c, r);

      case PlayerAvatarKind.robot:
        // Antenna
        canvas.drawLine(
          Offset(c.dx, c.dy - r),
          Offset(c.dx, c.dy - r * 1.42),
          Paint()
            ..color = Colors.white
            ..strokeWidth = w * 0.045
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawCircle(
          Offset(c.dx, c.dy - r * 1.46),
          r * 0.16,
          Paint()..color = const Color(0xFFFFE53B),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: c, width: r * 2.0, height: r * 1.75),
            Radius.circular(r * 0.42),
          ),
          Paint()..color = const Color(0xFFE6EDF8),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(c.dx, c.dy - r * 0.10),
              width: r * 1.48,
              height: r * 0.62,
            ),
            Radius.circular(r * 0.24),
          ),
          dark,
        );
        final neon = Paint()..color = const Color(0xFF4CDAFE);
        canvas.drawCircle(Offset(c.dx - r * 0.35, c.dy - r * 0.10), r * 0.14, neon);
        canvas.drawCircle(Offset(c.dx + r * 0.35, c.dy - r * 0.10), r * 0.14, neon);
        _drawSmileOnly(canvas, c, r * 0.95);

      case PlayerAvatarKind.owl:
        _drawPointyEars(canvas, c, r, const Color(0xFF7B4B94), const Color(0xFFD6A8F0));
        canvas.drawCircle(c, r, Paint()..color = const Color(0xFF9361AF));
        canvas.drawCircle(Offset(c.dx - r * 0.36, c.dy - r * 0.10), r * 0.34, white);
        canvas.drawCircle(Offset(c.dx + r * 0.36, c.dy - r * 0.10), r * 0.34, white);
        canvas.drawCircle(Offset(c.dx - r * 0.34, c.dy - r * 0.10), r * 0.15, dark);
        canvas.drawCircle(Offset(c.dx + r * 0.34, c.dy - r * 0.10), r * 0.15, dark);
        final beak = Path()
          ..moveTo(c.dx - r * 0.16, c.dy + r * 0.06)
          ..lineTo(c.dx + r * 0.16, c.dy + r * 0.06)
          ..lineTo(c.dx, c.dy + r * 0.32)
          ..close();
        canvas.drawPath(beak, Paint()..color = const Color(0xFFFFB703));

      case PlayerAvatarKind.rabbit:
        // Tall upright ears
        for (final sign in [-1.0, 1.0]) {
          final earCenter = Offset(c.dx + sign * r * 0.42, c.dy - r * 1.10);
          canvas.drawOval(
            Rect.fromCenter(center: earCenter, width: r * 0.48, height: r * 1.25),
            white,
          );
          canvas.drawOval(
            Rect.fromCenter(
              center: earCenter,
              width: r * 0.24,
              height: r * 0.80,
            ),
            Paint()..color = const Color(0xFFFF9EC4),
          );
        }
        canvas.drawCircle(Offset(c.dx, c.dy + r * 0.12), r * 0.95, white);
        _drawCuteEyesAndSmile(
          canvas,
          Offset(c.dx, c.dy + r * 0.12),
          r * 0.95,
          noseColor: const Color(0xFFFF7AA8),
        );

      case PlayerAvatarKind.bear:
        _drawRoundEars(canvas, c, r, const Color(0xFF9E6235));
        canvas.drawCircle(c, r, Paint()..color = const Color(0xFFB57444));
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(c.dx, c.dy + r * 0.26),
            width: r * 0.88,
            height: r * 0.62,
          ),
          Paint()..color = const Color(0xFFF3D1AA),
        );
        _drawCuteEyesAndSmile(canvas, c, r, noseColor: const Color(0xFF2B1B12));

      case PlayerAvatarKind.alien:
        for (final sign in [-1.0, 1.0]) {
          canvas.drawLine(
            Offset(c.dx + sign * r * 0.38, c.dy - r * 0.82),
            Offset(c.dx + sign * r * 0.65, c.dy - r * 1.25),
            Paint()
              ..color = const Color(0xFF9DF872)
              ..strokeWidth = w * 0.045
              ..strokeCap = StrokeCap.round,
          );
          canvas.drawCircle(
            Offset(c.dx + sign * r * 0.68, c.dy - r * 1.28),
            r * 0.14,
            Paint()..color = const Color(0xFF9DF872),
          );
        }
        canvas.drawOval(
          Rect.fromCenter(center: c, width: r * 2.05, height: r * 1.85),
          Paint()..color = const Color(0xFF83EE57),
        );
        // Three eyes!
        for (final dx in [-0.42, 0.0, 0.42]) {
          canvas.drawCircle(
            Offset(c.dx + r * dx, c.dy - r * 0.14),
            dx == 0 ? r * 0.20 : r * 0.16,
            dark,
          );
          canvas.drawCircle(
            Offset(c.dx + r * dx - 1, c.dy - r * 0.18),
            r * 0.06,
            white,
          );
        }
        _drawSmileOnly(canvas, c, r);

      case PlayerAvatarKind.dragon:
        // Small gold horns
        for (final sign in [-1.0, 1.0]) {
          final horn = Path()
            ..moveTo(c.dx + sign * r * 0.32, c.dy - r * 0.85)
            ..lineTo(c.dx + sign * r * 0.72, c.dy - r * 1.32)
            ..lineTo(c.dx + sign * r * 0.76, c.dy - r * 0.68)
            ..close();
          canvas.drawPath(horn, Paint()..color = const Color(0xFFFFCF38));
        }
        canvas.drawCircle(c, r, Paint()..color = const Color(0xFF28B487));
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(c.dx, c.dy + r * 0.28),
            width: r * 1.18,
            height: r * 0.68,
          ),
          Paint()..color = const Color(0xFF7BE7BD),
        );
        _drawCuteEyesAndSmile(canvas, c, r, noseColor: const Color(0xFF0E6146));

      case PlayerAvatarKind.penguin:
        canvas.drawCircle(c, r, Paint()..color = const Color(0xFF223052));
        canvas.drawCircle(Offset(c.dx - r * 0.26, c.dy + r * 0.10), r * 0.52, white);
        canvas.drawCircle(Offset(c.dx + r * 0.26, c.dy + r * 0.10), r * 0.52, white);
        canvas.drawCircle(Offset(c.dx - r * 0.32, c.dy - r * 0.10), r * 0.13, dark);
        canvas.drawCircle(Offset(c.dx + r * 0.32, c.dy - r * 0.10), r * 0.13, dark);
        final beak = Path()
          ..moveTo(c.dx - r * 0.22, c.dy + r * 0.10)
          ..lineTo(c.dx + r * 0.22, c.dy + r * 0.10)
          ..lineTo(c.dx, c.dy + r * 0.36)
          ..close();
        canvas.drawPath(beak, Paint()..color = const Color(0xFFFF9F1C));

      case PlayerAvatarKind.star:
        final starCenter = Offset(w / 2, h / 2);
        final starR = w * 0.38;
        final path = Path();
        for (var i = 0; i < 10; i++) {
          final radius = i.isEven ? starR : starR * 0.48;
          final ang = -math.pi / 2 + i * (math.pi / 5);
          final px = starCenter.dx + math.cos(ang) * radius;
          final py = starCenter.dy + math.sin(ang) * radius;
          if (i == 0) {
            path.moveTo(px, py);
          } else {
            path.lineTo(px, py);
          }
        }
        path.close();
        canvas.drawPath(path, Paint()..color = const Color(0xFFFFD82B));
        _drawCuteEyesAndSmile(
          canvas,
          starCenter,
          starR * 0.56,
          noseColor: const Color(0xFFFF8800),
        );
    }
  }

  void _drawPointyEars(Canvas c, Offset center, double r, Color outer, Color inner) {
    for (final sign in [-1.0, 1.0]) {
      final p = Path()
        ..moveTo(center.dx + sign * r * 0.22, center.dy - r * 0.78)
        ..lineTo(center.dx + sign * r * 0.88, center.dy - r * 1.30)
        ..lineTo(center.dx + sign * r * 0.86, center.dy - r * 0.35)
        ..close();
      c.drawPath(p, Paint()..color = outer);

      final pi = Path()
        ..moveTo(center.dx + sign * r * 0.35, center.dy - r * 0.76)
        ..lineTo(center.dx + sign * r * 0.78, center.dy - r * 1.14)
        ..lineTo(center.dx + sign * r * 0.76, center.dy - r * 0.48)
        ..close();
      c.drawPath(pi, Paint()..color = inner);
    }
  }

  void _drawRoundEars(Canvas c, Offset center, double r, Color color) {
    c.drawCircle(
      Offset(center.dx - r * 0.70, center.dy - r * 0.72),
      r * 0.34,
      Paint()..color = color,
    );
    c.drawCircle(
      Offset(center.dx + r * 0.70, center.dy - r * 0.72),
      r * 0.34,
      Paint()..color = color,
    );
  }

  void _drawFloppyEars(Canvas c, Offset center, double r, Color color) {
    for (final sign in [-1.0, 1.0]) {
      c.drawOval(
        Rect.fromCenter(
          center: Offset(center.dx + sign * r * 0.96, center.dy + r * 0.14),
          width: r * 0.48,
          height: r * 0.98,
        ),
        Paint()..color = color,
      );
    }
  }

  void _drawCuteEyesAndSmile(
    Canvas c,
    Offset center,
    double r, {
    required Color noseColor,
  }) {
    final dark = Paint()..color = const Color(0xFF141B34);
    final white = Paint()..color = Colors.white;
    for (final sign in [-1.0, 1.0]) {
      final ex = center.dx + sign * r * 0.35;
      final ey = center.dy - r * 0.10;
      c.drawCircle(Offset(ex, ey), r * 0.13, dark);
      c.drawCircle(Offset(ex - r * 0.04, ey - r * 0.04), r * 0.04, white);
    }
    c.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy + r * 0.15),
        width: r * 0.24,
        height: r * 0.16,
      ),
      Paint()..color = noseColor,
    );
    _drawSmileOnly(c, center, r);
  }

  void _drawSmileOnly(Canvas c, Offset center, double r) {
    final smile = Path()
      ..moveTo(center.dx - r * 0.22, center.dy + r * 0.34)
      ..quadraticBezierTo(
        center.dx,
        center.dy + r * 0.54,
        center.dx + r * 0.22,
        center.dy + r * 0.34,
      );
    c.drawPath(
      smile,
      Paint()
        ..color = const Color(0xFF141B34)
        ..style = PaintingStyle.stroke
        ..strokeWidth = (r * 0.09).clamp(1.2, 3.0)
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawWhiskers(Canvas c, Offset center, double r, Color color) {
    final p = Paint()
      ..color = color
      ..strokeWidth = (r * 0.05).clamp(0.8, 2.0)
      ..strokeCap = StrokeCap.round;
    for (final sign in [-1.0, 1.0]) {
      c.drawLine(
        Offset(center.dx + sign * r * 0.56, center.dy + r * 0.14),
        Offset(center.dx + sign * r * 1.02, center.dy + r * 0.06),
        p,
      );
      c.drawLine(
        Offset(center.dx + sign * r * 0.56, center.dy + r * 0.28),
        Offset(center.dx + sign * r * 1.02, center.dy + r * 0.34),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AvatarPainter oldDelegate) =>
      oldDelegate.kind != kind;
}
