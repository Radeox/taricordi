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
    final referenceNow = now ?? DateTime.now();
    final nextGroup = await _scheduleEngine.getNextPendingDoseGroup(after: referenceNow);
    if (nextGroup == null) {
      await _gateway.cancelScheduledAlarm();
      return true;
    }

    final payload = AlarmPayload.forGroup(
      dueAt: nextGroup.dueAt,
      doses: nextGroup.doses
          .map(
            (d) => DoseRef(
              medicineId: d.medicine.id,
              scheduledAt: d.scheduledAt,
            ),
          )
          .toList(growable: false),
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
        await _gateway.showLockscreenAlarm(event);
        if (!_activeReminderController.isClosed) {
          _activeReminderController.add(event);
        }
      } else {
        await _gateway.showStandardNotification(event);
      }
    }

    await resyncNextAlarm(now: payload.dueAt.toLocal());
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
