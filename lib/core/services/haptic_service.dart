import 'dart:async';

import 'package:flutter/services.dart';

/// Centralized fire-and-forget haptic feedback helper honoring the Settings
/// toggle without blocking UI gesture frames.
class HapticService {
  HapticService._();

  static final HapticService instance = HapticService._();

  bool enabled = true;

  void light() {
    if (!enabled) return;
    try {
      unawaited(HapticFeedback.lightImpact());
    } catch (_) {}
  }

  void selection() {
    if (!enabled) return;
    try {
      unawaited(HapticFeedback.selectionClick());
    } catch (_) {}
  }

  void medium() {
    if (!enabled) return;
    try {
      unawaited(HapticFeedback.mediumImpact());
    } catch (_) {}
  }

  void heavy() {
    if (!enabled) return;
    try {
      unawaited(HapticFeedback.heavyImpact());
    } catch (_) {}
  }
}
