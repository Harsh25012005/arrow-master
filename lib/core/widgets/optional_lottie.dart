import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../services/asset_availability_service.dart';
import '../services/performance_service.dart';

/// Plays a raster-cached bundled Lottie animation when available and
/// low-performance mode is inactive; otherwise renders lightweight [fallback].
class OptionalLottie extends StatelessWidget {
  const OptionalLottie({
    super.key,
    required this.assetPath,
    required this.fallback,
    this.width,
    this.height,
    this.repeat = false,
  });

  final String assetPath;
  final Widget fallback;
  final double? width;
  final double? height;
  final bool repeat;

  @override
  Widget build(BuildContext context) {
    if (!AssetAvailabilityService.instance.hasAsset(assetPath)) {
      return fallback;
    }

    return ValueListenableBuilder<bool>(
      valueListenable: PerformanceService.instance.lowPerformanceNotifier,
      builder: (context, lowPerf, _) {
        if (lowPerf) return fallback;
        return Lottie.asset(
          assetPath,
          width: width,
          height: height,
          repeat: repeat,
          renderCache: RenderCache.raster,
          errorBuilder: (context, error, stackTrace) => fallback,
        );
      },
    );
  }
}
