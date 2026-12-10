import 'dart:math' as math;

import 'package:taricordi/data/database/app_database.dart';
import 'package:taricordi/data/repositories/dose_log_repository.dart';
import 'package:taricordi/data/repositories/medicine_repository.dart';
import 'package:taricordi/data/repositories/settings_repository.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/exceptions.dart';
import 'package:taricordi/domain/models.dart';

class DoseActionService {
  DoseActionService(
    this._db,
    this._medicineRepo,
    this._doseLogRepo,
    this._settingsRepo,
  );

  final AppDatabase _db;
  final MedicineRepository _medicineRepo;
  final DoseLogRepository _doseLogRepo;
  final SettingsRepository _settingsRepo;

  Future<DoseLog> confirmDose(
    int medicineId,
    DateTime scheduledAt, {
    double? quantityOverride,
    String? note,
    DateTime? now,
  }) async {
    if (quantityOverride != null && quantityOverride <= 0) {
      throw const DomainValidationException(
        code: 'invalid_quantity_override',
        field: 'quantityOverride',
        message: 'quantityOverride must be > 0.',
      );
    }

    final actedAt = now ?? DateTime.now();

    return _db.transaction(() async {
      final medWithSlots = await _medicineRepo.getMedicineById(medicineId);
      if (medWithSlots == null) {
        throw StateError('Medicine $medicineId not found');
      }

      final slot = _findSlot(medWithSlots.slots, scheduledAt.toLocal());
      final qty = quantityOverride ?? slot?.quantity ?? 1.0;
      final previous = await _doseLogRepo.getLogForOccurrence(medicineId, scheduledAt);

      final log = await _doseLogRepo.upsertDoseLog(
        DoseLogDraft(
          medicineId: medicineId,
          slotId: slot?.id,
          scheduledAt: scheduledAt,
          status: DoseStatus.taken,
          quantityTaken: qty,
          actedAt: actedAt,
          delayedUntil: null,
          note: note,
        ),
      );

      final med = medWithSlots.medicine;
      if (med.trackStock && med.stockQuantity != null) {
        final double nextStock;
        if (previous != null && previous.status == DoseStatus.taken) {
          nextStock = math.max(0.0, med.stockQuantity! + (previous.quantityTaken - qty));
        } else {
          nextStock = math.max(0.0, med.stockQuantity! - qty);
        }
        await _medicineRepo.updateStock(
          medicineId,
          quantity: nextStock,
          lowStockThreshold: med.lowStockThreshold,
        );
      }

      return log;
    });
  }

  Future<DoseLog> skipDose(
    int medicineId,
    DateTime scheduledAt, {
    String? note,
    DateTime? now,
  }) async {
    final actedAt = now ?? DateTime.now();

    return _db.transaction(() async {
      final medWithSlots = await _medicineRepo.getMedicineById(medicineId);
      if (medWithSlots == null) {
        throw StateError('Medicine $medicineId not found');
      }

      final slot = _findSlot(medWithSlots.slots, scheduledAt.toLocal());
      final previous = await _doseLogRepo.getLogForOccurrence(medicineId, scheduledAt);

      final log = await _doseLogRepo.upsertDoseLog(
        DoseLogDraft(
          medicineId: medicineId,
          slotId: slot?.id,
          scheduledAt: scheduledAt,
          status: DoseStatus.skipped,
          quantityTaken: 0.0,
          actedAt: actedAt,
          delayedUntil: null,
          note: note,
        ),
      );

      final med = medWithSlots.medicine;
      if (med.trackStock &&
          med.stockQuantity != null &&
          previous != null &&
          previous.status == DoseStatus.taken) {
        await _medicineRepo.updateStock(
          medicineId,
          quantity: med.stockQuantity! + previous.quantityTaken,
          lowStockThreshold: med.lowStockThreshold,
        );
      }

      return log;
    });
  }

  Future<DoseLog> delayDose(
    int medicineId,
    DateTime scheduledAt, {
    Duration? delay,
    DateTime? delayUntil,
    String? note,
    DateTime? now,
  }) async {
    final actedAt = now ?? DateTime.now();

    if (delay != null && delayUntil != null) {
      throw const DomainValidationException(
        code: 'ambiguous_delay',
        field: 'delayedUntil',
        message: 'Specify either delay or delayUntil, not both.',
      );
    }
    if (delay != null && delay <= Duration.zero) {
      throw const DomainValidationException(
        code: 'invalid_delay_duration',
        field: 'delayedUntil',
        message: 'delay must be strictly positive.',
      );
    }
    if (delayUntil != null && !delayUntil.isAfter(actedAt)) {
      throw const DomainValidationException(
        code: 'invalid_delayed_until',
        field: 'delayedUntil',
        message: 'delayUntil must be strictly after now.',
      );
    }

    return _db.transaction(() async {
      final medWithSlots = await _medicineRepo.getMedicineById(medicineId);
      if (medWithSlots == null) {
        throw StateError('Medicine $medicineId not found');
      }

      final DateTime targetTime;
      if (delayUntil != null) {
        targetTime = delayUntil;
      } else if (delay != null) {
        targetTime = actedAt.add(delay);
      } else {
        final settings = await _settingsRepo.getSettings();
        targetTime = actedAt.add(Duration(minutes: settings.defaultDelayMinutes));
      }

      final slot = _findSlot(medWithSlots.slots, scheduledAt.toLocal());
      final previous = await _doseLogRepo.getLogForOccurrence(medicineId, scheduledAt);

      final log = await _doseLogRepo.upsertDoseLog(
        DoseLogDraft(
          medicineId: medicineId,
          slotId: slot?.id,
          scheduledAt: scheduledAt,
          status: DoseStatus.delayed,
          quantityTaken: 0.0,
          actedAt: actedAt,
          delayedUntil: targetTime,
          note: note,
        ),
      );

      final med = medWithSlots.medicine;
      if (med.trackStock &&
          med.stockQuantity != null &&
          previous != null &&
          previous.status == DoseStatus.taken) {
        await _medicineRepo.updateStock(
          medicineId,
          quantity: med.stockQuantity! + previous.quantityTaken,
          lowStockThreshold: med.lowStockThreshold,
        );
      }

      return log;
    });
  }

  Future<void> undoDoseAction(int medicineId, DateTime scheduledAt) async {
    await _db.transaction(() async {
      final medWithSlots = await _medicineRepo.getMedicineById(medicineId);
      if (medWithSlots == null) {
        throw StateError('Medicine $medicineId not found');
      }

      final previous = await _doseLogRepo.getLogForOccurrence(medicineId, scheduledAt);
      if (previous == null) return;

      await _doseLogRepo.deleteDoseLog(medicineId, scheduledAt);

      final med = medWithSlots.medicine;
      if (med.trackStock && med.stockQuantity != null && previous.status == DoseStatus.taken) {
        await _medicineRepo.updateStock(
          medicineId,
          quantity: med.stockQuantity! + previous.quantityTaken,
          lowStockThreshold: med.lowStockThreshold,
        );
      }
    });
  }

  DoseScheduleSlot? _findSlot(List<DoseScheduleSlot> slots, DateTime scheduledLocal) {
    for (final slot in slots) {
      if (slot.hour == scheduledLocal.hour && slot.minute == scheduledLocal.minute) {
        return slot;
      }
    }
    return null;
  }
}
