import 'package:drift/drift.dart';
import 'package:taricordi/data/database/app_database.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/models.dart';
import 'package:taricordi/domain/validators.dart';

class DoseLogRepository {
  DoseLogRepository(this._db);

  final AppDatabase _db;

  Future<DoseLog> upsertDoseLog(DoseLogDraft draft) async {
    DomainValidators.validateDoseLogDraft(draft);

    final scheduledMs = draft.scheduledAt.toUtc().millisecondsSinceEpoch;
    final actedMs = draft.actedAt.toUtc().millisecondsSinceEpoch;
    final delayedMs = draft.delayedUntil?.toUtc().millisecondsSinceEpoch;

    return _db.transaction(() async {
      final existing = await (_db.select(_db.doseLogs)
            ..where(
              (l) => l.medicineId.equals(draft.medicineId) & l.scheduledAt.equals(scheduledMs),
            ))
          .getSingleOrNull();

      if (existing == null) {
        final id = await _db.into(_db.doseLogs).insert(
              DoseLogsCompanion.insert(
                medicineId: draft.medicineId,
                slotId: Value(draft.slotId),
                scheduledAt: scheduledMs,
                status: draft.status.name,
                quantityTaken: draft.quantityTaken,
                actedAt: actedMs,
                delayedUntil: Value(delayedMs),
                note: Value(draft.note),
              ),
            );
        final inserted = await (_db.select(_db.doseLogs)..where((l) => l.id.equals(id))).getSingle();
        return _mapRow(inserted);
      } else {
        await (_db.update(_db.doseLogs)..where((l) => l.id.equals(existing.id))).write(
          DoseLogsCompanion(
            slotId: Value(draft.slotId),
            status: Value(draft.status.name),
            quantityTaken: Value(draft.quantityTaken),
            actedAt: Value(actedMs),
            delayedUntil: Value(delayedMs),
            note: Value(draft.note),
          ),
        );
        final updated =
            await (_db.select(_db.doseLogs)..where((l) => l.id.equals(existing.id))).getSingle();
        return _mapRow(updated);
      }
    });
  }

  Future<List<DoseLog>> getLogsForDateRange(DateTime start, DateTime end) async {
    final startMs = start.toUtc().millisecondsSinceEpoch;
    final endMs = end.toUtc().millisecondsSinceEpoch;

    final rows = await (_db.select(_db.doseLogs)
          ..where(
            (l) =>
                l.scheduledAt.isBiggerOrEqualValue(startMs) &
                l.scheduledAt.isSmallerThanValue(endMs),
          )
          ..orderBy([(l) => OrderingTerm.asc(l.scheduledAt)]))
        .get();
    return rows.map(_mapRow).toList(growable: false);
  }

  Future<List<DoseLog>> getLogsForMedicine(int medicineId) async {
    final rows = await (_db.select(_db.doseLogs)
          ..where((l) => l.medicineId.equals(medicineId))
          ..orderBy([(l) => OrderingTerm.asc(l.scheduledAt)]))
        .get();
    return rows.map(_mapRow).toList(growable: false);
  }

  Future<DoseLog?> getLogForOccurrence(int medicineId, DateTime scheduledAt) async {
    final scheduledMs = scheduledAt.toUtc().millisecondsSinceEpoch;
    final row = await (_db.select(_db.doseLogs)
          ..where((l) => l.medicineId.equals(medicineId) & l.scheduledAt.equals(scheduledMs)))
        .getSingleOrNull();
    return row == null ? null : _mapRow(row);
  }

  Future<void> deleteDoseLog(int medicineId, DateTime scheduledAt) async {
    final scheduledMs = scheduledAt.toUtc().millisecondsSinceEpoch;
    await (_db.delete(_db.doseLogs)
          ..where((l) => l.medicineId.equals(medicineId) & l.scheduledAt.equals(scheduledMs)))
        .go();
  }

  Future<List<DoseLog>> getLogsAffectingRange(DateTime start, DateTime end) async {
    final startMs = start.toUtc().millisecondsSinceEpoch;
    final endMs = end.toUtc().millisecondsSinceEpoch;

    final rows = await (_db.select(_db.doseLogs)
          ..where(
            (l) =>
                (l.scheduledAt.isBiggerOrEqualValue(startMs) &
                    l.scheduledAt.isSmallerThanValue(endMs)) |
                (l.status.equals(DoseStatus.delayed.name) &
                    l.delayedUntil.isBiggerOrEqualValue(startMs) &
                    l.delayedUntil.isSmallerThanValue(endMs)),
          )
          ..orderBy([(l) => OrderingTerm.asc(l.scheduledAt)]))
        .get();
    return rows.map(_mapRow).toList(growable: false);
  }

  Future<List<DoseLog>> getDelayedLogsAfter(DateTime after, DateTime until) async {
    final afterMs = after.toUtc().millisecondsSinceEpoch;
    final untilMs = until.toUtc().millisecondsSinceEpoch;

    final rows = await (_db.select(_db.doseLogs)
          ..where(
            (l) =>
                l.status.equals(DoseStatus.delayed.name) &
                l.delayedUntil.isBiggerThanValue(afterMs) &
                l.delayedUntil.isSmallerOrEqualValue(untilMs),
          )
          ..orderBy([(l) => OrderingTerm.asc(l.delayedUntil)]))
        .get();
    return rows.map(_mapRow).toList(growable: false);
  }

  DoseLog _mapRow(DoseLogRow row) {
    return DoseLog(
      id: row.id,
      medicineId: row.medicineId,
      slotId: row.slotId,
      scheduledAt: DateTime.fromMillisecondsSinceEpoch(row.scheduledAt, isUtc: true),
      status: DoseStatus.fromName(row.status),
      quantityTaken: row.quantityTaken,
      actedAt: DateTime.fromMillisecondsSinceEpoch(row.actedAt, isUtc: true),
      delayedUntil: row.delayedUntil == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(row.delayedUntil!, isUtc: true),
      note: row.note,
    );
  }
}
