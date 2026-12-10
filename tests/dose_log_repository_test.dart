import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taricordi/data/database/app_database.dart';
import 'package:taricordi/data/repositories/dose_log_repository.dart';
import 'package:taricordi/data/repositories/medicine_repository.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/exceptions.dart';
import 'package:taricordi/domain/models.dart';

void main() {
  late AppDatabase db;
  late MedicineRepository medRepo;
  late DoseLogRepository logRepo;
  late int medId;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    medRepo = MedicineRepository(db);
    logRepo = DoseLogRepository(db);
    medId = await medRepo.createMedicine(
      MedicineDraft(
        name: 'Policol',
        unit: MeasurementUnit.pills,
        recurrenceType: RecurrenceType.daily,
        startAt: DateTime.utc(2026, 6, 1, 8, 0),
      ),
      const [DoseSlotDraft(hour: 19, minute: 30, quantity: 1.0)],
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('SPEC-001 DoseLogRepository', () {
    // Covers: SPEC-001 AC-7
    test('upserts dose log transitions without duplicates and queries by date range', () async {
      final scheduled = DateTime.utc(2026, 6, 1, 19, 30);
      final acted1 = DateTime.utc(2026, 6, 1, 19, 31);
      final delayedUntil = DateTime.utc(2026, 6, 1, 20, 1);

      final delayed = await logRepo.upsertDoseLog(
        DoseLogDraft(
          medicineId: medId,
          scheduledAt: scheduled,
          status: DoseStatus.delayed,
          quantityTaken: 0,
          actedAt: acted1,
          delayedUntil: delayedUntil,
          note: 'After dinner',
        ),
      );
      expect(delayed.status, equals(DoseStatus.delayed));
      expect(delayed.delayedUntil, equals(delayedUntil));

      final taken = await logRepo.upsertDoseLog(
        DoseLogDraft(
          medicineId: medId,
          scheduledAt: scheduled,
          status: DoseStatus.taken,
          quantityTaken: 1.0,
          actedAt: DateTime.utc(2026, 6, 1, 20, 5),
          delayedUntil: null,
          note: 'Taken',
        ),
      );
      expect(taken.status, equals(DoseStatus.taken));
      expect(taken.delayedUntil, isNull);
      expect(taken.quantityTaken, equals(1.0));

      final byMed = await logRepo.getLogsForMedicine(medId);
      expect(byMed.length, equals(1));
      expect(byMed.first.status, equals(DoseStatus.taken));

      // Add a second log on June 2
      await logRepo.upsertDoseLog(
        DoseLogDraft(
          medicineId: medId,
          scheduledAt: DateTime.utc(2026, 6, 2, 19, 30),
          status: DoseStatus.skipped,
          quantityTaken: 0,
          actedAt: DateTime.utc(2026, 6, 2, 19, 40),
        ),
      );

      final june1Only = await logRepo.getLogsForDateRange(
        DateTime.utc(2026, 6, 1, 0, 0),
        DateTime.utc(2026, 6, 2, 0, 0),
      );
      expect(june1Only.length, equals(1));
      expect(june1Only.first.scheduledAt, equals(scheduled));

      final bothDays = await logRepo.getLogsForDateRange(
        DateTime.utc(2026, 6, 1, 0, 0),
        DateTime.utc(2026, 6, 3, 0, 0),
      );
      expect(bothDays.length, equals(2));
      expect(bothDays.first.scheduledAt.isBefore(bothDays.last.scheduledAt), isTrue);
    });

    // Covers: SPEC-001 AC-8
    test('rejects invalid delayedUntil and negative quantityTaken with DomainValidationException', () async {
      final scheduled = DateTime.utc(2026, 6, 1, 19, 30);
      final acted = DateTime.utc(2026, 6, 1, 19, 31);

      await expectLater(
        logRepo.upsertDoseLog(
          DoseLogDraft(
            medicineId: medId,
            scheduledAt: scheduled,
            status: DoseStatus.delayed,
            quantityTaken: 0,
            actedAt: acted,
            delayedUntil: null,
          ),
        ),
        throwsA(isA<DomainValidationException>().having((e) => e.field, 'field', 'delayedUntil')),
      );

      await expectLater(
        logRepo.upsertDoseLog(
          DoseLogDraft(
            medicineId: medId,
            scheduledAt: scheduled,
            status: DoseStatus.delayed,
            quantityTaken: 0,
            actedAt: acted,
            delayedUntil: acted,
          ),
        ),
        throwsA(isA<DomainValidationException>().having((e) => e.field, 'field', 'delayedUntil')),
      );

      await expectLater(
        logRepo.upsertDoseLog(
          DoseLogDraft(
            medicineId: medId,
            scheduledAt: scheduled,
            status: DoseStatus.taken,
            quantityTaken: -0.5,
            actedAt: acted,
          ),
        ),
        throwsA(isA<DomainValidationException>().having((e) => e.field, 'field', 'quantityTaken')),
      );

      expect(await logRepo.getLogsForMedicine(medId), isEmpty);
    });
  });
}
