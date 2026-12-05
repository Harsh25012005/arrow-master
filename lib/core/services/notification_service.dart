import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

enum ReminderKind { dailyReward, freeGift, streakSave }

class NotificationSchedulePlan {
  const NotificationSchedulePlan({
    required this.scheduledLocal,
    required this.dayKey,
    required this.kind,
  });

  final DateTime scheduledLocal;
  final String dayKey;
  final ReminderKind kind;

  /// Computes at most ONE reminder per calendar day in the user's local
  /// timezone. Returns `null` if [remindersEnabled] is `false`.
  static NotificationSchedulePlan? computeNext({
    required DateTime nowLocal,
    required bool remindersEnabled,
    required bool canClaimDailyToday,
    DateTime? freeGiftReadyAtLocal,
  }) {
    if (!remindersEnabled) return null;

    // 1. If today's daily reward has NOT been claimed yet and it's before 19:00,
    // schedule a single evening streak-save reminder at 19:30 local today.
    if (canClaimDailyToday && nowLocal.hour < 19) {
      final evening = DateTime(
        nowLocal.year,
        nowLocal.month,
        nowLocal.day,
        19,
        30,
      );
      return NotificationSchedulePlan(
        scheduledLocal: evening,
        dayKey: _dateKey(evening),
        kind: ReminderKind.streakSave,
      );
    }

    // 2. Otherwise schedule tomorrow morning at 10:00 AM local (never more than
    // one notification per calendar day; Free Gift if already tomorrow morning
    // still collapses into tomorrow's single daily slot).
    final tomorrow = DateTime(
      nowLocal.year,
      nowLocal.month,
      nowLocal.day,
    ).add(const Duration(days: 1));
    final morning = DateTime(
      tomorrow.year,
      tomorrow.month,
      tomorrow.day,
      10,
      0,
    );

    final kind = freeGiftReadyAtLocal != null &&
            !freeGiftReadyAtLocal.isAfter(morning) &&
            !canClaimDailyToday
        ? ReminderKind.freeGift
        : ReminderKind.dailyReward;

    return NotificationSchedulePlan(
      scheduledLocal: morning,
      dayKey: _dateKey(morning),
      kind: kind,
    );
  }

  static String _dateKey(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-'
      '${dt.month.toString().padLeft(2, '0')}-'
      '${dt.day.toString().padLeft(2, '0')}';
}

/// Manages local reminder notifications safely across Android 13+.
///
/// - Requests notification permission ONLY after the player claims their first
///   Daily Reward (never on cold app launch).
/// - Uses a single stable notification ID ([_dailyReminderId]) so scheduling
///   automatically enforces <= 1 reminder per day.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const int _dailyReminderId = 1001;
  static const String _channelId = 'arrow_master_reminders';
  static const String _channelName = 'Daily Reminders';
  static const String _channelDescription =
      'Gentle daily reward and streak reminders for Arrow Master.';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool _tzReady = false;
  bool _permissionRequested = false;

  /// Exposed for tests & diagnostics: last scheduled calendar day (`YYYY-MM-DD`).
  String? _lastScheduledDayKey;
  NotificationSchedulePlan? _lastPlan;
  String? get lastScheduledDayKey => _lastScheduledDayKey;
  NotificationSchedulePlan? get lastPlan => _lastPlan;

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      tz_data.initializeTimeZones();
      try {
        final tzInfo = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(tzInfo.identifier));
      } catch (_) {
        tz.setLocalLocation(tz.UTC);
      }
      _tzReady = true;

      const initSettings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      );
      await _plugin.initialize(settings: initSettings);
      _initialized = true;
    } catch (_) {
      _initialized = false;
    }
  }

  /// Requests Android 13+ notification runtime permission AFTER the player's
  /// first daily reward claim (never during startup).
  Future<bool> requestPermissionAfterFirstDailyClaim() async {
    if (_permissionRequested) return true;
    _permissionRequested = true;
    if (!_initialized) await initialize();
    if (!_initialized || defaultTargetPlatform != TargetPlatform.android) {
      return false;
    }
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final granted = await android?.requestNotificationsPermission();
      return granted ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Cancels any pending daily/gift reminders immediately (called on claim or
  /// when the user turns Reminders off in Settings).
  Future<void> cancelPendingReminders() async {
    _lastScheduledDayKey = null;
    _lastPlan = null;
    if (!_initialized) return;
    try {
      await _plugin.cancel(id: _dailyReminderId);
    } catch (_) {}
  }

  /// Schedules at most one upcoming reminder in the player's local timezone.
  Future<void> scheduleDailyReminder({
    required bool remindersEnabled,
    required bool canClaimDailyToday,
    DateTime? freeGiftReadyAtLocal,
    String title = 'Arrow Master',
    String dailyBody = 'Your Daily Reward chest is ready to claim!',
    String giftBody = 'Your Free Shop Gift is ready to open!',
    String streakBody = "Keep your streak alive! Claim today's bonus coins.",
  }) async {
    if (!remindersEnabled) {
      await cancelPendingReminders();
      return;
    }

    final plan = NotificationSchedulePlan.computeNext(
      nowLocal: DateTime.now(),
      remindersEnabled: remindersEnabled,
      canClaimDailyToday: canClaimDailyToday,
      freeGiftReadyAtLocal: freeGiftReadyAtLocal,
    );
    if (plan == null) {
      await cancelPendingReminders();
      return;
    }

    if (!_initialized) await initialize();
    if (!_initialized || !_tzReady) return;

    final body = switch (plan.kind) {
      ReminderKind.dailyReward => dailyBody,
      ReminderKind.freeGift => giftBody,
      ReminderKind.streakSave => streakBody,
    };

    try {
      // Single ID automatically replaces any previous pending slot for the day.
      await _plugin.cancel(id: _dailyReminderId);
      final targetTz = tz.TZDateTime.from(plan.scheduledLocal, tz.local);
      await _plugin.zonedSchedule(
        id: _dailyReminderId,
        scheduledDate: targetTz,
        title: title,
        body: body,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            channelDescription: _channelDescription,
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
        ),
      );
      _lastScheduledDayKey = plan.dayKey;
      _lastPlan = plan;
    } catch (_) {}
  }
}
