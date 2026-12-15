import 'dart:async';

import 'package:drift/drift.dart';
import 'package:taricordi/data/database/app_database.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/models.dart';
import 'package:taricordi/domain/validators.dart';

List<String> extractDistinctRecipients(Iterable<MedicineWithSlots> medicines) {
  final values = <String>[];
  for (final item in medicines) {
    final trimmed = item.medicine.recipient?.trim();
    if (trimmed != null && trimmed.isNotEmpty) {
      values.add(trimmed);
    }
  }
  values.sort((a, b) {
    final lowerCmp = a.toLowerCase().compareTo(b.toLowerCase());
    return lowerCmp != 0 ? lowerCmp : a.compareTo(b);
  });
  final seen = <String>{};
  final result = <String>[];
  for (final value in values) {
    if (seen.add(value.toLowerCase())) {
      result.add(value);
    }
  }
  return List<String>.unmodifiable(result);
}

class MedicineRepository {
  MedicineRepository(this._db);

  final AppDatabase _db;
  final StreamController<void> _changes = StreamController<void>.broadcast();

  void _notifyChanged() {
    if (!_changes.isClosed) {
      _changes.add(null);
    }
  }

  Future<int> createMedicine(
    MedicineDraft draft,
    List<DoseSlotDraft> slots,
  ) async {
    DomainValidators.validateMedicineDraft(draft, slots);

    final nowMs = DateTime.now().toUtc().millisecondsSinceEpoch;
    final medId = await _db.transaction(() async {
      final id = await _db.into(_db.medicines).insert(
            _draftToCompanion(draft, createdAtMs: nowMs, updatedAtMs: nowMs),
          );

      for (final slot in slots) {
        await _db.into(_db.doseScheduleSlots).insert(
              DoseScheduleSlotsCompanion.insert(
                medicineId: id,
                hour: slot.hour,
                minute: slot.minute,
                quantity: slot.quantity,
              ),
            );
      }

      return id;
    });
    _notifyChanged();
    return medId;
  }

  Future<MedicineWithSlots?> getMedicineById(int id) async {
    final row = await (_db.select(_db.medicines)..where((m) => m.id.equals(id))).getSingleOrNull();
    if (row == null) return null;

    final slotRows = await (_db.select(_db.doseScheduleSlots)
          ..where((s) => s.medicineId.equals(id))
          ..orderBy([
            (s) => OrderingTerm.asc(s.hour),
            (s) => OrderingTerm.asc(s.minute),
          ]))
        .get();

    return MedicineWithSlots(
      medicine: _mapMedicine(row),
      slots: slotRows.map(_mapSlot).toList(growable: false),
    );
  }

  Future<List<MedicineWithSlots>> getAllMedicines() async {
    final rows = await _db.select(_db.medicines).get();
    final slotRows = await (_db.select(_db.doseScheduleSlots)
          ..orderBy([
            (s) => OrderingTerm.asc(s.hour),
            (s) => OrderingTerm.asc(s.minute),
          ]))
        .get();
    return _combineAndSort(rows, slotRows);
  }

  Future<List<String>> getDistinctRecipients() async {
    final all = await getAllMedicines();
    return extractDistinctRecipients(all);
  }

  Stream<List<MedicineWithSlots>> watchAllMedicines() {
    late final StreamController<List<MedicineWithSlots>> controller;
    StreamSubscription<void>? sub;

    Future<void> emitCurrent() async {
      if (controller.isClosed) return;
      final list = await getAllMedicines();
      if (!controller.isClosed) {
        controller.add(list);
      }
    }

    controller = StreamController<List<MedicineWithSlots>>(
      onListen: () {
        emitCurrent();
        sub = _changes.stream.listen((_) => emitCurrent());
      },
      onCancel: () async {
        await sub?.cancel();
      },
    );

    return controller.stream;
  }

  Future<void> updateMedicine(
    int id,
    MedicineDraft draft,
    List<DoseSlotDraft> slots,
  ) async {
    DomainValidators.validateMedicineDraft(draft, slots);

    final nowMs = DateTime.now().toUtc().millisecondsSinceEpoch;
    await _db.transaction(() async {
      final existing =
          await (_db.select(_db.medicines)..where((m) => m.id.equals(id))).getSingleOrNull();
      if (existing == null) {
        throw StateError('Medicine $id not found');
      }

      await (_db.update(_db.medicines)..where((m) => m.id.equals(id))).write(
        _draftToCompanion(draft, createdAtMs: existing.createdAt, updatedAtMs: nowMs),
      );

      await (_db.delete(_db.doseScheduleSlots)..where((s) => s.medicineId.equals(id))).go();

      for (final slot in slots) {
        await _db.into(_db.doseScheduleSlots).insert(
              DoseScheduleSlotsCompanion.insert(
                medicineId: id,
                hour: slot.hour,
                minute: slot.minute,
                quantity: slot.quantity,
              ),
            );
      }
    });
    _notifyChanged();
  }

  Future<void> setPaused(int id, bool isPaused) async {
    final updated = await (_db.update(_db.medicines)..where((m) => m.id.equals(id))).write(
      MedicinesCompanion(
        isPaused: Value(isPaused),
        updatedAt: Value(DateTime.now().toUtc().millisecondsSinceEpoch),
      ),
    );
    if (updated == 0) {
      throw StateError('Medicine $id not found');
    }
    _notifyChanged();
  }

