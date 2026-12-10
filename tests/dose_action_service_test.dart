import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taricordi/data/database/app_database.dart';
import 'package:taricordi/data/repositories/dose_log_repository.dart';
import 'package:taricordi/data/repositories/medicine_repository.dart';
import 'package:taricordi/data/repositories/settings_repository.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/exceptions.dart';
import 'package:taricordi/domain/models.dart';
import 'package:taricordi/services/dose_action_service.dart';

void main() {
  late AppDatabase db;
  late MedicineRepository medRepo;
  late DoseLogRepository logRepo;
  late SettingsRepository settingsRepo;
  late DoseActionService actions;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    medRepo = MedicineRepository(db);
    logRepo = DoseLogRepository(db);
    settingsRepo = SettingsRepository(db);
    actions = DoseActionService(db, medRepo, logRepo, settingsRepo);
  });

  tearDown(() async {
    await db.close();
  });

  group('SPEC-002 DoseActionService', () {
    // Covers: SPEC-002 AC-6
    test('confirm, re-confirm delta, skip, and undo adjust stock atomically without double decrement', () async {
      final medId = await medRepo.createMedicine(
        MedicineDraft(
          name: 'Policol',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
          trackStock: true,
          stockQuantity: 10.0,
          lowStockThreshold: 3.0,
        ),
        const [DoseSlotDraft(hour: 19, minute: 30, quantity: 2.0)],
      );

      final scheduled = DateTime(2026, 6, 1, 19, 30);

      // First confirm: 10 -> 8
      await actions.confirmDose(medId, scheduled, now: DateTime(2026, 6, 1, 19, 31));
      expect((await medRepo.getMedicineById(medId))!.medicine.stockQuantity, equals(8.0));

      // Re-confirm with override 3.0: 8 - (3 - 2) = 7
      await actions.confirmDose(
        medId,
        scheduled,
        quantityOverride: 3.0,
        now: DateTime(2026, 6, 1, 19, 32),
      );
      expect((await medRepo.getMedicineById(medId))!.medicine.stockQuantity, equals(7.0));

      // Switch to skipped: restores 3.0 -> 10.0
      await actions.skipDose(medId, scheduled, now: DateTime(2026, 6, 1, 19, 35));
      expect((await medRepo.getMedicineById(medId))!.medicine.stockQuantity, equals(10.0));

      // Confirm again (2.0 -> 8.0), then undo -> restores to 10.0
      await actions.confirmDose(medId, scheduled, now: DateTime(2026, 6, 1, 19, 40));
      expect((await medRepo.getMedicineById(medId))!.medicine.stockQuantity, equals(8.0));
      await actions.undoDoseAction(medId, scheduled);
      expect((await medRepo.getMedicineById(medId))!.medicine.stockQuantity, equals(10.0));
      expect(await logRepo.getLogsForMedicine(medId), isEmpty);
    });

    // Covers: SPEC-002 AC-7
    test('clamps stockQuantity to 0.0 when confirming exceeds remaining stock', () async {
      final medId = await medRepo.createMedicine(
        MedicineDraft(
          name: 'Policol',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
          trackStock: true,
          stockQuantity: 1.0,
        ),
        const [DoseSlotDraft(hour: 19, minute: 30, quantity: 2.0)],
      );

      await actions.confirmDose(medId, DateTime(2026, 6, 1, 19, 30), now: DateTime(2026, 6, 1, 19, 31));
      expect((await medRepo.getMedicineById(medId))!.medicine.stockQuantity, equals(0.0));
    });

    // Covers: SPEC-002 AC-8
    test('delayDose uses AppSettings.defaultDelayMinutes when no explicit delay given', () async {
      final medId = await medRepo.createMedicine(
        MedicineDraft(
          name: 'Policol',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 19, minute: 45, quantity: 1.0)],
      );

      final log = await actions.delayDose(
        medId,
        DateTime(2026, 6, 1, 19, 45),
        now: DateTime(2026, 6, 1, 19, 45),
      );
      expect(log.status, equals(DoseStatus.delayed));
      expect(log.delayedUntil!.toLocal(), equals(DateTime(2026, 6, 1, 20, 15)));
    });

    // Covers: SPEC-002 AC-11
    test('rejects invalid quantityOverride and delayUntil <= now with DomainValidationException', () async {
      final medId = await medRepo.createMedicine(
        MedicineDraft(
          name: 'Policol',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 19, minute: 45, quantity: 1.0)],
      );

      final now = DateTime(2026, 6, 1, 19, 45);
      await expectLater(
        actions.confirmDose(medId, now, quantityOverride: 0, now: now),
        throwsA(isA<DomainValidationException>().having((e) => e.field, 'field', 'quantityOverride')),
      );

      await expectLater(
        actions.delayDose(medId, now, delayUntil: now, now: now),
        throwsA(isA<DomainValidationException>().having((e) => e.field, 'field', 'delayedUntil')),
      );

      expect(await logRepo.getLogsForMedicine(medId), isEmpty);
    });
  });
}
