import 'package:flutter/material.dart';

/// Exact design palette extracted from the Arrow Master Figma design system.
///
/// All screens and widgets must reference tokens from [AppColors] rather than
/// hardcoding color literals.
abstract final class AppColors {
  // Backgrounds & Neutrals
  static const Color background = Color(0xFFFFFFFF);
  static const Color navBarWhite = Color(0xFFFFFEFF);
  static const Color white = Color(0xFFFFFFFF);
  static const Color black = Color(0xFF000000);
  static const Color lavenderSurface = Color(0xFFF0E9FF);
  static const Color softSurface = Color(0xFFF1F5FB);
  static const Color lineBorder = Color(0xFFE3D8F6);
  static const Color subtleBorder = Color(0xFFE6EBF3);
  static const Color toggleOff = Color(0xFFD9E0EC);
  static const Color chestTileBg = Color(0xFFD3D9FF);
  static const Color dialogShadowEdge = Color(0xFFD3D8FF);

  // Primary & Accent Purples
  static const Color purplePrimary = Color(0xFF773AE5);
  static const Color purpleDeep = Color(0xFF51239D);
  static const Color purpleInk = Color(0xFF3B276F);
  static const Color purpleMuted = Color(0xFF74658F);
  static const Color purpleBorder = Color(0xFFB57BFE);
  static const Color purpleCardEdge = Color(0xFF8B60EF);
  static const Color purpleMedium = Color(0xFFB169FA);
  static const Color purpleOutline = Color(0xFF8014EE);
  static const Color purpleShadow = Color(0xFF782EFB);
  static const Color purpleOkTop = Color(0xFF9A4AFE);
  static const Color purpleOkHighlight = Color(0xFFAB50F4);
  static const Color purpleOkBottom = Color(0xFF7031FC);
  static const Color purpleKeysPill = Color(0xFF7203FF);
  static const Color purpleKeyUsed = Color(0xFF8355FD);
  static const Color purpleTileTop = Color(0xFFC286FF);
  static const Color purpleTileBottom = Color(0xFFA75CF4);
  static const Color purpleLoadingText = Color(0xFFBC93FF);
  static const Color purplePrizeLabel = Color(0xFFCCA6FF);
  static const Color purplePrizeStroke = Color(0xFF7B2CEF);
  static const Color purpleSplashGlow = Color(0xFF7538F8);
  static const Color purpleMasterTop = Color(0xFFBC9EFF);
  static const Color purpleMasterBottom = Color(0xFFA17CFF);
  static const Color purpleStar = Color(0xFF7A54FD);
  static const Color purpleChestTile = Color(0xFFB26BFB);
  static const Color purpleChestTileBorder = Color(0xFF7B44FC);
  static const Color purpleChestShadow = Color(0xFF6520ED);
  static const Color purpleChestTop = Color(0xFF7954FD);
  static const Color purpleChestBottom = Color(0xFF7B2CEF);
  static const Color purpleChestBodyTop = Color(0xFF641FEE);
  static const Color purpleChestBodyBottom = Color(0xFFA85AFF);
  static const Color purpleChestStripe = Color(0xFF4A30AA);

  // Pink & Magenta
  static const Color pinkRibbonTop = Color(0xFFFFA4EB);
  static const Color pinkRibbonBottom = Color(0xFFED36CA);
  static const Color pinkRibbonEdge = Color(0xFFD71095);
  static const Color pinkRibbonTailTop = Color(0xFFFE56E1);
  static const Color pinkRibbonTailBottom = Color(0xFFD81091);
  static const Color pinkRibbonFold = Color(0xFFB20D78);
  static const Color pinkRibbonTailStroke = Color(0xFFDD67ED);
  static const Color pinkButtonTop = Color(0xFFFC8AFF);
  static const Color pinkButtonBottom = Color(0xFFDA57F0);
  static const Color pinkAdTop = Color(0xFFFF79EA);
  static const Color pinkAdLeft = Color(0xFFF559D3);
  static const Color pinkAdBottom = Color(0xFFE530B6);
  static const Color pinkHintBtn = Color(0xFFFF60D2);
  static const Color pinkHintShadow = Color(0xFFFF29C3);
  static const Color pinkHintText = Color(0xFFFFC9F6);
  static const Color pinkBurst = Color(0xFFD66DEC);
  static const Color gemLight = Color(0xFFF989FF);
  static const Color gemTop = Color(0xFFFA6AFF);
  static const Color gemMid = Color(0xFFED6FF7);
  static const Color gemDeep = Color(0xFFE249F2);

