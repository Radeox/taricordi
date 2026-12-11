import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taricordi/data/database/app_database.dart';
import 'package:taricordi/data/repositories/dose_log_repository.dart';
import 'package:taricordi/data/repositories/medicine_repository.dart';
import 'package:taricordi/data/repositories/settings_repository.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/exceptions.dart';
import 'package:taricordi/domain/models.dart';
import 'package:taricordi/services/alarm_platform_gateway.dart';
import 'package:taricordi/services/dose_action_service.dart';
import 'package:taricordi/services/medicine_backup_service.dart';
import 'package:taricordi/services/reminder_coordinator.dart';
import 'package:taricordi/services/schedule_engine.dart';
import 'package:taricordi/services/stock_service.dart';

void main() {
  late AppDatabase db;
  late MedicineRepository medRepo;
  late DoseLogRepository logRepo;
  late SettingsRepository settingsRepo;
  late ScheduleEngine engine;
  late DoseActionService actions;
  late StockService stockService;
  late FakeAlarmPlatformGateway gateway;
  late ReminderCoordinator coordinator;
  late MedicineBackupService backupService;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    medRepo = MedicineRepository(db);
    logRepo = DoseLogRepository(db);
    settingsRepo = SettingsRepository(db);
    engine = ScheduleEngine(medRepo, logRepo);
    actions = DoseActionService(db, medRepo, logRepo, settingsRepo);
    stockService = StockService(db, medRepo, engine);
    gateway = FakeAlarmPlatformGateway();
    coordinator = ReminderCoordinator(
      gateway: gateway,
      scheduleEngine: engine,
      doseActionService: actions,
      settingsRepository: settingsRepo,
      medicineRepository: medRepo,
      stockService: stockService,
    );
    backupService = MedicineBackupService(
      database: db,
      medicineRepository: medRepo,
      reminderCoordinator: coordinator,
    );
  });

  tearDown(() async {
    await coordinator.dispose();
    await db.close();
  });

  group('SPEC-005 MedicineBackupService', () {
    // Covers: SPEC-005 AC-1
    test('exportToJson serializes all medicine fields and handles empty DB', () async {
      final emptyJson = await backupService.exportToJson(now: DateTime.utc(2026, 12, 11, 14, 0));
      final emptyDecoded = jsonDecode(emptyJson) as Map<String, dynamic>;
      expect(emptyDecoded['schemaVersion'], equals(1));
      expect(emptyDecoded['exportedAt'], equals('2026-12-11T14:00:00.000Z'));
      expect(emptyDecoded['medicines'], equals(<dynamic>[]));

      await medRepo.createMedicine(
        MedicineDraft(
          name: 'Vitamin D',
          icon: MedicineIcon.dropper,
          unit: MeasurementUnit.custom,
          customUnitLabel: 'drops',
          notes: 'With breakfast',
          recurrenceType: RecurrenceType.everyXDays,
          intervalDays: 2,
          startAt: DateTime(2026, 6, 1, 0, 0),
          endAt: DateTime(2026, 12, 31, 23, 59),
          isPaused: false,
          trackStock: true,
          stockQuantity: 30.0,
          lowStockThreshold: 5.0,
        ),
        const [
          DoseSlotDraft(hour: 8, minute: 30, quantity: 4.0),
          DoseSlotDraft(hour: 20, minute: 0, quantity: 2.0),
        ],
      );
      await medRepo.createMedicine(
        MedicineDraft(
          name: 'Aspirin',
          icon: MedicineIcon.pill,
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.specificWeekdays,
          weekdays: const {1, 3, 5},
          startAt: DateTime(2026, 6, 1, 0, 0),
          isPaused: true,
          trackStock: false,
        ),
        const [DoseSlotDraft(hour: 9, minute: 0, quantity: 1.0)],
      );

      final exported = await backupService.exportToJson(now: DateTime.utc(2026, 12, 11, 14, 30));
      // Pretty-printed with 2-space indentation
      expect(exported, contains('\n  "schemaVersion": 1'));
      final decoded = jsonDecode(exported) as Map<String, dynamic>;
      final meds = (decoded['medicines'] as List).cast<Map<String, dynamic>>();
      expect(meds.length, equals(2));

      final vitD = meds.firstWhere((m) => m['name'] == 'Vitamin D');
      expect(vitD['icon'], equals('dropper'));
      expect(vitD['unit'], equals('custom'));
      expect(vitD['customUnitLabel'], equals('drops'));
      expect(vitD['notes'], equals('With breakfast'));
      expect(vitD['recurrenceType'], equals('everyXDays'));
      expect(vitD['intervalDays'], equals(2));
      expect(vitD['trackStock'], isTrue);
      expect(vitD['stockQuantity'], equals(30.0));
      expect(vitD['lowStockThreshold'], equals(5.0));
      expect((vitD['slots'] as List).length, equals(2));

      final aspirin = meds.firstWhere((m) => m['name'] == 'Aspirin');
      expect(aspirin['recurrenceType'], equals('specificWeekdays'));
      expect(aspirin['weekdays'], equals([1, 3, 5]));
      expect(aspirin['isPaused'], isTrue);
    });

    // Covers: SPEC-005 AC-2
    test('importFromJson supports canonical schema and bare JSON array with defaults and resyncs',
        () async {
      await medRepo.createMedicine(
        MedicineDraft(
          name: 'Magnesium',
          icon: MedicineIcon.bottle,
          unit: MeasurementUnit.pills,
          notes: 'Evening',
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
          trackStock: true,
          stockQuantity: 20.0,
          lowStockThreshold: 4.0,
        ),
        const [DoseSlotDraft(hour: 21, minute: 0, quantity: 1.0)],
      );
      final exported = await backupService.exportToJson(now: DateTime.utc(2026, 6, 1, 10, 0));

      // Fresh DB for round-trip import
      final db2 = AppDatabase(NativeDatabase.memory());
      addTearDown(db2.close);
      final medRepo2 = MedicineRepository(db2);
      final logRepo2 = DoseLogRepository(db2);
      final settingsRepo2 = SettingsRepository(db2);
      final engine2 = ScheduleEngine(medRepo2, logRepo2);
      final actions2 = DoseActionService(db2, medRepo2, logRepo2, settingsRepo2);
      final stock2 = StockService(db2, medRepo2, engine2);
      final gateway2 = FakeAlarmPlatformGateway();
      final coordinator2 = ReminderCoordinator(
        gateway: gateway2,
        scheduleEngine: engine2,
        doseActionService: actions2,
        settingsRepository: settingsRepo2,
        medicineRepository: medRepo2,
        stockService: stock2,
      );
      addTearDown(coordinator2.dispose);
      final backup2 = MedicineBackupService(
        database: db2,
        medicineRepository: medRepo2,
        reminderCoordinator: coordinator2,
      );

      final res1 = await backup2.importFromJson(exported, now: DateTime(2026, 6, 1, 12, 0));
      expect(res1.importedCount, equals(1));
      expect(res1.skippedDuplicates, equals(0));
      expect(gateway2.scheduledAlarms, isNotEmpty);

      // Bare JSON array with minimal fields (defaults applied)
      final bareJson = jsonEncode([
        {
          'name': 'Zinc',
          'unit': 'pills',
          'recurrenceType': 'daily',
          'slots': [
            {'hour': 8, 'minute': 0, 'quantity': 1},
          ],
        },
      ]);
      final res2 = await backup2.importFromJson(bareJson, now: DateTime(2026, 6, 1, 12, 0));
      expect(res2.importedCount, equals(1));
      expect(res2.skippedDuplicates, equals(0));

      final all = await medRepo2.getAllMedicines();
      expect(all.length, equals(2));
      final zinc = all.firstWhere((m) => m.medicine.name == 'Zinc');
      expect(zinc.medicine.icon, equals(MedicineIcon.pill));
      expect(zinc.medicine.isPaused, isFalse);
      expect(zinc.medicine.trackStock, isFalse);
      expect(zinc.slots.single.hour, equals(8));
    });

    // Covers: SPEC-005 AC-3
    test('importFromJson merges without deleting existing and skips exact duplicates', () async {
      await medRepo.createMedicine(
        MedicineDraft(
          name: 'Aspirin',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 8, minute: 0, quantity: 1.0)],
      );

      final payload = jsonEncode({
        'schemaVersion': 1,
        'medicines': [
          {
            'name': '  aspirin ',
            'unit': 'pills',
            'recurrenceType': 'daily',
            'slots': [
              {'hour': 8, 'minute': 0, 'quantity': 1.0},
            ],
          },
          {
            'name': 'Ibuprofen',
            'unit': 'pills',
            'recurrenceType': 'daily',
            'slots': [
              {'hour': 12, 'minute': 0, 'quantity': 1.0},
            ],
          },
          {
            'name': 'Ibuprofen',
            'unit': 'pills',
            'recurrenceType': 'daily',
            'slots': [
              {'hour': 12, 'minute': 0, 'quantity': 1.0},
            ],
          },
        ],
      });

      final result = await backupService.importFromJson(payload, now: DateTime(2026, 6, 1, 9, 0));
      expect(result.importedCount, equals(1));
      expect(result.skippedDuplicates, equals(2));

      final all = await medRepo.getAllMedicines();
      expect(all.map((m) => m.medicine.name).toSet(), equals({'Aspirin', 'Ibuprofen'}));
    });

    // Covers: SPEC-005 AC-4
    test('importFromJson rejects malformed JSON, unsupported schema, and rolls back atomically',
        () async {
      await expectLater(
        backupService.importFromJson('{not valid json'),
        throwsA(isA<DomainValidationException>()),
      );

      await expectLater(
        backupService.importFromJson(jsonEncode({'schemaVersion': 99, 'medicines': []})),
        throwsA(
          isA<DomainValidationException>()
              .having((e) => e.code, 'code', 'unsupported_schema_version'),
        ),
      );

      // Item 1 valid, Item 2 invalid (quantity <= 0) -> atomic rollback, 0 inserted
      final partialBad = jsonEncode({
        'schemaVersion': 1,
        'medicines': [
          {
            'name': 'ValidMed',
            'unit': 'pills',
            'recurrenceType': 'daily',
            'slots': [
              {'hour': 8, 'minute': 0, 'quantity': 1.0},
            ],
          },
          {
            'name': 'BrokenMed',
            'unit': 'pills',
            'recurrenceType': 'daily',
            'slots': [
              {'hour': 9, 'minute': 0, 'quantity': 0.0},
            ],
          },
        ],
      });

      await expectLater(
        backupService.importFromJson(partialBad, now: DateTime(2026, 6, 1, 7, 0)),
        throwsA(isA<DomainValidationException>()),
      );
      expect(await medRepo.getAllMedicines(), isEmpty);
    });
  });
}
