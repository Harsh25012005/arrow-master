import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

/// Monitors live UI/raster frame timings and sets [lowPerformanceNotifier] when
/// sustained slow renders occur (> 22ms), allowing confetti & secondary glow
/// effects to simplify particle counts without disabling essential feedback.
class PerformanceService {
  PerformanceService._();

  static final PerformanceService instance = PerformanceService._();

  final ValueNotifier<bool> lowPerformanceNotifier = ValueNotifier<bool>(false);
  final List<double> _recentFrameMs = <double>[];

  bool _attached = false;
  bool _manualOverride = false;

  bool get isLowPerformance => lowPerformanceNotifier.value;

  void setManualLowPerformance(bool enabled) {
    _manualOverride = enabled;
    if (lowPerformanceNotifier.value != enabled) {
      lowPerformanceNotifier.value = enabled;
    }
  }

  void attach() {
    if (_attached) return;
    _attached = true;
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
  }

  void detach() {
    if (!_attached) return;
    _attached = false;
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
  }

  void _onTimings(List<FrameTiming> timings) {
    if (_manualOverride || kDebugMode) return;
    for (final timing in timings) {
      final ms = timing.totalSpan.inMicroseconds / 1000.0;
      _recentFrameMs.add(ms);
      if (_recentFrameMs.length > 24) {
        _recentFrameMs.removeAt(0);
      }
    }
    if (_recentFrameMs.length >= 20) {
      final dropped = _recentFrameMs.where((ms) => ms > 22.0).length;
      if (dropped >= 14 && !lowPerformanceNotifier.value) {
        lowPerformanceNotifier.value = true;
      } else if (dropped <= 2 && lowPerformanceNotifier.value) {
        lowPerformanceNotifier.value = false;
      }
    }
  }
}
