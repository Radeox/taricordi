import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:taricordi/domain/alarm_models.dart';

abstract class AlarmPlatformGateway {
  Future<void> scheduleExactAlarm(AlarmPayload payload);
  Future<void> cancelScheduledAlarm();
  Future<void> showLockscreenAlarm(ActiveReminderEvent event);
  Future<void> showStandardNotification(ActiveReminderEvent event);
  Future<void> cancelNotification(int notificationId);
  Future<PlatformPermissionSnapshot> checkPermissions();
  Future<void> openPermissionSettings(ReminderPermission permission);
}

class FakeAlarmPlatformGateway implements AlarmPlatformGateway {
  final List<AlarmPayload> scheduledAlarms = [];
  int cancelScheduledAlarmCount = 0;
  final List<ActiveReminderEvent> shownLockscreenAlarms = [];
  final List<ActiveReminderEvent> shownStandardNotifications = [];
  final List<int> cancelledNotificationIds = [];
  final List<ReminderPermission> openedPermissionSettings = [];

  bool throwExactAlarmPermissionOnSchedule = false;

  PlatformPermissionSnapshot permissionSnapshot = const PlatformPermissionSnapshot(
    notificationsGranted: true,
    exactAlarmsGranted: true,
    fullScreenIntentGranted: true,
    batteryOptimizationIgnored: true,
  );

  @override
  Future<void> scheduleExactAlarm(AlarmPayload payload) async {
    if (throwExactAlarmPermissionOnSchedule) {
      throw const ExactAlarmPermissionException();
    }
    scheduledAlarms.add(payload);
  }

  @override
  Future<void> cancelScheduledAlarm() async {
    cancelScheduledAlarmCount++;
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
  Future<void> scheduleExactAlarm(AlarmPayload payload) async {
    try {
      await _channel.invokeMethod<void>('scheduleExactAlarm', {
        'triggerAtMillis': payload.dueAt.toUtc().millisecondsSinceEpoch,
        'payloadJson': jsonEncode(payload.toJson()),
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

  Map<String, dynamic> _serializeEvent(ActiveReminderEvent event) {
    final summary = event.items
        .map((i) => '${i.dose.medicine.name} (${i.dose.expectedQuantity})')
        .join(', ');
    final payload = AlarmPayload(
      notificationId: event.notificationId,
      dueAt: event.dueAt,
      doses: event.items
          .map(
            (i) => DoseRef(
              medicineId: i.dose.medicine.id,
              scheduledAt: i.dose.scheduledAt,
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
