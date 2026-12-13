import 'package:taricordi/data/repositories/dose_log_repository.dart';
import 'package:taricordi/data/repositories/medicine_repository.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/exceptions.dart';
import 'package:taricordi/domain/models.dart';
import 'package:taricordi/domain/schedule_models.dart';

class ScheduleEngine {
  ScheduleEngine(this._medicineRepo, this._doseLogRepo);

  final MedicineRepository _medicineRepo;
  final DoseLogRepository _doseLogRepo;

  List<ScheduledDose> expandMedicineForRange(
    MedicineWithSlots item,
    List<DoseLog> logsForMedicine,
    DateTime rangeStart,
    DateTime rangeEnd, {
    DateTime? now,
  }) {
    if (!rangeEnd.isAfter(rangeStart)) {
      throw const DomainValidationException(
        code: 'invalid_range',
        field: 'rangeEnd',
        message: 'rangeEnd must be strictly after rangeStart.',
      );
    }

    final referenceNow = (now ?? DateTime.now()).toLocal();
    final localStart = rangeStart.toLocal();
    final localEnd = rangeEnd.toLocal();
    final med = item.medicine;
    final medStartLocal = med.startAt.toLocal();
    final medEndLocal = med.endAt?.toLocal();

    final logsByScheduledMs = <int, DoseLog>{
      for (final log in logsForMedicine) log.scheduledAt.toUtc().millisecondsSinceEpoch: log,
    };

    final seenScheduledMs = <int>{};
    final result = <ScheduledDose>[];

    if (!med.isPaused) {
      final firstDay = DateTime(localStart.year, localStart.month, localStart.day);
      final lastDay = DateTime(localEnd.year, localEnd.month, localEnd.day);
      final medStartDate = DateTime(medStartLocal.year, medStartLocal.month, medStartLocal.day);

      for (var day = firstDay;
          !day.isAfter(lastDay);
          day = DateTime(day.year, day.month, day.day + 1)) {
        if (!_matchesRecurrenceDay(med, medStartDate, day)) continue;

        for (final slot in item.slots) {
          final scheduledLocal = DateTime(day.year, day.month, day.day, slot.hour, slot.minute);
          if (scheduledLocal.isBefore(medStartLocal)) continue;
          if (medEndLocal != null && scheduledLocal.isAfter(medEndLocal)) continue;

          final keyMs = scheduledLocal.toUtc().millisecondsSinceEpoch;
          final log = logsByScheduledMs[keyMs];
          final effectiveDue =
              (log != null && log.status == DoseStatus.delayed && log.delayedUntil != null)
                  ? log.delayedUntil!.toLocal()
                  : scheduledLocal;

          final inRange = !effectiveDue.isBefore(localStart) && effectiveDue.isBefore(localEnd);
          if (!inRange) continue;

          seenScheduledMs.add(keyMs);
          result.add(
            _buildScheduledDose(
              med: med,
              slot: slot,
              scheduledLocal: scheduledLocal,
              log: log,
              referenceNow: referenceNow,
            ),
          );
        }
      }
    }

    // Include historical logs (e.g. for paused medicines) and delayed logs crossing into [rangeStart, rangeEnd)
    for (final log in logsForMedicine) {
      final keyMs = log.scheduledAt.toUtc().millisecondsSinceEpoch;
      if (seenScheduledMs.contains(keyMs)) continue;

      final scheduledLocal = log.scheduledAt.toLocal();
      final effectiveDue =
          (log.status == DoseStatus.delayed && log.delayedUntil != null)
              ? log.delayedUntil!.toLocal()
              : scheduledLocal;

      final inRange = !effectiveDue.isBefore(localStart) && effectiveDue.isBefore(localEnd);
      if (!inRange) continue;

      final matchingSlot = _findMatchingSlot(item.slots, scheduledLocal);
      seenScheduledMs.add(keyMs);
      result.add(
        _buildScheduledDose(
          med: med,
          slot: matchingSlot,
          scheduledLocal: scheduledLocal,
          log: log,
          referenceNow: referenceNow,
        ),
      );
    }

    result.sort((a, b) {
      final t = a.effectiveDueAt.compareTo(b.effectiveDueAt);
      if (t != 0) return t;
      final n = a.medicine.name.toLowerCase().compareTo(b.medicine.name.toLowerCase());
      return n != 0 ? n : a.medicine.id.compareTo(b.medicine.id);
    });
    return result;
  }