  Future<void> updateStock(
    int id, {
    required double quantity,
    double? lowStockThreshold,
  }) async {
    DomainValidators.validateStockUpdate(
      quantity: quantity,
      lowStockThreshold: lowStockThreshold,
    );

    final updated = await (_db.update(_db.medicines)..where((m) => m.id.equals(id))).write(
      MedicinesCompanion(
        stockQuantity: Value(quantity),
        lowStockThreshold: Value(lowStockThreshold),
        updatedAt: Value(DateTime.now().toUtc().millisecondsSinceEpoch),
      ),
    );
    if (updated == 0) {
      throw StateError('Medicine $id not found');
    }
    _notifyChanged();
  }

  Future<void> deleteMedicine(int id) async {
    await (_db.delete(_db.medicines)..where((m) => m.id.equals(id))).go();
    _notifyChanged();
  }

  List<MedicineWithSlots> _combineAndSort(
    List<MedicineRow> medRows,
    List<DoseScheduleSlotRow> slotRows,
  ) {
    final slotsByMed = <int, List<DoseScheduleSlot>>{};
    for (final s in slotRows) {
      slotsByMed.putIfAbsent(s.medicineId, () => []).add(_mapSlot(s));
    }
    for (final list in slotsByMed.values) {
      list.sort((a, b) {
        final h = a.hour.compareTo(b.hour);
        return h != 0 ? h : a.minute.compareTo(b.minute);
      });
    }

    final result = medRows
        .map(
          (row) => MedicineWithSlots(
            medicine: _mapMedicine(row),
            slots: List<DoseScheduleSlot>.unmodifiable(slotsByMed[row.id] ?? const []),
          ),
        )
        .toList();

    result.sort((a, b) {
      final cmp = a.medicine.name.toLowerCase().compareTo(b.medicine.name.toLowerCase());
      return cmp != 0 ? cmp : a.medicine.id.compareTo(b.medicine.id);
    });
    return result;
  }

  MedicinesCompanion _draftToCompanion(
    MedicineDraft draft, {
    required int createdAtMs,
    required int updatedAtMs,
  }) {
    final isEveryX = draft.recurrenceType == RecurrenceType.everyXDays;
    final isWeekdays = draft.recurrenceType == RecurrenceType.specificWeekdays;
    final isMonthly = draft.recurrenceType == RecurrenceType.monthly;
    final trimmedRecipient = draft.recipient?.trim();
    final normalizedRecipient =
        (trimmedRecipient == null || trimmedRecipient.isEmpty) ? null : trimmedRecipient;

    return MedicinesCompanion(
      name: Value(draft.name.trim()),
      icon: Value(draft.icon.name),
      unit: Value(draft.unit.name),
      customUnitLabel: Value(
        draft.unit == MeasurementUnit.custom ? draft.customUnitLabel!.trim() : null,
      ),
      notes: Value(draft.notes),
      recipient: Value(normalizedRecipient),
      recurrenceType: Value(draft.recurrenceType.name),
      intervalDays: Value(isEveryX ? draft.intervalDays : null),
      weekdaysMask: Value(isWeekdays ? encodeWeekdaysMask(draft.weekdays!) : null),
      dayOfMonth: Value(isMonthly ? draft.dayOfMonth : null),
      startAt: Value(draft.startAt.toUtc().millisecondsSinceEpoch),
      endAt: Value(draft.endAt?.toUtc().millisecondsSinceEpoch),
      isPaused: Value(draft.isPaused),
      trackStock: Value(draft.trackStock),
      stockQuantity: Value(draft.trackStock ? draft.stockQuantity : null),
      lowStockThreshold: Value(draft.trackStock ? draft.lowStockThreshold : null),
      createdAt: Value(createdAtMs),
      updatedAt: Value(updatedAtMs),
    );
  }

  Medicine _mapMedicine(MedicineRow row) {
    return Medicine(
      id: row.id,
      name: row.name,
      icon: MedicineIcon.fromName(row.icon),
      unit: MeasurementUnit.fromName(row.unit),
      customUnitLabel: row.customUnitLabel,
      notes: row.notes,
      recipient: row.recipient,
      recurrenceType: RecurrenceType.fromName(row.recurrenceType),
      intervalDays: row.intervalDays,
      weekdays: decodeWeekdaysMask(row.weekdaysMask),
      dayOfMonth: row.dayOfMonth,
      startAt: DateTime.fromMillisecondsSinceEpoch(row.startAt, isUtc: true),
      endAt: row.endAt == null ? null : DateTime.fromMillisecondsSinceEpoch(row.endAt!, isUtc: true),
      isPaused: row.isPaused,
      trackStock: row.trackStock,
      stockQuantity: row.stockQuantity,
      lowStockThreshold: row.lowStockThreshold,
      createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAt, isUtc: true),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(row.updatedAt, isUtc: true),
    );
  }

  DoseScheduleSlot _mapSlot(DoseScheduleSlotRow row) {
    return DoseScheduleSlot(
      id: row.id,
      medicineId: row.medicineId,
      hour: row.hour,
      minute: row.minute,
      quantity: row.quantity,
    );
  }
}
