import 'dart:async';

import 'package:taricordi/data/repositories/medicine_repository.dart';
import 'package:taricordi/data/repositories/settings_repository.dart';
import 'package:taricordi/domain/alarm_models.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/schedule_models.dart';
import 'package:taricordi/services/alarm_platform_gateway.dart';
import 'package:taricordi/services/dose_action_service.dart';
import 'package:taricordi/services/schedule_engine.dart';
import 'package:taricordi/services/stock_service.dart';

class ReminderCoordinator {
  ReminderCoordinator({
    required AlarmPlatformGateway gateway,
    required ScheduleEngine scheduleEngine,
    required DoseActionService doseActionService,
    required SettingsRepository settingsRepository,
    required MedicineRepository medicineRepository,
    required StockService stockService,
  })  : _gateway = gateway,
        _scheduleEngine = scheduleEngine,
        _doseActionService = doseActionService,
        _settingsRepo = settingsRepository,
        _medicineRepo = medicineRepository,
        _stockService = stockService;

  static const List<Duration> delayPresets = [
    Duration(minutes: 10),
    Duration(minutes: 30),
    Duration(hours: 1),
  ];

  static List<Duration> snoozePresetsFor(int defaultDelayMinutes) {
    final minutes = <int>{10, 30, 60};
    if (defaultDelayMinutes > 0) {
      minutes.add(defaultDelayMinutes);
    }
    final sorted = minutes.toList()..sort();
    return sorted.map((m) => Duration(minutes: m)).toList(growable: false);
  }

  final AlarmPlatformGateway _gateway;
  final ScheduleEngine _scheduleEngine;
  final DoseActionService _doseActionService;
  final SettingsRepository _settingsRepo;
  final MedicineRepository _medicineRepo;
  final StockService _stockService;

  final StreamController<ActiveReminderEvent> _activeReminderController =
      StreamController<ActiveReminderEvent>.broadcast();

  Stream<ActiveReminderEvent> get activeReminderStream => _activeReminderController.stream;

  Future<bool> resyncNextAlarm({DateTime? now}) async {
    final referenceNow = (now ?? DateTime.now()).toLocal();
    final overdueToday = await _scheduleEngine.getOverdueDosesForDay(now: referenceNow);
    final nextGroup = await _scheduleEngine.getNextPendingDoseGroup(after: referenceNow);

    if (overdueToday.isEmpty && nextGroup == null) {
      await _gateway.cancelScheduledAlarm();
      return true;
    }

    final settings = await _settingsRepo.getSettings();
    late final DateTime targetDueAt;
    late final List<ScheduledDose> targetDoses;

    if (overdueToday.isNotEmpty) {
      final reRemindAt = referenceNow.add(Duration(minutes: settings.reRemindIntervalMinutes));
      if (nextGroup == null || reRemindAt.isBefore(nextGroup.dueAt)) {
        targetDueAt = reRemindAt;
        targetDoses = overdueToday;
      } else if (nextGroup.dueAt.isBefore(reRemindAt)) {
        targetDueAt = nextGroup.dueAt;
        targetDoses = nextGroup.doses;
      } else {
        targetDueAt = nextGroup.dueAt;
        final merged = <String, ScheduledDose>{};
        for (final d in [...overdueToday, ...nextGroup.doses]) {
          merged['${d.medicine.id}:${d.scheduledAt.toUtc().millisecondsSinceEpoch}'] = d;
        }
        targetDoses = merged.values.toList(growable: false);
      }
    } else {
      targetDueAt = nextGroup!.dueAt;
      targetDoses = nextGroup.doses;
    }

    final summary = targetDoses
        .map((d) => '${d.medicine.name} (${_formatQuantity(d.expectedQuantity)})')
        .join(', ');

    final payload = AlarmPayload.forGroup(
      dueAt: targetDueAt,
      doses: targetDoses
          .map(
            (d) => DoseRef(
              medicineId: d.medicine.id,
              scheduledAt: d.scheduledAt,
            ),
          )
          .toList(growable: false),
      title: 'Taricordi',
      body: summary,
      reminderMode: settings.reminderMode.name,
      reRemindIntervalMinutes: settings.reRemindIntervalMinutes,
    );

    try {
      await _gateway.scheduleExactAlarm(payload);
      return true;
    } on ExactAlarmPermissionException {
      return false;
    }
  }