  Future<List<ScheduledDose>> getDosesForRange(
    DateTime rangeStart,
    DateTime rangeEnd, {
    DateTime? now,
  }) async {
    if (!rangeEnd.isAfter(rangeStart)) {
      throw const DomainValidationException(
        code: 'invalid_range',
        field: 'rangeEnd',
        message: 'rangeEnd must be strictly after rangeStart.',
      );
    }

    final medicines = await _medicineRepo.getAllMedicines();
    final logs = await _doseLogRepo.getLogsAffectingRange(rangeStart, rangeEnd);
    final logsByMed = <int, List<DoseLog>>{};
    for (final log in logs) {
      logsByMed.putIfAbsent(log.medicineId, () => []).add(log);
    }

    final all = <ScheduledDose>[];
    for (final med in medicines) {
      all.addAll(
        expandMedicineForRange(
          med,
          logsByMed[med.medicine.id] ?? const [],
          rangeStart,
          rangeEnd,
          now: now,
        ),
      );
    }

    all.sort((a, b) {
      final t = a.effectiveDueAt.compareTo(b.effectiveDueAt);
      if (t != 0) return t;
      final n = a.medicine.name.toLowerCase().compareTo(b.medicine.name.toLowerCase());
      return n != 0 ? n : a.medicine.id.compareTo(b.medicine.id);
    });
    return all;
  }

  List<ScheduledDoseGroup> groupByEffectiveTime(List<ScheduledDose> doses) {
    final grouped = <DateTime, List<ScheduledDose>>{};
    for (final dose in doses) {
      final local = dose.effectiveDueAt.toLocal();
      final bucket = DateTime(local.year, local.month, local.day, local.hour, local.minute);
      grouped.putIfAbsent(bucket, () => []).add(dose);
    }

    final keys = grouped.keys.toList()..sort();
    return keys.map((dueAt) {
      final list = grouped[dueAt]!
        ..sort((a, b) {
          final n = a.medicine.name.toLowerCase().compareTo(b.medicine.name.toLowerCase());
          return n != 0 ? n : a.medicine.id.compareTo(b.medicine.id);
        });
      return ScheduledDoseGroup(
        dueAt: dueAt,
        doses: List<ScheduledDose>.unmodifiable(list),
      );
    }).toList(growable: false);
  }

  Future<ScheduledDoseGroup?> getNextPendingDoseGroup({
    required DateTime after,
    Duration lookahead = const Duration(days: 366),
  }) async {
    final afterLocal = after.toLocal();
    final untilLocal = afterLocal.add(lookahead);
    final medicines = await _medicineRepo.getAllMedicines();
    final activeMedicines = medicines.where((m) => !m.medicine.isPaused).toList();
    if (activeMedicines.isEmpty) return null;

    final logs = await _doseLogRepo.getLogsAffectingRange(afterLocal, untilLocal);
    final delayedLogs = await _doseLogRepo.getDelayedLogsAfter(afterLocal, untilLocal);

    final logsByMed = <int, Map<int, DoseLog>>{};
    for (final log in [...logs, ...delayedLogs]) {
      logsByMed.putIfAbsent(log.medicineId, () => {})[log.scheduledAt.toUtc().millisecondsSinceEpoch] =
          log;
    }

    final candidates = <ScheduledDose>[];

    for (final item in activeMedicines) {
      final med = item.medicine;
      final medLogs = logsByMed[med.id]?.values.toList() ?? const <DoseLog>[];
      final expanded = expandMedicineForRange(
        item,
        medLogs,
        afterLocal,
        untilLocal.add(const Duration(milliseconds: 1)),
        now: afterLocal,
      );

      DateTime? earliestBucket;
      for (final dose in expanded) {
        final isActionable =
            dose.status == ScheduledDoseStatus.pending || dose.status == ScheduledDoseStatus.delayed;
        if (isActionable && dose.effectiveDueAt.isAfter(afterLocal)) {
          final local = dose.effectiveDueAt.toLocal();
          final bucket = DateTime(local.year, local.month, local.day, local.hour, local.minute);
          if (earliestBucket == null) {
            earliestBucket = bucket;
            candidates.add(dose);
          } else if (bucket == earliestBucket) {
            candidates.add(dose);
          } else {
            break; // earliest actionable minute bucket for this medicine
          }
        }
      }
    }

    if (candidates.isEmpty) return null;

    final groups = groupByEffectiveTime(candidates);
    return _clampGroupDueAfter(groups.first, afterLocal);
  }

