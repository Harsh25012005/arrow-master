import 'package:flutter/material.dart';

/// Smooth quadratic ease-in starting at ~30% of top speed (`f(t) = 0.46t + 0.54t^2`)
/// so `f'(0) = 0.46` and `f'(1) = 1.54` (`0.46 / 1.54 ≈ 0.299`), avoiding abrupt jumps.
class _GentleEaseInCurve extends Curve {
  const _GentleEaseInCurve();

  @override
  double transformInternal(double t) => 0.46 * t + 0.54 * t * t;
}

/// Centralized animation durations and motion curves used across the entire app.
///
/// Essential feedback animations use [simplified] (shorter durations, never
/// skipped) while purely decorative idle loops/shimmers use [orZero].
abstract final class AppDurations {
  static const Duration splashHold = Duration(milliseconds: 2000);
  static const Duration pageTransition = Duration(milliseconds: 280);
  static const Duration dialogIn = Duration(milliseconds: 260);
  static const Duration dialogOut = Duration(milliseconds: 200);
  static const Duration ribbonSlide = Duration(milliseconds: 240);
  static const Duration buttonPress = Duration(milliseconds: 90);

  // Tunable snake escape speed & spring timings
  static const double arrowEscapeCellsPerSecond = 10.0;
  static const Duration arrowPulse = Duration(milliseconds: 120);
  static const Duration arrowEscapeMin = Duration(milliseconds: 500);
  static const Duration arrowEscapeMax = Duration(milliseconds: 1000);
  static const Duration arrowMove = Duration(milliseconds: 900);
  static const Duration arrowBlockedLunge = Duration(milliseconds: 200);
  static const Duration arrowBlockedSpringBack = Duration(milliseconds: 250);
  static const Duration arrowBlockedSpring = Duration(milliseconds: 450);
  static const Duration arrowBlockedShake = Duration(milliseconds: 450);

  static const Duration heartBreak = Duration(milliseconds: 460);
  static const Duration screenShake = Duration(milliseconds: 320);
  static const Duration coinFly = Duration(milliseconds: 580);
  static const Duration coinCount = Duration(milliseconds: 520);
  static const Duration starPopInterval = Duration(milliseconds: 220);
  static const Duration chestShake = Duration(milliseconds: 280);
  static const Duration chestOpen = Duration(milliseconds: 360);
  static const Duration gridStagger = Duration(milliseconds: 45);
  static const Duration musicFade = Duration(milliseconds: 1000);
  static const Duration homePulse = Duration(milliseconds: 1800);
}

abstract final class AppCurves {
  static const Curve arrowOut = _GentleEaseInCurve();
  static const Curve dialogPop = Curves.easeOutBack;
  static const Curve starPop = Curves.elasticOut;
  static const Curve coinFlight = Curves.easeInOutCubic;
}

abstract final class AppAnimations {
  /// User preference toggled in Settings, OR'd with the Android system
  /// reduce-motion accessibility setting.
  static bool userReduceMotion = false;

  /// Returns true when either the user or Android system requests reduced motion.
  static bool reduceMotion(BuildContext context) {
    final platformDisabled =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return userReduceMotion || platformDisabled;
  }

  /// Scales secondary decorative animations (idle shimmers/wobbles) to zero
  /// when reduced motion is active.
  static Duration orZero(BuildContext context, Duration duration) {
    return reduceMotion(context) ? Duration.zero : duration;
  }

  /// Simplifies essential feedback animations (shorter duration, never skipped)
  /// so coin flights, star pops, heart breaks, and count-ups always remain clear.
  static Duration simplified(
    BuildContext context,
    Duration normal, {
    Duration reduced = const Duration(milliseconds: 180),
  }) {
    if (!reduceMotion(context)) return normal;
    return normal < reduced ? normal : reduced;
  }
}
