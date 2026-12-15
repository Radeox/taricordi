import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taricordi/data/database/app_database.dart';
import 'package:taricordi/data/repositories/dose_log_repository.dart';
import 'package:taricordi/data/repositories/medicine_repository.dart';
import 'package:taricordi/data/repositories/settings_repository.dart';
import 'package:taricordi/domain/alarm_models.dart';
import 'package:taricordi/domain/dose_formatting.dart';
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
  TestWidgetsFlutterBinding.ensureInitialized();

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

  group('SPEC-009 Notifications & JSON Backup Recipient Support', () {
    // Covers: SPEC-009 AC-5
    test('formats recipient with em-dash in notifications (EN/IT) and omits separator when null',
        () async {
      final start = DateTime(2026, 6, 1, 0, 0);
      await medRepo.createMedicine(
        MedicineDraft(
          name: 'Aspirin',
          unit: MeasurementUnit.pills,
          recipient: 'Mario',
          recurrenceType: RecurrenceType.daily,
          startAt: start,
        ),
        const [DoseSlotDraft(hour: 8, minute: 0, quantity: 1.0)],
      );
      await medRepo.createMedicine(
        MedicineDraft(
          name: 'Syrup',
          unit: MeasurementUnit.ml,
          recipient: 'Anna',
          recurrenceType: RecurrenceType.daily,
          startAt: start,
        ),
        const [DoseSlotDraft(hour: 8, minute: 0, quantity: 5.0)],
      );
      await medRepo.createMedicine(
        MedicineDraft(
          name: 'Vitamin D',
          unit: MeasurementUnit.drops,
          recipient: null,
          recurrenceType: RecurrenceType.daily,
          startAt: start,
        ),
        const [DoseSlotDraft(hour: 8, minute: 0, quantity: 2.0)],
      );

      final now = DateTime(2026, 6, 1, 7, 0);

      // English
      await settingsRepo.updateSettings(
        const AppSettings(
          localePreference: LocalePreference.en,
          reminderMode: ReminderMode.notification,
        ),
      );
      await coordinator.resyncNextAlarm(now: now);
      final enPayload = gateway.scheduledAlarms.last;
      expect(
        enPayload.body,
        equals('Aspirin (1 pill(s)) — Mario, Syrup (5 ml) — Anna, Vitamin D (2 drop(s))'),
      );
      expect(
        enPayload.doses.map((d) => d.label).toList(),
        equals([
          'Aspirin (1 pill(s)) — Mario',
          'Syrup (5 ml) — Anna',
          'Vitamin D (2 drop(s))',
        ]),
      );

      // Italian + handleAlarmTriggered + MethodChannel serialization
      await settingsRepo.updateSettings(
        const AppSettings(
          localePreference: LocalePreference.it,
          reminderMode: ReminderMode.notification,
        ),
      );
      await coordinator.resyncNextAlarm(now: now);
      final itPayload = gateway.scheduledAlarms.last;
      expect(
        itPayload.body,
        equals('Aspirin (1 pillola/e) — Mario, Syrup (5 ml) — Anna, Vitamin D (2 goccia/e)'),
      );

      await coordinator.handleAlarmTriggered(
        itPayload,
        now: DateTime(2026, 6, 1, 8, 0),
      );
      final event = gateway.shownStandardNotifications.last;
      expect(
        event.notificationBody,
        equals('Aspirin (1 pillola/e) — Mario, Syrup (5 ml) — Anna, Vitamin D (2 goccia/e)'),
      );

      // Verify AndroidAlarmPlatformGateway serializes recipient labels over MethodChannel
      final calls = <MethodCall>[];
      const channel = MethodChannel(AndroidAlarmPlatformGateway.channelName);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });

      final androidGateway = AndroidAlarmPlatformGateway();
      await androidGateway.showStandardNotification(event);
      expect(calls.length, equals(1));
      final args = Map<String, dynamic>.from(calls.single.arguments as Map);
      expect(
        args['body'],
        equals('Aspirin (1 pillola/e) — Mario, Syrup (5 ml) — Anna, Vitamin D (2 goccia/e)'),
      );
      final serializedPayload =
          AlarmPayload.fromJson(jsonDecode(args['payloadJson'] as String) as Map<String, dynamic>);
      expect(serializedPayload.doses.first.label, contains('— Mario'));
      expect(serializedPayload.doses.last.label, isNot(contains('—')));

      // Direct unit check on formatter with blank recipient
      final blankDose = event.items.last.dose;
      final enL10n = resolveNotificationLocalizations(LocalePreference.en);
      expect(formatDoseNotificationLabel(blankDose, enL10n), equals('Vitamin D (2 drop(s))'));
    });

    // Covers: SPEC-009 AC-7
    test('exports/imports recipient in v1 backup, supports legacy v1, and deduplicates by recipient',
        () async {
      final start = DateTime(2026, 6, 1, 0, 0);
      await medRepo.createMedicine(
        MedicineDraft(
          name: 'Aspirin',
          unit: MeasurementUnit.pills,
          recipient: 'Mario',
          recurrenceType: RecurrenceType.daily,
          startAt: start,
        ),
        const [DoseSlotDraft(hour: 8, minute: 0, quantity: 1.0)],
      );
      await medRepo.createMedicine(
        MedicineDraft(
          name: 'Aspirin',
          unit: MeasurementUnit.pills,
          recipient: 'Anna',
          recurrenceType: RecurrenceType.daily,
          startAt: start,
        ),
        const [DoseSlotDraft(hour: 8, minute: 0, quantity: 1.0)],
      );
      await medRepo.createMedicine(
        MedicineDraft(
          name: 'Omega 3',
          unit: MeasurementUnit.capsules,
          recipient: null,
          recurrenceType: RecurrenceType.daily,
          startAt: start,
        ),
        const [DoseSlotDraft(hour: 12, minute: 0, quantity: 1.0)],
      );

      final exported = await backupService.exportToJson(now: DateTime.utc(2026, 12, 16, 10, 0));
      final decoded = jsonDecode(exported) as Map<String, dynamic>;
      expect(decoded['schemaVersion'], equals(1));
      final medsJson = (decoded['medicines'] as List).cast<Map<String, dynamic>>();
      expect(medsJson.length, equals(3));
      expect(
        medsJson.where((m) => m['name'] == 'Aspirin').map((m) => m['recipient']).toSet(),
        equals({'Mario', 'Anna'}),
      );
      expect(medsJson.firstWhere((m) => m['name'] == 'Omega 3')['recipient'], isNull);

      // Import into a fresh DB: both Aspirin entries (Mario & Anna) must be imported, 0 skipped
      final db2 = AppDatabase(NativeDatabase.memory());
      addTearDown(db2.close);
      final medRepo2 = MedicineRepository(db2);
      final logRepo2 = DoseLogRepository(db2);
      final settingsRepo2 = SettingsRepository(db2);
      final engine2 = ScheduleEngine(medRepo2, logRepo2);
      final actions2 = DoseActionService(db2, medRepo2, logRepo2, settingsRepo2);
      final stock2 = StockService(db2, medRepo2, engine2);
      final coord2 = ReminderCoordinator(
        gateway: FakeAlarmPlatformGateway(),
        scheduleEngine: engine2,
        doseActionService: actions2,
        settingsRepository: settingsRepo2,
        medicineRepository: medRepo2,
        stockService: stock2,
      );
      addTearDown(coord2.dispose);
      final backup2 = MedicineBackupService(
        database: db2,
        medicineRepository: medRepo2,
        reminderCoordinator: coord2,
      );

      final firstImport = await backup2.importFromJson(exported, now: start);
      expect(firstImport.importedCount, equals(3));
      expect(firstImport.skippedDuplicates, equals(0));

      // Re-importing the exact same backup skips all 3 as duplicates
      final secondImport = await backup2.importFromJson(exported, now: start);
      expect(secondImport.importedCount, equals(0));
      expect(secondImport.skippedDuplicates, equals(3));

      // Legacy v1 backup JSON without 'recipient' key imports cleanly with recipient == null
      final legacyJson = jsonEncode({
        'schemaVersion': 1,
        'medicines': [
          {
            'name': 'Aspirin',
            'unit': 'pills',
            'recurrenceType': 'daily',
            'slots': [
              {'hour': 8, 'minute': 0, 'quantity': 1.0},
            ],
          },
        ],
      });
      final legacyResult = await backup2.importFromJson(legacyJson, now: start);
      expect(legacyResult.importedCount, equals(1));
      expect(legacyResult.skippedDuplicates, equals(0));
      final importedAll = await medRepo2.getAllMedicines();
      expect(
        importedAll.where((m) => m.medicine.name == 'Aspirin').map((m) => m.medicine.recipient).toSet(),
        equals({'Mario', 'Anna', null}),
      );
    });

    // Covers: SPEC-009 AC-7
    test('rejects non-string recipient in backup JSON atomically with zero writes', () async {
      final badJson = jsonEncode({
        'schemaVersion': 1,
        'medicines': [
          {
            'name': 'BadMed',
            'unit': 'pills',
            'recipient': 123,
            'recurrenceType': 'daily',
            'slots': [
              {'hour': 8, 'minute': 0, 'quantity': 1.0},
            ],
          },
          {
            'name': 'GoodMed',
            'unit': 'pills',
            'recipient': 'Mario',
            'recurrenceType': 'daily',
            'slots': [
              {'hour': 9, 'minute': 0, 'quantity': 1.0},
            ],
          },
        ],
      });

      await expectLater(
        backupService.importFromJson(badJson, now: DateTime(2026, 6, 1)),
        throwsA(
          isA<DomainValidationException>()
              .having((e) => e.code, 'code', 'invalid_backup_format')
              .having((e) => e.field, 'field', 'medicines[0].recipient'),
        ),
      );
      expect(await medRepo.getAllMedicines(), isEmpty);
    });
  });
}