  Future<List<ScheduledDoseGroup>> getUpcomingPendingDoseGroups({
    required DateTime after,
    int maxGroups = 32,
    Duration lookahead = const Duration(days: 30),
  }) async {
    if (maxGroups <= 0) return const [];
    final afterLocal = after.toLocal();
    final untilLocal = afterLocal.add(lookahead);
    final medicines = await _medicineRepo.getAllMedicines();
    final activeMedicines = medicines.where((m) => !m.medicine.isPaused).toList();
    if (activeMedicines.isEmpty) return const [];

    final logs = await _doseLogRepo.getLogsAffectingRange(afterLocal, untilLocal);
    final delayedLogs = await _doseLogRepo.getDelayedLogsAfter(afterLocal, untilLocal);

    final logsByMed = <int, Map<int, DoseLog>>{};
    for (final log in [...logs, ...delayedLogs]) {
      logsByMed.putIfAbsent(log.medicineId, () => {})[log.scheduledAt.toUtc().millisecondsSinceEpoch] =
          log;
    }

    final candidates = <ScheduledDose>[];
    for (final item in activeMedicines) {
      final med = item.medicine;
      final medLogs = logsByMed[med.id]?.values.toList() ?? const <DoseLog>[];
      final expanded = expandMedicineForRange(
        item,
        medLogs,
        afterLocal,
        untilLocal.add(const Duration(milliseconds: 1)),
        now: afterLocal,
      );

      for (final dose in expanded) {
        final isActionable =
            dose.status == ScheduledDoseStatus.pending || dose.status == ScheduledDoseStatus.delayed;
        if (isActionable && dose.effectiveDueAt.isAfter(afterLocal)) {
          candidates.add(dose);
        }
      }
    }

    if (candidates.isEmpty) {
      final fallback = await getNextPendingDoseGroup(after: afterLocal);
      return fallback == null ? const [] : [fallback];
    }

    final groups = groupByEffectiveTime(candidates);
    final result = <ScheduledDoseGroup>[];
    for (var i = 0; i < groups.length && result.length < maxGroups; i++) {
      final group = groups[i];
      result.add(i == 0 ? _clampGroupDueAfter(group, afterLocal) : group);
    }
    return List<ScheduledDoseGroup>.unmodifiable(result);
  }

  ScheduledDoseGroup _clampGroupDueAfter(ScheduledDoseGroup group, DateTime afterLocal) {
    if (group.dueAt.isAfter(afterLocal)) return group;
    DateTime earliest = group.doses.first.effectiveDueAt.toLocal();
    for (final d in group.doses.skip(1)) {
      final local = d.effectiveDueAt.toLocal();
      if (local.isBefore(earliest)) {
        earliest = local;
      }
    }
    return ScheduledDoseGroup(dueAt: earliest, doses: group.doses);
  }

  Future<List<ScheduledDose>> getOverdueDosesForDay({
    required DateTime now,
  }) async {
    final localNow = now.toLocal();
    final todayStart = DateTime(localNow.year, localNow.month, localNow.day);
    final rangeEnd = localNow.add(const Duration(milliseconds: 1));
    final doses = await getDosesForRange(todayStart, rangeEnd, now: localNow);
    return doses
        .where(
          (d) =>
              !d.medicine.isPaused &&
              (d.status == ScheduledDoseStatus.pending ||
                  d.status == ScheduledDoseStatus.delayed) &&
              !d.effectiveDueAt.isAfter(localNow),
        )
        .toList(growable: false);
  }

  bool _matchesRecurrenceDay(Medicine med, DateTime startDate, DateTime candidateDate) {
    final daysDelta = _calendarDaysBetween(startDate, candidateDate);
    if (daysDelta < 0) return false;

    switch (med.recurrenceType) {
      case RecurrenceType.daily:
        return true;
      case RecurrenceType.everyXDays:
        final interval = med.intervalDays!;
        return daysDelta % interval == 0;
      case RecurrenceType.specificWeekdays:
        return med.weekdays.contains(candidateDate.weekday);
      case RecurrenceType.monthly:
        final daysInMonth = DateTime(candidateDate.year, candidateDate.month + 1, 0).day;
        final targetDay = med.dayOfMonth! > daysInMonth ? daysInMonth : med.dayOfMonth!;
        return candidateDate.day == targetDay;
    }
  }

  int _calendarDaysBetween(DateTime from, DateTime to) {
    final utcFrom = DateTime.utc(from.year, from.month, from.day);
    final utcTo = DateTime.utc(to.year, to.month, to.day);
    return utcTo.difference(utcFrom).inDays;
  }

  DoseScheduleSlot? _findMatchingSlot(List<DoseScheduleSlot> slots, DateTime scheduledLocal) {
    for (final slot in slots) {
      if (slot.hour == scheduledLocal.hour && slot.minute == scheduledLocal.minute) {
        return slot;
      }
    }
    return null;
  }

  ScheduledDose _buildScheduledDose({
    required Medicine med,
    required DoseScheduleSlot? slot,
    required DateTime scheduledLocal,
    required DoseLog? log,
    required DateTime referenceNow,
  }) {
    final status = switch (log?.status) {
      null => ScheduledDoseStatus.pending,
      DoseStatus.taken => ScheduledDoseStatus.taken,
      DoseStatus.skipped => ScheduledDoseStatus.skipped,
      DoseStatus.delayed => ScheduledDoseStatus.delayed,
    };

    final effectiveDue =
        (log != null && log.status == DoseStatus.delayed && log.delayedUntil != null)
            ? log.delayedUntil!.toLocal()
            : scheduledLocal;

    final isOverdue = (status == ScheduledDoseStatus.pending || status == ScheduledDoseStatus.delayed) &&
        effectiveDue.isBefore(referenceNow);

    return ScheduledDose(
      medicine: med,
      slot: slot,
      scheduledAt: scheduledLocal,
      effectiveDueAt: effectiveDue,
      expectedQuantity: slot?.quantity ?? log?.quantityTaken ?? 0.0,
      status: status,
      log: log,
      isOverdue: isOverdue,
    );
  }
}
