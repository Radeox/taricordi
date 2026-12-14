import 'package:taricordi/domain/schedule_models.dart';

class ExactAlarmPermissionException implements Exception {
  const ExactAlarmPermissionException([this.message = 'SCHEDULE_EXACT_ALARM permission not granted']);
  final String message;

  @override
  String toString() => 'ExactAlarmPermissionException: $message';
}

class DoseRef {
  const DoseRef({
    required this.medicineId,
    required this.scheduledAt,
    this.label,
  });

  final int medicineId;
  final DateTime scheduledAt;
  final String? label;

  Map<String, dynamic> toJson() => {
        'medicineId': medicineId,
        'scheduledAt': scheduledAt.toUtc().millisecondsSinceEpoch,
        if (label != null) 'label': label,
      };

  factory DoseRef.fromJson(Map<String, dynamic> json) {
    final medId = json['medicineId'];
    final schedMs = json['scheduledAt'];
    if (medId is! int || schedMs is! int) {
      throw const FormatException('Invalid DoseRef JSON');
    }
    return DoseRef(
      medicineId: medId,
      scheduledAt: DateTime.fromMillisecondsSinceEpoch(schedMs, isUtc: true),
      label: json['label'] is String ? json['label'] as String : null,
    );
  }
}

class AlarmPayload {
  const AlarmPayload({
    required this.notificationId,
    required this.dueAt,
    required this.doses,
    this.title,
    this.body,
    this.reminderMode,
    this.reRemindIntervalMinutes,
    this.defaultDelayMinutes,
  });

  factory AlarmPayload.forGroup({
    required DateTime dueAt,
    required List<DoseRef> doses,
    String? title,
    String? body,
    String? reminderMode,
    int? reRemindIntervalMinutes,
    int? defaultDelayMinutes,
  }) {
    if (doses.isEmpty) {
      throw ArgumentError('AlarmPayload must contain at least one DoseRef');
    }
    final utcDue = dueAt.toUtc();
    final minuteEpoch = utcDue.millisecondsSinceEpoch ~/ 60000;
    final id = (minuteEpoch & 0x7FFFFFFF);
    return AlarmPayload(
      notificationId: id == 0 ? 1 : id,
      dueAt: utcDue,
      doses: List<DoseRef>.unmodifiable(doses),
      title: title,
      body: body,
      reminderMode: reminderMode,
      reRemindIntervalMinutes: reRemindIntervalMinutes,
      defaultDelayMinutes: defaultDelayMinutes,
    );
  }

  final int notificationId;
  final DateTime dueAt;
  final List<DoseRef> doses;
  final String? title;
  final String? body;
  final String? reminderMode;
  final int? reRemindIntervalMinutes;
  final int? defaultDelayMinutes;

  Map<String, dynamic> toJson() => {
        'notificationId': notificationId,
        'dueAt': dueAt.toUtc().millisecondsSinceEpoch,
        'doses': doses.map((d) => d.toJson()).toList(growable: false),
        if (title != null) 'title': title,
        if (body != null) 'body': body,
        if (reminderMode != null) 'reminderMode': reminderMode,
        if (reRemindIntervalMinutes != null) 'reRemindIntervalMinutes': reRemindIntervalMinutes,
        if (defaultDelayMinutes != null) 'defaultDelayMinutes': defaultDelayMinutes,
      };

  factory AlarmPayload.fromJson(Map<String, dynamic> json) {
    final notificationId = json['notificationId'];
    final dueAtMs = json['dueAt'];
    final rawDoses = json['doses'];
    if (notificationId is! int || dueAtMs is! int || rawDoses is! List || rawDoses.isEmpty) {
      throw const FormatException('Invalid AlarmPayload JSON');
    }
    final doses = rawDoses.map((entry) {
      if (entry is! Map) {
        throw const FormatException('Invalid DoseRef entry in AlarmPayload');
      }
      return DoseRef.fromJson(Map<String, dynamic>.from(entry));
    }).toList(growable: false);

    return AlarmPayload(
      notificationId: notificationId,
      dueAt: DateTime.fromMillisecondsSinceEpoch(dueAtMs, isUtc: true),
      doses: List<DoseRef>.unmodifiable(doses),
      title: json['title'] is String ? json['title'] as String : null,
      body: json['body'] is String ? json['body'] as String : null,
      reminderMode: json['reminderMode'] is String ? json['reminderMode'] as String : null,
      reRemindIntervalMinutes:
          json['reRemindIntervalMinutes'] is int ? json['reRemindIntervalMinutes'] as int : null,
      defaultDelayMinutes:
          json['defaultDelayMinutes'] is int ? json['defaultDelayMinutes'] as int : null,
    );
  }
}

class ActiveReminderItem {
  const ActiveReminderItem({
    required this.dose,
    required this.stockStatus,
  });

  final ScheduledDose dose;
  final StockStatus stockStatus;
}

class ActiveReminderEvent {
  const ActiveReminderEvent({
    required this.notificationId,
    required this.dueAt,
    required this.items,
    this.notificationBody,
  });

  final int notificationId;
  final DateTime dueAt;
  final List<ActiveReminderItem> items;
  final String? notificationBody;
}

enum ReminderPermission {
  notifications,
  exactAlarms,
  fullScreenIntent,
  batteryOptimization,
}

class PlatformPermissionSnapshot {
  const PlatformPermissionSnapshot({
    required this.notificationsGranted,
    required this.exactAlarmsGranted,
    required this.fullScreenIntentGranted,
    required this.batteryOptimizationIgnored,
  });

  final bool notificationsGranted;
  final bool exactAlarmsGranted;
  final bool fullScreenIntentGranted;
  final bool batteryOptimizationIgnored;
}

class ReminderHealthStatus {
  const ReminderHealthStatus({
    required this.resolvedCount,
    required this.totalChecks,
    required this.missingRequirements,
  });

  final int resolvedCount;
  final int totalChecks;
  final Set<ReminderPermission> missingRequirements;

  bool get isFullyReady => missingRequirements.isEmpty;
}