  Future<void> handleAlarmTriggered(
    AlarmPayload payload, {
    DateTime? now,
    bool alreadyNotified = false,
  }) async {
    final referenceNow = now ?? DateTime.now();
    final activeItems = <ActiveReminderItem>[];

    for (final ref in payload.doses) {
      final medWithSlots = await _medicineRepo.getMedicineById(ref.medicineId);
      if (medWithSlots == null || medWithSlots.medicine.isPaused) continue;

      final scheduledLocal = ref.scheduledAt.toLocal();
      final dayStart = DateTime(scheduledLocal.year, scheduledLocal.month, scheduledLocal.day);
      final dayEnd = dayStart.add(const Duration(days: 2));

      final doses = await _scheduleEngine.getDosesForRange(
        dayStart.subtract(const Duration(days: 1)),
        dayEnd,
        now: referenceNow,
      );

      ScheduledDose? matched;
      for (final d in doses) {
        if (d.medicine.id == ref.medicineId &&
            d.scheduledAt.toUtc().millisecondsSinceEpoch ==
                ref.scheduledAt.toUtc().millisecondsSinceEpoch) {
          matched = d;
          break;
        }
      }

      if (matched == null) continue;
      if (matched.status == ScheduledDoseStatus.taken ||
          matched.status == ScheduledDoseStatus.skipped) {
        continue;
      }

      final stockStatus = _stockService.computeStockStatus(medWithSlots, now: referenceNow);
      activeItems.add(ActiveReminderItem(dose: matched, stockStatus: stockStatus));
    }

    if (activeItems.isNotEmpty) {
      final event = ActiveReminderEvent(
        notificationId: payload.notificationId,
        dueAt: payload.dueAt,
        items: List<ActiveReminderItem>.unmodifiable(activeItems),
      );

      final settings = await _settingsRepo.getSettings();
      if (settings.reminderMode == ReminderMode.lockscreenPopup) {
        if (!alreadyNotified) {
          await _gateway.showLockscreenAlarm(event);
        }
        if (!_activeReminderController.isClosed) {
          _activeReminderController.add(event);
        }
      } else {
        if (!alreadyNotified) {
          await _gateway.showStandardNotification(event);
        }
      }
    } else if (alreadyNotified) {
      await _gateway.cancelNotification(payload.notificationId);
    }

    await resyncNextAlarm(now: referenceNow);
  }

  Future<void> handlePlatformNotificationAction(
    String action,
    int? notificationId,
    AlarmPayload payload, {
    DateTime? now,
  }) async {
    switch (action) {
      case 'it.radeox.taricordi.ACTION_CONFIRM':
        await handleActionConfirm(payload.doses, notificationId: notificationId, now: now);
        break;
      case 'it.radeox.taricordi.ACTION_SKIP':
        await handleActionSkip(payload.doses, notificationId: notificationId, now: now);
        break;
      case 'it.radeox.taricordi.ACTION_DELAY':
        await handleActionDelay(payload.doses, notificationId: notificationId, now: now);
        break;
      case 'it.radeox.taricordi.ACTION_DISMISS':
        await handleActionDismiss(payload.doses, notificationId: notificationId, now: now);
        break;
    }
  }

  String _formatQuantity(double value) {
    return value == value.roundToDouble() ? value.toInt().toString() : value.toString();
  }

  Future<void> handleActionConfirm(
    List<DoseRef> targets, {
    int? notificationId,
    String? note,
    DateTime? now,
  }) async {
    final referenceNow = now ?? DateTime.now();
    for (final ref in targets) {
      await _doseActionService.confirmDose(
        ref.medicineId,
        ref.scheduledAt,
        note: note,
        now: referenceNow,
      );
    }
    if (notificationId != null) {
      await _gateway.cancelNotification(notificationId);
    }
    await resyncNextAlarm(now: referenceNow);
  }

  Future<void> handleActionSkip(
    List<DoseRef> targets, {
    int? notificationId,
    String? note,
    DateTime? now,
  }) async {
    final referenceNow = now ?? DateTime.now();
    for (final ref in targets) {
      await _doseActionService.skipDose(
        ref.medicineId,
        ref.scheduledAt,
        note: note,
        now: referenceNow,
      );
    }
    if (notificationId != null) {
      await _gateway.cancelNotification(notificationId);
    }
    await resyncNextAlarm(now: referenceNow);
  }

  Future<void> handleActionDelay(
    List<DoseRef> targets, {
    Duration? delay,
    int? notificationId,
    String? note,
    DateTime? now,
  }) async {
    final referenceNow = now ?? DateTime.now();
    for (final ref in targets) {
      await _doseActionService.delayDose(
        ref.medicineId,
        ref.scheduledAt,
        delay: delay,
        note: note,
        now: referenceNow,
      );
    }
    if (notificationId != null) {
      await _gateway.cancelNotification(notificationId);
    }
    await resyncNextAlarm(now: referenceNow);
  }

  Future<void> handleActionDismiss(
    List<DoseRef> targets, {
    int? notificationId,
    DateTime? now,
  }) async {
    final referenceNow = now ?? DateTime.now();
    final settings = await _settingsRepo.getSettings();
    final reRemindDelay = Duration(minutes: settings.reRemindIntervalMinutes);

    for (final ref in targets) {
      await _doseActionService.delayDose(
        ref.medicineId,
        ref.scheduledAt,
        delay: reRemindDelay,
        now: referenceNow,
      );
    }
    if (notificationId != null) {
      await _gateway.cancelNotification(notificationId);
    }
    await resyncNextAlarm(now: referenceNow);
  }

  Future<void> handleSystemResync({DateTime? now}) async {
    await resyncNextAlarm(now: now);
  }

  Future<void> dispose() async {
    await _activeReminderController.close();
  }
}
