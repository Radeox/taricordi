import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taricordi/data/database/app_database.dart';
import 'package:taricordi/data/repositories/medicine_repository.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/exceptions.dart';
import 'package:taricordi/domain/models.dart';

void main() {
  late AppDatabase db;
  late MedicineRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = MedicineRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  MedicineDraft validDraft({
    String name = 'Policol',
    MedicineIcon icon = MedicineIcon.pill,
    MeasurementUnit unit = MeasurementUnit.pills,
    String? customUnitLabel,
    String? notes,
    RecurrenceType recurrenceType = RecurrenceType.daily,
    int? intervalDays,
    Set<int>? weekdays,
    int? dayOfMonth,
    DateTime? startAt,
    DateTime? endAt,
    bool isPaused = false,
    bool trackStock = false,
    double? stockQuantity,
    double? lowStockThreshold,
  }) {
    return MedicineDraft(
      name: name,
      icon: icon,
      unit: unit,
      customUnitLabel: customUnitLabel,
      notes: notes,
      recurrenceType: recurrenceType,
      intervalDays: intervalDays,
      weekdays: weekdays,
      dayOfMonth: dayOfMonth,
      startAt: startAt ?? DateTime.utc(2026, 6, 1, 8, 0),
      endAt: endAt,
      isPaused: isPaused,
      trackStock: trackStock,
      stockQuantity: stockQuantity,
      lowStockThreshold: lowStockThreshold,
    );
  }

  group('SPEC-001 MedicineRepository', () {
    // Covers: SPEC-001 AC-3
    test('creates, retrieves with ordered slots, lists sorted, and watches updates', () async {
      final emitted = <List<MedicineWithSlots>>[];
      final sub = repo.watchAllMedicines().listen(emitted.add);

      final id1 = await repo.createMedicine(
        validDraft(name: 'Zoloft'),
        const [
          DoseSlotDraft(hour: 19, minute: 30, quantity: 2.0),
          DoseSlotDraft(hour: 8, minute: 0, quantity: 1.0),
        ],
      );

      final fetched = await repo.getMedicineById(id1);
      expect(fetched, isNotNull);
      expect(fetched!.medicine.name, equals('Zoloft'));
      expect(fetched.slots.length, equals(2));
      expect(fetched.slots[0].hour, equals(8));
      expect(fetched.slots[0].minute, equals(0));
      expect(fetched.slots[0].quantity, equals(1.0));
      expect(fetched.slots[1].hour, equals(19));
      expect(fetched.slots[1].minute, equals(30));
      expect(fetched.slots[1].quantity, equals(2.0));

      final id2 = await repo.createMedicine(
        validDraft(name: 'atenololo'),
        const [DoseSlotDraft(hour: 9, minute: 0, quantity: 1.0)],
      );

      final all = await repo.getAllMedicines();
      expect(all.map((m) => m.medicine.name).toList(), equals(['atenololo', 'Zoloft']));

      await repo.setPaused(id2, true);
      final pausedMed = await repo.getMedicineById(id2);
      expect(pausedMed!.medicine.isPaused, isTrue);

      await repo.updateMedicine(
        id1,
        validDraft(
          name: 'A-Policol',
          unit: MeasurementUnit.custom,
          customUnitLabel: 'fiala',
          recurrenceType: RecurrenceType.everyXDays,
          intervalDays: 3,
        ),
        const [DoseSlotDraft(hour: 21, minute: 0, quantity: 1.5)],
      );

      final updated = await repo.getMedicineById(id1);
      expect(updated!.medicine.name, equals('A-Policol'));
      expect(updated.medicine.customUnitLabel, equals('fiala'));
      expect(updated.medicine.intervalDays, equals(3));
      expect(updated.slots.length, equals(1));
      expect(updated.slots.first.hour, equals(21));

      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(emitted.length, greaterThanOrEqualTo(2));
      expect(emitted.last.first.medicine.name, equals('A-Policol'));

      await sub.cancel();
    });

    // Covers: SPEC-001 AC-4
    test('deleteMedicine cascades to dose_schedule_slots and dose_logs', () async {
      final medId = await repo.createMedicine(
        validDraft(name: 'Gastrotaxil'),
        const [
          DoseSlotDraft(hour: 8, minute: 0, quantity: 1.0),
          DoseSlotDraft(hour: 19, minute: 30, quantity: 1.0),
        ],
      );

      final med = await repo.getMedicineById(medId);
      final slotId = med!.slots.first.id;

      await db.customInsert(
        'INSERT INTO dose_logs (medicine_id, slot_id, scheduled_at, status, quantity_taken, acted_at) '
        'VALUES (?, ?, ?, ?, ?, ?)',
        variables: [
          Variable.withInt(medId),
          Variable.withInt(slotId),
          Variable.withInt(DateTime.utc(2026, 6, 1, 8, 0).millisecondsSinceEpoch),
          Variable.withString('taken'),
          Variable.withReal(1.0),
          Variable.withInt(DateTime.utc(2026, 6, 1, 8, 5).millisecondsSinceEpoch),
        ],
      );

      await repo.deleteMedicine(medId);

      expect(await repo.getMedicineById(medId), isNull);

      final remainingSlots = await db
          .customSelect(
            'SELECT COUNT(*) AS c FROM dose_schedule_slots WHERE medicine_id = ?',
            variables: [Variable.withInt(medId)],
          )
          .getSingle();
      expect(remainingSlots.read<int>('c'), equals(0));

      final remainingLogs = await db
          .customSelect(
            'SELECT COUNT(*) AS c FROM dose_logs WHERE medicine_id = ?',
            variables: [Variable.withInt(medId)],
          )
          .getSingle();
      expect(remainingLogs.read<int>('c'), equals(0));
    });

    // Covers: SPEC-001 AC-5
    test('updateStock updates stockQuantity and lowStockThreshold', () async {
      final medId = await repo.createMedicine(
        validDraft(
          name: 'Policol',
          trackStock: true,
          stockQuantity: 10.0,
          lowStockThreshold: 3.0,
        ),
        const [DoseSlotDraft(hour: 19, minute: 45, quantity: 1.0)],
      );

      await repo.updateStock(medId, quantity: 30.0, lowStockThreshold: 5.0);

      final updated = await repo.getMedicineById(medId);
      expect(updated!.medicine.stockQuantity, equals(30.0));
      expect(updated.medicine.lowStockThreshold, equals(5.0));
    });

    // Covers: SPEC-001 AC-6
    test('rejects invalid medicine and slot inputs atomically with DomainValidationException', () async {
      Future<void> expectInvalid(
        Future<Object?> Function() action,
        String expectedField,
      ) async {
        await expectLater(
          action(),
          throwsA(
            isA<DomainValidationException>().having((e) => e.field, 'field', expectedField),
          ),
        );
      }

      const oneSlot = [DoseSlotDraft(hour: 8, minute: 0, quantity: 1.0)];

      // Blank name
      await expectInvalid(() => repo.createMedicine(validDraft(name: '   '), oneSlot), 'name');

      // Custom unit without label
      await expectInvalid(
        () => repo.createMedicine(validDraft(unit: MeasurementUnit.custom, customUnitLabel: '  '), oneSlot),
        'customUnitLabel',
      );

      // Non-custom unit with customUnitLabel
      await expectInvalid(
        () => repo.createMedicine(validDraft(unit: MeasurementUnit.pills, customUnitLabel: 'extra'), oneSlot),
        'customUnitLabel',
      );

      // everyXDays with intervalDays < 1
      await expectInvalid(
        () => repo.createMedicine(
          validDraft(recurrenceType: RecurrenceType.everyXDays, intervalDays: 0),
          oneSlot,
        ),
        'intervalDays',
      );

      // specificWeekdays with empty set
      await expectInvalid(
        () => repo.createMedicine(
          validDraft(recurrenceType: RecurrenceType.specificWeekdays, weekdays: {}),
          oneSlot,
        ),
        'weekdays',
      );

      // monthly with dayOfMonth: 32
      await expectInvalid(
        () => repo.createMedicine(
          validDraft(recurrenceType: RecurrenceType.monthly, dayOfMonth: 32),
          oneSlot,
        ),
        'dayOfMonth',
      );

      // endAt before startAt
      await expectInvalid(
        () => repo.createMedicine(
          validDraft(
            startAt: DateTime.utc(2026, 6, 10),
            endAt: DateTime.utc(2026, 6, 9),
          ),
          oneSlot,
        ),
        'endAt',
      );

      // Empty slots
      await expectInvalid(() => repo.createMedicine(validDraft(), const []), 'slots');

      // Duplicate (hour, minute) slots
      await expectInvalid(
        () => repo.createMedicine(
          validDraft(),
          const [
            DoseSlotDraft(hour: 8, minute: 0, quantity: 1.0),
            DoseSlotDraft(hour: 8, minute: 0, quantity: 2.0),
          ],
        ),
        'slots',
      );

      // Quantity <= 0
      await expectInvalid(
        () => repo.createMedicine(
          validDraft(),
          const [DoseSlotDraft(hour: 8, minute: 0, quantity: 0)],
        ),
        'quantity',
      );

      // Negative stockQuantity
      await expectInvalid(
        () => repo.createMedicine(
          validDraft(trackStock: true, stockQuantity: -1.0),
          oneSlot,
        ),
        'stockQuantity',
      );

      // Zero partial writes occurred
      expect(await repo.getAllMedicines(), isEmpty);
    });
  });
}
