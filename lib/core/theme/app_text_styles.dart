import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Typography styles built on Lilita One (arcade display) with clean helpers
/// for outlined and soft-shadowed button/ribbon labels.
abstract final class AppTextStyles {
  static TextStyle lilita({
    double fontSize = 16,
    Color color = AppColors.white,
    double? height,
    double letterSpacing = 0,
    List<Shadow>? shadows,
  }) {
    return GoogleFonts.lilitaOne(
      fontSize: fontSize,
      fontWeight: FontWeight.w400,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
      shadows: shadows,
    );
  }

  static TextStyle get splashArrow => lilita(
    fontSize: 64,
    color: AppColors.goldSplashFace,
    letterSpacing: 3.5,
    height: 0.96,
  );

  static TextStyle get splashMaster => lilita(
    fontSize: 72,
    color: AppColors.white,
    letterSpacing: 3.5,
    height: 0.96,
  );

  static TextStyle get splashLoading => lilita(
    fontSize: 16,
    color: AppColors.purpleLoadingText,
    letterSpacing: 3.5,
  );

  static TextStyle get topCurrency =>
      lilita(fontSize: 14.5, color: AppColors.black, height: 1.05);

  static TextStyle get screenTitle =>
      lilita(fontSize: 20, color: AppColors.purpleDeep, height: 1.2);

  static TextStyle get screenSubtitle => lilita(
    fontSize: 13,
    color: AppColors.purpleDeep,
    letterSpacing: 0.4,
    height: 1.2,
  );

  static TextStyle get ribbonTitle => lilita(
    fontSize: 22,
    color: AppColors.white,
    letterSpacing: 0.6,
    height: 1.1,
    shadows: const [
      Shadow(
        color: AppColors.pinkRibbonFold,
        offset: Offset(0, 2),
        blurRadius: 0,
      ),
    ],
  );

  static TextStyle get ribbonLevelTag => lilita(
    fontSize: 12,
    color: AppColors.pinkRibbonFold,
    letterSpacing: 0.5,
    height: 1.0,
  );

  static TextStyle get buttonLarge => lilita(
    fontSize: 22,
    color: AppColors.white,
    letterSpacing: 0.6,
    height: 1.1,
    shadows: const [
      Shadow(color: Color(0x33000000), offset: Offset(0, 2), blurRadius: 0),
    ],
  );

  static TextStyle get buttonMedium => lilita(
    fontSize: 19,
    color: AppColors.white,
    letterSpacing: 0.4,
    height: 1.1,
    shadows: const [
      Shadow(color: Color(0x2B000000), offset: Offset(0, 1.5), blurRadius: 0),
    ],
  );

  static TextStyle get buttonSmall => lilita(
    fontSize: 16,
    color: AppColors.white,
    letterSpacing: 0.4,
    height: 1.1,
  );

  static TextStyle get dialogBody =>
      lilita(fontSize: 19, color: AppColors.purpleDeep, height: 1.22);

  static TextStyle get textLink =>
      lilita(fontSize: 16, color: AppColors.purpleDeep, height: 1.2);

  static TextStyle get levelPill =>
      lilita(fontSize: 16, color: AppColors.purpleDeep, height: 1.1);

  static TextStyle get rewardPill =>
      lilita(fontSize: 20, color: AppColors.purpleDeep, height: 1.1);

  static TextStyle get scoreLabel => lilita(
    fontSize: 16,
    color: AppColors.cyanScoreLabel,
    letterSpacing: 0.5,
    height: 1.1,
  );

  static TextStyle get scoreValue => lilita(
    fontSize: 23,
    color: AppColors.cyanScoreValue,
    letterSpacing: 0.5,
    height: 1.1,
  );

  static TextStyle get navTileLabel => lilita(
    fontSize: 9.5,
    color: AppColors.white,
    letterSpacing: 0.2,
    height: 1.05,
  );

  static TextStyle get helperLabel =>
      lilita(fontSize: 13, color: AppColors.purpleInk, height: 1.2);

  static TextStyle get levelTileNumber =>
      lilita(fontSize: 20, color: AppColors.purpleInk, height: 1.1);

  static TextStyle get levelTileStatus =>
      lilita(fontSize: 13, color: AppColors.purpleInk, height: 1.1);

  static TextStyle get bannerCyanDark => lilita(
    fontSize: 20,
    color: AppColors.inkNavy,
    letterSpacing: 0.4,
    height: 1.1,
  );

  static TextStyle get bannerCyanLight => lilita(
    fontSize: 22,
    color: AppColors.white,
    letterSpacing: 0.5,
    height: 1.1,
    shadows: const [
      Shadow(
        color: AppColors.cyanBannerBorder,
        offset: Offset(0, 2),
        blurRadius: 0,
      ),
    ],
  );

  static TextStyle get dailyTileTitle =>
      lilita(fontSize: 13, color: AppColors.purpleDeep, height: 1.15);

  static TextStyle get chestCoinValue => lilita(
    fontSize: 22,
    color: AppColors.purpleOkBottom,
    height: 1.05,
  );
}

/// Renders arcade text with a crisp outer stroke and optional drop shadow,
/// matching the white/pink/blue outlined headings in the Figma design.
class OutlinedArcadeText extends StatelessWidget {
  const OutlinedArcadeText(
    this.text, {
    super.key,
    required this.style,
    required this.strokeColor,
    this.strokeWidth = 3.0,
    this.shadowColor,
    this.shadowOffset = const Offset(0, 2),
    this.textAlign = TextAlign.center,
    this.maxLines,
  });

  final String text;
  final TextStyle style;
  final Color strokeColor;
  final double strokeWidth;
  final Color? shadowColor;
  final Offset shadowOffset;
  final TextAlign textAlign;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeJoin = StrokeJoin.round
      ..color = strokeColor;

    return Stack(
      alignment: Alignment.center,
      children: [
        if (shadowColor != null)
          Transform.translate(
            offset: shadowOffset,
            child: Text(
              text,
              textAlign: textAlign,
              maxLines: maxLines,
              style: style.copyWith(
                foreground: Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = strokeWidth
                  ..strokeJoin = StrokeJoin.round
                  ..color = shadowColor!,
                shadows: const [],
              ),
            ),
          ),
        Text(
          text,
          textAlign: textAlign,
          maxLines: maxLines,
          style: style.copyWith(foreground: strokePaint, shadows: const []),
        ),
        Text(
          text,
          textAlign: textAlign,
          maxLines: maxLines,
          style: style.copyWith(shadows: const []),
        ),
      ],
    );
  }
}
