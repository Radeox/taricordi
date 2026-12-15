import 'dart:async';

import 'package:taricordi/data/repositories/medicine_repository.dart';
import 'package:taricordi/data/repositories/settings_repository.dart';
import 'package:taricordi/domain/alarm_models.dart';
import 'package:taricordi/domain/dose_formatting.dart';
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
    final settings = await _settingsRepo.getSettings();
    await _gateway.setReminderMode(settings.reminderMode);

    final overdueToday = await _scheduleEngine.getOverdueDosesForDay(now: referenceNow);
    final upcomingGroups = await _scheduleEngine.getUpcomingPendingDoseGroups(
      after: referenceNow,
      maxGroups: 32,
    );
    final nextGroup = upcomingGroups.isEmpty ? null : upcomingGroups.first;

    if (overdueToday.isEmpty && nextGroup == null) {
      await _gateway.cancelScheduledAlarm();
      return true;
    }

    late final DateTime targetDueAt;
    late final List<ScheduledDose> targetDoses;
    late final List<ScheduledDoseGroup> remainingUpcomingGroups;

    if (overdueToday.isNotEmpty) {
      final reRemindAt = referenceNow.add(Duration(minutes: settings.reRemindIntervalMinutes));
      if (nextGroup == null || reRemindAt.isBefore(nextGroup.dueAt)) {
        targetDueAt = reRemindAt;
        targetDoses = _mergeAndSortDoses(overdueToday);
        remainingUpcomingGroups = upcomingGroups;
      } else {
        targetDueAt = nextGroup.dueAt;
        if (_isSameLocalDay(nextGroup.dueAt, referenceNow)) {
          targetDoses = _mergeAndSortDoses([...overdueToday, ...nextGroup.doses]);
        } else {
          targetDoses = _mergeAndSortDoses(nextGroup.doses);
        }
        remainingUpcomingGroups = upcomingGroups.skip(1).toList(growable: false);
      }
    } else {
      targetDueAt = nextGroup!.dueAt;
      targetDoses = _mergeAndSortDoses(nextGroup.doses);
      remainingUpcomingGroups = upcomingGroups.skip(1).toList(growable: false);
    }

    final l10n = resolveNotificationLocalizations(settings.localePreference);

    AlarmPayload buildPayload(DateTime dueAt, List<ScheduledDose> doses) {
      final summary = formatDosesNotificationBody(doses, l10n);
      return AlarmPayload.forGroup(
        dueAt: dueAt,
        doses: doses
            .map(
              (d) => DoseRef(
                medicineId: d.medicine.id,
                scheduledAt: d.scheduledAt,
                label: formatDoseNotificationLabel(d, l10n),
              ),
            )
            .toList(growable: false),
        title: 'Taricordi',
        body: summary,
        reminderMode: settings.reminderMode.name,
        reRemindIntervalMinutes: settings.reRemindIntervalMinutes,
        defaultDelayMinutes: settings.defaultDelayMinutes,
      );
    }

    final payload = buildPayload(targetDueAt, targetDoses);
    final upcomingPayloads = remainingUpcomingGroups
        .map((g) => buildPayload(g.dueAt, _mergeAndSortDoses(g.doses)))
        .toList(growable: false);

    try {
      await _gateway.scheduleExactAlarm(payload, upcomingAlarms: upcomingPayloads);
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
    final referenceNow = (now ?? DateTime.now()).toLocal();
    final resolvedDoses = <String, ScheduledDose>{};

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

      resolvedDoses['${matched.medicine.id}:${matched.scheduledAt.toUtc().millisecondsSinceEpoch}'] =
          matched;
    }

    final overdueToday = await _scheduleEngine.getOverdueDosesForDay(now: referenceNow);
    for (final overdue in overdueToday) {
      resolvedDoses['${overdue.medicine.id}:${overdue.scheduledAt.toUtc().millisecondsSinceEpoch}'] =
          overdue;
    }

    final mergedDoses = _mergeAndSortDoses(resolvedDoses.values);
    final activeItems = <ActiveReminderItem>[];
    for (final dose in mergedDoses) {
      final medWithSlots = await _medicineRepo.getMedicineById(dose.medicine.id);
      if (medWithSlots == null || medWithSlots.medicine.isPaused) continue;
      final stockStatus = _stockService.computeStockStatus(medWithSlots, now: referenceNow);
      activeItems.add(ActiveReminderItem(dose: dose, stockStatus: stockStatus));
    }

    if (activeItems.isNotEmpty) {
      final settings = await _settingsRepo.getSettings();
      final l10n = resolveNotificationLocalizations(settings.localePreference);
      final event = ActiveReminderEvent(
        notificationId: payload.notificationId,
        dueAt: payload.dueAt,
        items: List<ActiveReminderItem>.unmodifiable(activeItems),
        notificationBody: formatDosesNotificationBody(
          activeItems.map((i) => i.dose),
          l10n,
        ),
      );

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

  bool _isSameLocalDay(DateTime a, DateTime b) {
    final la = a.toLocal();
    final lb = b.toLocal();
    return la.year == lb.year && la.month == lb.month && la.day == lb.day;
  }

  List<ScheduledDose> _mergeAndSortDoses(Iterable<ScheduledDose> doses) {
    final merged = <String, ScheduledDose>{};
    for (final d in doses) {
      merged['${d.medicine.id}:${d.scheduledAt.toUtc().millisecondsSinceEpoch}'] = d;
    }
    final list = merged.values.toList()
      ..sort((a, b) {
        final t = a.effectiveDueAt.compareTo(b.effectiveDueAt);
        if (t != 0) return t;
        final n = a.medicine.name.toLowerCase().compareTo(b.medicine.name.toLowerCase());
        return n != 0 ? n : a.medicine.id.compareTo(b.medicine.id);
      });
    return List<ScheduledDose>.unmodifiable(list);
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
