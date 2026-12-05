import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/audio_service.dart';
import '../../core/services/performance_service.dart';
import '../../core/theme/app_animations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';

/// Screen 1 — Splash matching Figma 3:194: clean white `#FFFFFF` background,
/// centered 3D "ARROW MASTER" wordmark with soft purple aura and animated
/// `"LOADING ......"` caption at ~73% screen height.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.autoNavigate = true});

  final bool autoNavigate;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _logoFadeController;
  Timer? _navTimer;
  Timer? _dotsTimer;
  int _visibleDots = 1;

  @override
  void initState() {
    super.initState();
    PerformanceService.instance.attach();
    _logoFadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    )..forward();

    _dotsTimer = Timer.periodic(const Duration(milliseconds: 260), (_) {
      if (!mounted) return;
      setState(() => _visibleDots = (_visibleDots % 6) + 1);
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      AudioService.instance.preloadAll();
      AudioService.instance.playMusic(MusicTrack.menuTheme);
      _precacheRasterImages();
    });

    if (widget.autoNavigate) {
      _navTimer = Timer(AppDurations.splashHold, () {
        if (mounted) {
          context.go('/home');
        }
      });
    }
  }

  Future<void> _precacheRasterImages() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      for (final asset in manifest.listAssets()) {
        if (!mounted) return;
        final lower = asset.toLowerCase();
        if (lower.endsWith('.png') ||
            lower.endsWith('.jpg') ||
            lower.endsWith('.jpeg') ||
            lower.endsWith('.webp')) {
          await precacheImage(AssetImage(asset), context);
        }
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _dotsTimer?.cancel();
    _logoFadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = AppAnimations.reduceMotion(context);
    final size = MediaQuery.sizeOf(context);
    final logoWidth = size.width * 0.88;
    final logoHeight = math.min(size.height * 0.36, logoWidth * 0.62);
    final dotsCount = reduce ? 6 : _visibleDots;

    const Widget logoWidget = _SplashLogo3D();

    final Widget loadingText = MediaQuery.withNoTextScaling(
      child: Text.rich(
        TextSpan(
          style: AppTextStyles.splashLoading,
          children: [
            const TextSpan(text: 'LOADING '),
            TextSpan(text: '.' * dotsCount),
            TextSpan(
              text: '.' * (6 - dotsCount),
              style: AppTextStyles.splashLoading.copyWith(
                color: Colors.transparent,
              ),
            ),
          ],
        ),
        textAlign: TextAlign.center,
        maxLines: 1,
      ),
    );

    return Scaffold(
      backgroundColor: AppColors.white,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;
          final logoTop = (h * 0.36 - logoHeight / 2).clamp(
            16.0,
            h - logoHeight - 60,
          );
          final loadingTop = (h * 0.73 - 14.0).clamp(
            logoTop + logoHeight + 18.0,
            h - 44.0,
          );

          return Stack(
            children: [
              Positioned(
                top: logoTop,
                left: (w - logoWidth) / 2,
                width: logoWidth,
                height: logoHeight,
                child: reduce
                    ? logoWidget
                    : FadeTransition(
                        opacity: CurvedAnimation(
                          parent: _logoFadeController,
                          curve: Curves.easeOut,
                        ),
                        child: logoWidget,
                      ),
              ),
              Positioned(
                top: loadingTop,
                left: 16,
                right: 16,
                child: Center(child: loadingText),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SplashLogo3D extends StatelessWidget {
  const _SplashLogo3D();

  @override
  Widget build(BuildContext context) {
    final arrowStyle = AppTextStyles.lilita(
      fontSize: 66,
      color: AppColors.goldSplashFace,
      letterSpacing: 3.5,
      height: 0.96,
    );
    final masterStyle = AppTextStyles.lilita(
      fontSize: 78,
      color: AppColors.white,
      letterSpacing: 3.5,
      height: 0.96,
    );

    TextStyle strokedHalo(
      TextStyle base,
      double strokeW, [
      List<Shadow>? shadows,
    ]) {
      return base.copyWith(
        foreground: Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeW
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round
          ..color = AppColors.purpleMasterTop,
        shadows: shadows,
      );
    }

    const haloShadows = [
      Shadow(
        color: AppColors.purpleSplashGlow,
        offset: Offset(0, 6),
        blurRadius: 12,
      ),
    ];

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: 310,
        height: 152,
        child: Stack(
          alignment: Alignment.topCenter,
          clipBehavior: Clip.none,
          children: [
            Positioned(
              top: 52,
              child: Text(
                'MASTER',
                style: strokedHalo(masterStyle, 16, haloShadows),
              ),
            ),
            Positioned(
              top: 58,
              child: Text('MASTER', style: strokedHalo(masterStyle, 16)),
            ),
            Positioned(
              top: 0,
              child: Text(
                'ARROW',
                style: strokedHalo(arrowStyle, 16, haloShadows),
              ),
            ),
            Positioned(
              top: 8,
              child: Text('ARROW', style: strokedHalo(arrowStyle, 16)),
            ),
            Positioned(
              top: 60,
              child: ShaderMask(
                blendMode: BlendMode.srcIn,
                shaderCallback: (bounds) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.purpleMasterTop,
                    AppColors.purpleMasterBottom,
                  ],
                ).createShader(bounds),
                child: Text(
                  'MASTER',
                  style: masterStyle.copyWith(color: AppColors.white),
                ),
              ),
            ),
            Positioned(top: 54, child: Text('MASTER', style: masterStyle)),
            Positioned(
              top: 6,
              child: ShaderMask(
                blendMode: BlendMode.srcIn,
                shaderCallback: (bounds) => const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.goldSplashTop, AppColors.goldSplashBottom],
                ).createShader(bounds),
                child: Text(
                  'ARROW',
                  style: arrowStyle.copyWith(color: AppColors.white),
                ),
              ),
            ),
            Positioned(top: 0, child: Text('ARROW', style: arrowStyle)),
          ],
        ),
      ),
    );
  }
}
