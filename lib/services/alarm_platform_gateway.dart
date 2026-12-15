import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:taricordi/domain/alarm_models.dart';
import 'package:taricordi/domain/dose_formatting.dart';
import 'package:taricordi/domain/enums.dart';

typedef AlarmTriggeredCallback = Future<void> Function(
  AlarmPayload payload, {
  required bool alreadyNotified,
});
typedef NotificationActionCallback = Future<void> Function(
  String action,
  int? notificationId,
  AlarmPayload payload, {
  DateTime? actedAt,
});
typedef SystemResyncCallback = Future<void> Function();

abstract class AlarmPlatformGateway {
  Future<void> scheduleExactAlarm(
    AlarmPayload payload, {
    List<AlarmPayload> upcomingAlarms = const [],
  });
  Future<void> cancelScheduledAlarm();
  Future<void> setReminderMode(ReminderMode mode);
  Future<void> showLockscreenAlarm(ActiveReminderEvent event);
  Future<void> showStandardNotification(ActiveReminderEvent event);
  Future<void> cancelNotification(int notificationId);
  Future<PlatformPermissionSnapshot> checkPermissions();
  Future<void> openPermissionSettings(ReminderPermission permission);
  Future<void> bindHandlers({
    required AlarmTriggeredCallback onAlarmTriggered,
    required NotificationActionCallback onNotificationAction,
    required SystemResyncCallback onSystemResync,
  });
  void unbindHandlers();
}

class FakeAlarmPlatformGateway implements AlarmPlatformGateway {
  final List<AlarmPayload> scheduledAlarms = [];
  final List<List<AlarmPayload>> scheduledUpcomingAlarms = [];
  int cancelScheduledAlarmCount = 0;
  final List<ReminderMode> syncedReminderModes = [];
  final List<ActiveReminderEvent> shownLockscreenAlarms = [];
  final List<ActiveReminderEvent> shownStandardNotifications = [];
  final List<int> cancelledNotificationIds = [];
  final List<ReminderPermission> openedPermissionSettings = [];

  bool throwExactAlarmPermissionOnSchedule = false;

  AlarmTriggeredCallback? _onAlarmTriggered;
  NotificationActionCallback? _onNotificationAction;
  SystemResyncCallback? _onSystemResync;

  PlatformPermissionSnapshot permissionSnapshot = const PlatformPermissionSnapshot(
    notificationsGranted: true,
    exactAlarmsGranted: true,
    fullScreenIntentGranted: true,
    batteryOptimizationIgnored: true,
  );

  @override
  Future<void> bindHandlers({
    required AlarmTriggeredCallback onAlarmTriggered,
    required NotificationActionCallback onNotificationAction,
    required SystemResyncCallback onSystemResync,
  }) async {
    _onAlarmTriggered = onAlarmTriggered;
    _onNotificationAction = onNotificationAction;
    _onSystemResync = onSystemResync;
  }

  @override
  void unbindHandlers() {
    _onAlarmTriggered = null;
    _onNotificationAction = null;
    _onSystemResync = null;
  }

  Future<void> simulateAlarmTriggered(
    AlarmPayload payload, {
    bool alreadyNotified = false,
  }) async {
    await _onAlarmTriggered?.call(payload, alreadyNotified: alreadyNotified);
  }

  Future<void> simulateNotificationAction(
    String action,
    int? notificationId,
    AlarmPayload payload, {
    DateTime? actedAt,
  }) async {
    await _onNotificationAction?.call(action, notificationId, payload, actedAt: actedAt);
  }

  Future<void> simulateSystemResync() async {
    await _onSystemResync?.call();
  }

  @override
  Future<void> scheduleExactAlarm(
    AlarmPayload payload, {
    List<AlarmPayload> upcomingAlarms = const [],
  }) async {
    if (throwExactAlarmPermissionOnSchedule) {
      throw const ExactAlarmPermissionException();
    }
    scheduledAlarms.add(payload);
    scheduledUpcomingAlarms.add(List<AlarmPayload>.unmodifiable(upcomingAlarms));
  }

  @override
  Future<void> cancelScheduledAlarm() async {
    cancelScheduledAlarmCount++;
  }

