import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taricordi/data/database/app_database.dart';
import 'package:taricordi/data/repositories/dose_log_repository.dart';
import 'package:taricordi/data/repositories/medicine_repository.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/exceptions.dart';
import 'package:taricordi/domain/models.dart';
import 'package:taricordi/services/schedule_engine.dart';
import 'package:taricordi/services/stock_service.dart';

void main() {
  late AppDatabase db;
  late MedicineRepository medRepo;
  late DoseLogRepository logRepo;
  late ScheduleEngine engine;
  late StockService stockService;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    medRepo = MedicineRepository(db);
    logRepo = DoseLogRepository(db);
    engine = ScheduleEngine(medRepo, logRepo);
    stockService = StockService(db, medRepo, engine);
  });

  tearDown(() async {
    await db.close();
  });

  group('SPEC-002 StockService', () {
    // Covers: SPEC-002 AC-7
    test('refillStock increments tracked stock quantity', () async {
      final medId = await medRepo.createMedicine(
        MedicineDraft(
          name: 'Policol',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
          trackStock: true,
          stockQuantity: 0.0,
          lowStockThreshold: 5.0,
        ),
        const [DoseSlotDraft(hour: 19, minute: 30, quantity: 1.0)],
      );

      final updatedQty = await stockService.refillStock(medId, addedQuantity: 20.0);
      expect(updatedQty, equals(20.0));
      expect((await medRepo.getMedicineById(medId))!.medicine.stockQuantity, equals(20.0));
    });

    // Covers: SPEC-002 AC-9
    test('computeStockStatus detects low stock and computes estimatedDaysRemaining', () async {
      final medId = await medRepo.createMedicine(
        MedicineDraft(
          name: 'Policol',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
          trackStock: true,
          stockQuantity: 3.0,
          lowStockThreshold: 5.0,
        ),
        const [DoseSlotDraft(hour: 19, minute: 30, quantity: 1.0)],
      );

      final med = (await medRepo.getMedicineById(medId))!;
      final status = stockService.computeStockStatus(
        med,
        now: DateTime(2026, 6, 1, 10, 0),
      );

      expect(status.isTracked, isTrue);
      expect(status.isLowStock, isTrue);
      expect(status.currentQuantity, equals(3.0));
      expect(status.estimatedDaysRemaining, equals(2));
    });

    // Covers: SPEC-002 AC-11
    test('refillStock rejects <= 0 addedQuantity and untracked medicines', () async {
      final untrackedId = await medRepo.createMedicine(
        MedicineDraft(
          name: 'Untracked',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
          trackStock: false,
        ),
        const [DoseSlotDraft(hour: 8, minute: 0, quantity: 1.0)],
      );

      final trackedId = await medRepo.createMedicine(
        MedicineDraft(
          name: 'Tracked',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
          trackStock: true,
          stockQuantity: 5.0,
        ),
        const [DoseSlotDraft(hour: 8, minute: 0, quantity: 1.0)],
      );

      await expectLater(
        stockService.refillStock(trackedId, addedQuantity: 0),
        throwsA(isA<DomainValidationException>().having((e) => e.field, 'field', 'addedQuantity')),
      );

      await expectLater(
        stockService.refillStock(untrackedId, addedQuantity: 10),
        throwsA(isA<DomainValidationException>().having((e) => e.field, 'field', 'trackStock')),
      );
    });
  });
}
