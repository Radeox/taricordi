import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taricordi/data/database/app_database.dart';
import 'package:taricordi/data/repositories/dose_log_repository.dart';
import 'package:taricordi/data/repositories/medicine_repository.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/exceptions.dart';
import 'package:taricordi/domain/models.dart';
import 'package:taricordi/domain/schedule_models.dart';
import 'package:taricordi/services/schedule_engine.dart';

void main() {
  late AppDatabase db;
  late MedicineRepository medRepo;
  late DoseLogRepository logRepo;
  late ScheduleEngine engine;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    medRepo = MedicineRepository(db);
    logRepo = DoseLogRepository(db);
    engine = ScheduleEngine(medRepo, logRepo);
  });

  tearDown(() async {
    await db.close();
  });

  group('SPEC-002 ScheduleEngine', () {
    // Covers: SPEC-002 AC-1
    test('expands daily recurrence honoring startAt and endAt bounds', () async {
      await medRepo.createMedicine(
        MedicineDraft(
          name: 'Gastrotaxil',
          unit: MeasurementUnit.ml,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 10, 0),
          endAt: DateTime(2026, 6, 3, 18, 0),
        ),
        const [
          DoseSlotDraft(hour: 8, minute: 0, quantity: 5.0),
          DoseSlotDraft(hour: 19, minute: 0, quantity: 5.0),
        ],
      );

      final doses = await engine.getDosesForRange(
        DateTime(2026, 6, 1, 0, 0),
        DateTime(2026, 6, 4, 0, 0),
        now: DateTime(2026, 6, 1, 12, 0),
      );

      expect(
        doses.map((d) => d.scheduledAt).toList(),
        equals([
          DateTime(2026, 6, 1, 19, 0),
          DateTime(2026, 6, 2, 8, 0),
          DateTime(2026, 6, 2, 19, 0),
          DateTime(2026, 6, 3, 8, 0),
        ]),
      );
    });

    // Covers: SPEC-002 AC-2
    test('expands everyXDays, specificWeekdays, and monthly with short-month & leap clamping', () async {
      // Every 3 days starting Jun 1
      final every3Id = await medRepo.createMedicine(
        MedicineDraft(
          name: 'Piroxicam',
          unit: MeasurementUnit.applications,
          recurrenceType: RecurrenceType.everyXDays,
          intervalDays: 3,
          startAt: DateTime(2026, 6, 1, 8, 0),
        ),
        const [DoseSlotDraft(hour: 19, minute: 30, quantity: 1.0)],
      );

      final every3Med = (await medRepo.getMedicineById(every3Id))!;
      final every3Doses = engine.expandMedicineForRange(
        every3Med,
        const [],
        DateTime(2026, 6, 1, 0, 0),
        DateTime(2026, 6, 8, 0, 0),
        now: DateTime(2026, 6, 1, 0, 0),
      );
      expect(
        every3Doses.map((d) => d.scheduledAt).toList(),
        equals([
          DateTime(2026, 6, 1, 19, 30),
          DateTime(2026, 6, 4, 19, 30),
          DateTime(2026, 6, 7, 19, 30),
        ]),
      );

      // Specific weekdays: Mon(1), Wed(3), Fri(5) — Jun 1 2026 is Monday
      final weekdaysId = await medRepo.createMedicine(
        MedicineDraft(
          name: 'Vitamin D',
          unit: MeasurementUnit.drops,
          recurrenceType: RecurrenceType.specificWeekdays,
          weekdays: const {1, 3, 5},
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 9, minute: 0, quantity: 4.0)],
      );
      final weekdaysMed = (await medRepo.getMedicineById(weekdaysId))!;
      final weekdaysDoses = engine.expandMedicineForRange(
        weekdaysMed,
        const [],
        DateTime(2026, 6, 1, 0, 0),
        DateTime(2026, 6, 8, 0, 0),
        now: DateTime(2026, 6, 1, 0, 0),
      );
      expect(
        weekdaysDoses.map((d) => d.scheduledAt).toList(),
        equals([
          DateTime(2026, 6, 1, 9, 0),
          DateTime(2026, 6, 3, 9, 0),
          DateTime(2026, 6, 5, 9, 0),
        ]),
      );

      // Monthly dayOfMonth: 31 -> Feb 28 (2026), Apr 30 (2026), Feb 29 (2028 leap)
      final monthlyId = await medRepo.createMedicine(
        MedicineDraft(
          name: 'MonthlyMed',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.monthly,
          dayOfMonth: 31,
          startAt: DateTime(2026, 1, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 10, minute: 0, quantity: 1.0)],
      );
      final monthlyMed = (await medRepo.getMedicineById(monthlyId))!;

      final febApr2026 = engine.expandMedicineForRange(
        monthlyMed,
        const [],
        DateTime(2026, 2, 1, 0, 0),
        DateTime(2026, 5, 1, 0, 0),
        now: DateTime(2026, 1, 1, 0, 0),
      );
      expect(
        febApr2026.map((d) => d.scheduledAt).toList(),
        equals([
          DateTime(2026, 2, 28, 10, 0),
          DateTime(2026, 3, 31, 10, 0),
          DateTime(2026, 4, 30, 10, 0),
        ]),
      );

      final feb2028 = engine.expandMedicineForRange(
        monthlyMed,
        const [],
        DateTime(2028, 2, 1, 0, 0),
        DateTime(2028, 3, 1, 0, 0),
        now: DateTime(2028, 1, 1, 0, 0),
      );
      expect(feb2028.map((d) => d.scheduledAt).toList(), equals([DateTime(2028, 2, 29, 10, 0)]));
    });

    // Covers: SPEC-002 AC-3
    test('paused medicine retains historical logs without generating new unlogged occurrences', () async {
      final medId = await medRepo.createMedicine(
        MedicineDraft(
          name: 'Atenololo',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
          isPaused: true,
        ),
        const [DoseSlotDraft(hour: 8, minute: 0, quantity: 1.0)],
      );

      await logRepo.upsertDoseLog(
        DoseLogDraft(
          medicineId: medId,
          scheduledAt: DateTime(2026, 6, 1, 8, 0),
          status: DoseStatus.taken,
          quantityTaken: 1.0,
          actedAt: DateTime(2026, 6, 1, 8, 2),
        ),
      );

      final doses = await engine.getDosesForRange(
        DateTime(2026, 6, 1, 0, 0),
        DateTime(2026, 6, 3, 0, 0),
        now: DateTime(2026, 6, 2, 12, 0),
      );

      expect(doses.length, equals(1));
      expect(doses.first.scheduledAt, equals(DateTime(2026, 6, 1, 8, 0)));
      expect(doses.first.status, equals(ScheduledDoseStatus.taken));
    });

    // Covers: SPEC-002 AC-4
    test('groups simultaneous doses deterministically and marks overdue pending doses', () async {
      await medRepo.createMedicine(
        MedicineDraft(
          name: 'Piroxicam',
          unit: MeasurementUnit.applications,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 19, minute: 30, quantity: 1.0)],
      );
      await medRepo.createMedicine(
        MedicineDraft(
          name: 'Atenololo',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 19, minute: 30, quantity: 1.0)],
      );
      await medRepo.createMedicine(
        MedicineDraft(
          name: 'Gastrotaxil',
          unit: MeasurementUnit.ml,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 8, minute: 0, quantity: 5.0)],
      );

      final doses = await engine.getDosesForRange(
        DateTime(2026, 6, 1, 0, 0),
        DateTime(2026, 6, 2, 0, 0),
        now: DateTime(2026, 6, 1, 12, 0),
      );
      final groups = engine.groupByEffectiveTime(doses);

      expect(groups.length, equals(2));
      expect(groups[0].dueAt, equals(DateTime(2026, 6, 1, 8, 0)));
      expect(groups[0].doses.single.medicine.name, equals('Gastrotaxil'));
      expect(groups[0].doses.single.isOverdue, isTrue);

      expect(groups[1].dueAt, equals(DateTime(2026, 6, 1, 19, 30)));
      expect(
        groups[1].doses.map((d) => d.medicine.name).toList(),
        equals(['Atenololo', 'Piroxicam']),
      );
      expect(groups[1].doses.every((d) => !d.isOverdue), isTrue);
    });

    // Covers: SPEC-002 AC-5
    test('includes delayed dose crossing midnight in the target day range', () async {
      final medId = await medRepo.createMedicine(
        MedicineDraft(
          name: 'NightMed',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 23, minute: 45, quantity: 1.0)],
      );

      await logRepo.upsertDoseLog(
        DoseLogDraft(
          medicineId: medId,
          scheduledAt: DateTime(2026, 6, 1, 23, 45),
          status: DoseStatus.delayed,
          quantityTaken: 0,
          actedAt: DateTime(2026, 6, 1, 23, 46),
          delayedUntil: DateTime(2026, 6, 2, 0, 15),
        ),
      );

      final day2 = await engine.getDosesForRange(
        DateTime(2026, 6, 2, 0, 0),
        DateTime(2026, 6, 3, 0, 0),
        now: DateTime(2026, 6, 2, 0, 5),
      );

      final delayed = day2.where((d) => d.status == ScheduledDoseStatus.delayed).toList();
      expect(delayed.length, equals(1));
      expect(delayed.first.effectiveDueAt, equals(DateTime(2026, 6, 2, 0, 15)));
    });

    // Covers: SPEC-002 AC-10
    test('getNextPendingDoseGroup returns earliest pending or delayed group or null when none', () async {
      expect(
        await engine.getNextPendingDoseGroup(after: DateTime(2026, 6, 1, 9, 0)),
        isNull,
      );

      final m1 = await medRepo.createMedicine(
        MedicineDraft(
          name: 'MorningMed',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [
          DoseSlotDraft(hour: 8, minute: 0, quantity: 1.0),
          DoseSlotDraft(hour: 19, minute: 30, quantity: 1.0),
        ],
      );
      await logRepo.upsertDoseLog(
        DoseLogDraft(
          medicineId: m1,
          scheduledAt: DateTime(2026, 6, 1, 8, 0),
          status: DoseStatus.taken,
          quantityTaken: 1.0,
          actedAt: DateTime(2026, 6, 1, 8, 1),
        ),
      );

      final m2 = await medRepo.createMedicine(
        MedicineDraft(
          name: 'DelayedMed',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 8, minute: 30, quantity: 1.0)],
      );
      await logRepo.upsertDoseLog(
        DoseLogDraft(
          medicineId: m2,
          scheduledAt: DateTime(2026, 6, 1, 8, 30),
          status: DoseStatus.delayed,
          quantityTaken: 0,
          actedAt: DateTime(2026, 6, 1, 8, 35),
          delayedUntil: DateTime(2026, 6, 1, 12, 0),
        ),
      );

      final nextGroup = await engine.getNextPendingDoseGroup(after: DateTime(2026, 6, 1, 9, 0));
      expect(nextGroup, isNotNull);
      expect(nextGroup!.dueAt, equals(DateTime(2026, 6, 1, 12, 0)));
      expect(nextGroup.doses.single.medicine.name, equals('DelayedMed'));
    });

    // Covers: SPEC-002 AC-11
    test('rejects invalid rangeEnd <= rangeStart with DomainValidationException', () async {
      final t = DateTime(2026, 6, 1, 0, 0);
      await expectLater(
        engine.getDosesForRange(t, t),
        throwsA(isA<DomainValidationException>().having((e) => e.field, 'field', 'rangeEnd')),
      );
    });
  });
}