  @override
  Future<void> setReminderMode(ReminderMode mode) async {
    syncedReminderModes.add(mode);
  }

  @override
  Future<void> showLockscreenAlarm(ActiveReminderEvent event) async {
    shownLockscreenAlarms.add(event);
  }

  @override
  Future<void> showStandardNotification(ActiveReminderEvent event) async {
    shownStandardNotifications.add(event);
  }

  @override
  Future<void> cancelNotification(int notificationId) async {
    cancelledNotificationIds.add(notificationId);
  }

  @override
  Future<PlatformPermissionSnapshot> checkPermissions() async {
    return permissionSnapshot;
  }

  @override
  Future<void> openPermissionSettings(ReminderPermission permission) async {
    openedPermissionSettings.add(permission);
  }
}

class AndroidAlarmPlatformGateway implements AlarmPlatformGateway {
  AndroidAlarmPlatformGateway({
    MethodChannel? channel,
  }) : _channel = channel ?? const MethodChannel(channelName);

  static const String channelName = 'it.radeox.taricordi/alarms';
  final MethodChannel _channel;

  @override
  Future<void> scheduleExactAlarm(
    AlarmPayload payload, {
    List<AlarmPayload> upcomingAlarms = const [],
  }) async {
    try {
      await _channel.invokeMethod<void>('scheduleExactAlarm', {
        'triggerAtMillis': payload.dueAt.toUtc().millisecondsSinceEpoch,
        'payloadJson': jsonEncode(payload.toJson()),
        'upcomingAlarms': upcomingAlarms
            .map(
              (u) => {
                'triggerAtMillis': u.dueAt.toUtc().millisecondsSinceEpoch,
                'payloadJson': jsonEncode(u.toJson()),
              },
            )
            .toList(growable: false),
      });
    } on PlatformException catch (e) {
      if (e.code == 'EXACT_ALARM_PERMISSION_DENIED') {
        throw ExactAlarmPermissionException(e.message ?? 'Exact alarm permission denied');
      }
      rethrow;
    }
  }

  @override
  Future<void> cancelScheduledAlarm() async {
    await _channel.invokeMethod<void>('cancelScheduledAlarm');
  }

  @override
  Future<void> setReminderMode(ReminderMode mode) async {
    try {
      await _channel.invokeMethod<void>('setReminderMode', {
        'reminderMode': mode.name,
      });
    } on MissingPluginException {
      // Ignore in headless/non-Android environments.
    }
  }

  @override
  Future<void> showLockscreenAlarm(ActiveReminderEvent event) async {
    await _channel.invokeMethod<void>('showLockscreenAlarm', _serializeEvent(event));
  }

  @override
  Future<void> showStandardNotification(ActiveReminderEvent event) async {
    await _channel.invokeMethod<void>('showStandardNotification', _serializeEvent(event));
  }

  @override
  Future<void> cancelNotification(int notificationId) async {
    await _channel.invokeMethod<void>('cancelNotification', {'notificationId': notificationId});
  }

  @override
  Future<PlatformPermissionSnapshot> checkPermissions() async {
    final map = await _channel.invokeMapMethod<String, dynamic>('checkPermissions') ?? const {};
    return PlatformPermissionSnapshot(
      notificationsGranted: map['notificationsGranted'] == true,
      exactAlarmsGranted: map['exactAlarmsGranted'] == true,
      fullScreenIntentGranted: map['fullScreenIntentGranted'] == true,
      batteryOptimizationIgnored: map['batteryOptimizationIgnored'] == true,
    );
  }

  @override
  Future<void> openPermissionSettings(ReminderPermission permission) async {
    await _channel.invokeMethod<void>('openPermissionSettings', {'permission': permission.name});
  }