  // Lime Green
  static const Color limePrimary = Color(0xFF68EB00);
  static const Color limeHighlight = Color(0xFFA6F208);
  static const Color limeBottom = Color(0xFF4EC407);
  static const Color limeMid = Color(0xFF43D309);

  // Cyan & Sky Blue
  static const Color cyanBannerFill = Color(0xFF55EEFF);
  static const Color cyanBannerBorder = Color(0xFF098AEE);
  static const Color cyanScorePill = Color(0xFFC2FDFF);
  static const Color cyanScoreLabel = Color(0xFF60CFFF);
  static const Color cyanScoreValue = Color(0xFF228AED);
  static const Color cyanTileTop = Color(0xFF4CDAFE);
  static const Color cyanTileBottom = Color(0xFF09B9FF);
  static const Color cyanHomeShadow = Color(0xFF01B4ED);
  static const Color cyanHomeStroke = Color(0xFF00ADE3);

  // Yellow, Gold & Coin Orange
  static const Color goldSplashFace = Color(0xFFFDF36D);
  static const Color goldSplashTop = Color(0xFFE88C03);
  static const Color goldSplashBottom = Color(0xFFFFBE2D);
  static const Color goldStarTop = Color(0xFFFFEE37);
  static const Color goldStarBottom = Color(0xFFF78A3B);
  static const Color goldStarShadow = Color(0xFFFF6433);
  static const Color goldKeyTop = Color(0xFFFEF520);
  static const Color goldKeyBottom = Color(0xFFFD8900);
  static const Color goldTileTop = Color(0xFFFFDD17);
  static const Color goldTileBottom = Color(0xFFFFB213);
  static const Color yellowBackTop = Color(0xFFFFD017);
  static const Color yellowBackShadow = Color(0xFFF39C00);
  static const Color yellowBackStroke = Color(0xFFB86200);
  static const Color navTileShadowGrey = Color(0xFFE0E3EC);
  static const Color coinRim = Color(0xFFE86124);
  static const Color coinRimDark = Color(0xFFDC4A26);
  static const Color coinFace = Color(0xFFF0E92D);
  static const Color coinInner = Color(0xFFEF8521);
  static const Color chestGoldTop = Color(0xFFFED903);
  static const Color chestGoldBottom = Color(0xFFEF8521);
  static const Color chestLidGold = Color(0xFFFFEE39);
  static const Color chestStudGold = Color(0xFFFFD217);
  static const Color chestLockTop = Color(0xFFFDCB08);
  static const Color chestLockBottom = Color(0xFFEF8412);

  // Puzzle Board & Semantic States
  static const Color inkNavy = Color(0xFF0B1440);
  static const Color gridDot = Color(0xFFC5CDD8);
  static const Color textDark = Color(0xFF1E2A4A);
  static const Color textMuted = Color(0xFF8A94A8);
  static const Color heartPink = Color(0xFFFC0757);
  static const Color heartRed = Color(0xFFFF4D5E);
  static const Color blockedRed = Color(0xFFFF3B5C);
  static const Color hintGlow = Color(0xFF4CDAFE);
  static const Color disabledGrey = Color(0xFFD2CBE8);
  static const Color disabledGreyBottom = Color(0xFFA398C7);
  static const Color shadowDrop = Color(0x26000000);

  // Gradients
  static const LinearGradient pinkRibbonFrontGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [pinkRibbonTop, pinkRibbonBottom],
  );

  static const LinearGradient pinkRibbonTailGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [pinkRibbonTailTop, pinkRibbonTailBottom],
  );

  static const LinearGradient goldStarGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [goldStarTop, goldStarBottom],
    stops: [0.25, 1.0],
  );

  static const LinearGradient goldKeyGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [goldKeyTop, goldKeyBottom],
  );

  static const LinearGradient chestPurpleBodyGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [purpleChestBodyTop, purpleChestBodyBottom],
  );

  static const LinearGradient chestGoldFrameGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [chestGoldTop, chestGoldBottom],
  );

  static const LinearGradient chestLidPurpleGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [purpleChestTop, purpleChestBottom],
  );
}
