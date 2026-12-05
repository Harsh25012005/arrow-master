import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

import 'analytics_service.dart';

/// Privacy-safe Firebase Analytics + Crashlytics implementation.
///
/// Fails gracefully to a local no-op whenever `google-services.json` is absent
/// or the user disables "Share anonymous usage data" in Settings.
class FirebaseAnalyticsService extends AnalyticsService {
  FirebaseAnalyticsService._();
  static final FirebaseAnalyticsService instance = FirebaseAnalyticsService._();

  bool _ready = false;
  bool _collectionEnabled = true;

  bool get isReady => _ready;

  @override
  Future<void> initialize({required bool collectionEnabled}) async {
    _collectionEnabled = collectionEnabled;
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _ready = Firebase.apps.isNotEmpty;
    } catch (_) {
      _ready = false;
    }
    if (_ready) {
      await setCollectionEnabled(collectionEnabled);
    }
  }

  @override
  Future<void> setCollectionEnabled(bool enabled) async {
    _collectionEnabled = enabled;
    if (!_ready) return;
    try {
      await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(enabled);
      await FirebaseCrashlytics.instance
          .setCrashlyticsCollectionEnabled(enabled);
    } catch (_) {}
  }

  @override
  void recordFlutterError(FlutterErrorDetails details) {
    if (!_ready || !_collectionEnabled) return;
    try {
      unawaited(FirebaseCrashlytics.instance.recordFlutterFatalError(details));
    } catch (_) {}
  }

  @override
  void recordPlatformError(Object error, StackTrace stack) {
    if (!_ready || !_collectionEnabled) return;
    try {
      unawaited(
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true),
      );
    } catch (_) {}
  }

  @override
  void logEvent(String name, [Map<String, Object>? parameters]) {
    if (!_ready || !_collectionEnabled) return;
    try {
      unawaited(
        FirebaseAnalytics.instance.logEvent(
          name: name,
          parameters: parameters,
        ),
      );
    } catch (_) {}
  }
}