  @override
  Future<void> bindHandlers({
    required AlarmTriggeredCallback onAlarmTriggered,
    required NotificationActionCallback onNotificationAction,
    required SystemResyncCallback onSystemResync,
  }) async {
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'onAlarmTriggered':
          final args = call.arguments;
          if (args is Map) {
            final payloadJson = args['payloadJson'];
            final alreadyNotified = args['alreadyNotified'] == true;
            if (payloadJson is String) {
              final payload = _tryParsePayload(payloadJson);
              if (payload != null) {
                await onAlarmTriggered(payload, alreadyNotified: alreadyNotified);
              }
            }
          }
          break;
        case 'onNotificationAction':
          final args = call.arguments;
          if (args is Map) {
            final action = args['action'];
            final rawNotifId = args['notificationId'];
            final payloadJson = args['payloadJson'];
            final rawActedAt = args['actedAtMillis'];
            if (action is String && payloadJson is String) {
              final payload = _tryParsePayload(payloadJson);
              if (payload != null) {
                final notifId = rawNotifId is int && rawNotifId > 0 ? rawNotifId : null;
                final actedAt = rawActedAt is int && rawActedAt > 0
                    ? DateTime.fromMillisecondsSinceEpoch(rawActedAt, isUtc: true).toLocal()
                    : null;
                await onNotificationAction(action, notifId, payload, actedAt: actedAt);
              }
            }
          }
          break;
        case 'onSystemResync':
          await onSystemResync();
          break;
      }
    });

    try {
      final pending = await _channel.invokeMapMethod<String, dynamic>('drainPendingEvents');
      if (pending == null) return;

      final rawActions = pending['actions'];
      if (rawActions is List) {
        for (final entry in rawActions) {
          if (entry is! Map) continue;
          final action = entry['action'];
          final rawNotifId = entry['notificationId'];
          final payloadJson = entry['payloadJson'];
          final rawActedAt = entry['actedAtMillis'];
          if (action is String && payloadJson is String) {
            final payload = _tryParsePayload(payloadJson);
            if (payload != null) {
              final notifId = rawNotifId is int && rawNotifId > 0 ? rawNotifId : null;
              final actedAt = rawActedAt is int && rawActedAt > 0
                  ? DateTime.fromMillisecondsSinceEpoch(rawActedAt, isUtc: true).toLocal()
                  : null;
              await onNotificationAction(action, notifId, payload, actedAt: actedAt);
            }
          }
        }
      }

      final rawAlarmEvent = pending['alarmEvent'];
      if (rawAlarmEvent is Map) {
        final payloadJson = rawAlarmEvent['payloadJson'];
        final alreadyNotified = rawAlarmEvent['alreadyNotified'] == true;
        if (payloadJson is String) {
          final payload = _tryParsePayload(payloadJson);
          if (payload != null) {
            await onAlarmTriggered(payload, alreadyNotified: alreadyNotified);
          }
        }
      }
    } on MissingPluginException {
      // Non-Android / test environment without platform channel implementation.
    }
  }

  @override
  void unbindHandlers() {
    _channel.setMethodCallHandler(null);
  }

  AlarmPayload? _tryParsePayload(String payloadJson) {
    try {
      final decoded = jsonDecode(payloadJson);
      if (decoded is Map<String, dynamic>) {
        return AlarmPayload.fromJson(decoded);
      }
      if (decoded is Map) {
        return AlarmPayload.fromJson(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {
      // Ignore malformed payloads.
    }
    return null;
  }

  Map<String, dynamic> _serializeEvent(ActiveReminderEvent event) {
    final fallbackL10n = resolveNotificationLocalizations(LocalePreference.system);
    final summary =
        (event.notificationBody != null && event.notificationBody!.trim().isNotEmpty)
            ? event.notificationBody!
            : formatDosesNotificationBody(
                event.items.map((i) => i.dose),
                fallbackL10n,
              );
    final payload = AlarmPayload(
      notificationId: event.notificationId,
      dueAt: event.dueAt,
      doses: event.items
          .map(
            (i) => DoseRef(
              medicineId: i.dose.medicine.id,
              scheduledAt: i.dose.scheduledAt,
              label: formatDoseNotificationLabel(i.dose, fallbackL10n),
            ),
          )
          .toList(growable: false),
    );
    return {
      'notificationId': event.notificationId,
      'title': 'Taricordi',
      'body': summary,
      'payloadJson': jsonEncode(payload.toJson()),
    };
  }
}
