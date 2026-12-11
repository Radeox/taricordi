import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taricordi/data/database/app_database.dart';
import 'package:taricordi/data/repositories/dose_log_repository.dart';
import 'package:taricordi/data/repositories/medicine_repository.dart';
import 'package:taricordi/data/repositories/settings_repository.dart';
import 'package:taricordi/domain/alarm_models.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/models.dart';
import 'package:taricordi/services/alarm_platform_gateway.dart';
import 'package:taricordi/services/dose_action_service.dart';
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
  });

  tearDown(() async {
    await coordinator.dispose();
    await db.close();
  });

  group('SPEC-006 Overdue & Due-Now Delayed Alarm Merging', () {
    // Covers: SPEC-006 AC-4
    test('resyncNextAlarm merges same-day overdue and due-delayed doses into earlier upcoming alarm',
        () async {
      final s = await settingsRepo.getSettings();
      await settingsRepo.updateSettings(s.copyWith(reRemindIntervalMinutes: 30));

      final medAId = await medRepo.createMedicine(
        MedicineDraft(
          name: 'MorningMed',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 2, 0, 0),
        ),
        const [DoseSlotDraft(hour: 8, minute: 0, quantity: 1.0)],
      );
      final medBId = await medRepo.createMedicine(
        MedicineDraft(
          name: 'AfternoonMed',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 2, 0, 0),
        ),
        const [DoseSlotDraft(hour: 15, minute: 3, quantity: 1.0)],
      );

      // Delay MorningMed 08:00 to 08:30 (already past due at 14:53)
      await actions.delayDose(
        medAId,
        DateTime(2026, 6, 2, 8, 0),
        delay: const Duration(minutes: 30),
        now: DateTime(2026, 6, 2, 8, 0),
      );

      // now = 14:53, reRemindAt = 15:23 > nextGroup.dueAt = 15:03 -> 15:03 wins AND includes MorningMed
      await coordinator.resyncNextAlarm(now: DateTime(2026, 6, 2, 14, 53));

      final scheduled = gateway.scheduledAlarms.last;
      expect(scheduled.dueAt.toLocal(), equals(DateTime(2026, 6, 2, 15, 3)));
      expect(scheduled.doses.length, equals(2));
      expect(scheduled.doses.map((d) => d.medicineId).toList(), equals([medAId, medBId]));
    });

    // Covers: SPEC-006 AC-5
    test('handleAlarmTriggered merges same-day overdue pending and due-now delayed doses', () async {
      final medAId = await medRepo.createMedicine(
        MedicineDraft(
          name: 'MedA',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 2, 0, 0),
        ),
        const [DoseSlotDraft(hour: 8, minute: 0, quantity: 1.0)],
      );
      final medBId = await medRepo.createMedicine(
        MedicineDraft(
          name: 'MedB',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 2, 0, 0),
        ),
        const [DoseSlotDraft(hour: 8, minute: 15, quantity: 1.0)],
      );
      final medCId = await medRepo.createMedicine(
        MedicineDraft(
          name: 'MedC',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 2, 0, 0),
        ),
        const [DoseSlotDraft(hour: 9, minute: 0, quantity: 1.0)],
      );

      // Delay MedB (08:15) by 30m -> effectiveDueAt = 08:45 (past due at 09:00)
      await actions.delayDose(
        medBId,
        DateTime(2026, 6, 2, 8, 15),
        delay: const Duration(minutes: 30),
        now: DateTime(2026, 6, 2, 8, 15),
      );

      final events = <ActiveReminderEvent>[];
      final sub = coordinator.activeReminderStream.listen(events.add);
      addTearDown(sub.cancel);

      // Payload only references MedC at 09:00
      final payload = AlarmPayload.forGroup(
        dueAt: DateTime(2026, 6, 2, 9, 0),
        doses: [DoseRef(medicineId: medCId, scheduledAt: DateTime(2026, 6, 2, 9, 0))],
      );

      await coordinator.handleAlarmTriggered(payload, now: DateTime(2026, 6, 2, 9, 0));

      expect(events.length, equals(1));
      final itemIds = events.single.items.map((i) => i.dose.medicine.id).toList();
      expect(itemIds, equals([medAId, medBId, medCId]));
    });

    // Covers: SPEC-006 AC-6
    test('excludes future-delayed doses, yesterday overdue doses, and midnight-crossing overdue doses',
        () async {
      final s = await settingsRepo.getSettings();
      await settingsRepo.updateSettings(s.copyWith(reRemindIntervalMinutes: 30));

      // 1) Future-delayed dose (08:00 delayed to 09:30) must NOT appear in 09:00 alarm
      final medFutureDelayedId = await medRepo.createMedicine(
        MedicineDraft(
          name: 'SnoozedMed',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 2, 0, 0),
        ),
        const [DoseSlotDraft(hour: 8, minute: 0, quantity: 1.0)],
      );
      await actions.delayDose(
        medFutureDelayedId,
        DateTime(2026, 6, 2, 8, 0),
        delay: const Duration(minutes: 90),
        now: DateTime(2026, 6, 2, 8, 0),
      );

      // 2) Yesterday overdue dose (June 1 08:00, every 2 days so next is June 3)
      await medRepo.createMedicine(
        MedicineDraft(
          name: 'YesterdayMed',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.everyXDays,
          intervalDays: 2,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 8, minute: 0, quantity: 1.0)],
      );

      // 3) Current 09:00 dose
      final medNineId = await medRepo.createMedicine(
        MedicineDraft(
          name: 'NineAmMed',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 2, 0, 0),
        ),
        const [DoseSlotDraft(hour: 9, minute: 0, quantity: 1.0)],
      );

      final events = <ActiveReminderEvent>[];
      final sub = coordinator.activeReminderStream.listen(events.add);
      addTearDown(sub.cancel);

      final payloadNine = AlarmPayload.forGroup(
        dueAt: DateTime(2026, 6, 2, 9, 0),
        doses: [DoseRef(medicineId: medNineId, scheduledAt: DateTime(2026, 6, 2, 9, 0))],
      );
      await coordinator.handleAlarmTriggered(payloadNine, now: DateTime(2026, 6, 2, 9, 0));

      expect(events.length, equals(1));
      expect(events.single.items.map((i) => i.dose.medicine.id).toList(), equals([medNineId]));

      // 4) Midnight boundary in resyncNextAlarm:
      // On June 1 at 23:55, June 1 22:00 is overdue; June 2 00:10 is nextGroup (< reRemind 00:25).
      // Because June 2 00:10 is a new calendar day, June 1's overdue dose must NOT be merged.
      final midnightDb = AppDatabase(NativeDatabase.memory());
      addTearDown(midnightDb.close);
      final mMedRepo = MedicineRepository(midnightDb);
      final mLogRepo = DoseLogRepository(midnightDb);
      final mSettingsRepo = SettingsRepository(midnightDb);
      final mEngine = ScheduleEngine(mMedRepo, mLogRepo);
      final mActions = DoseActionService(midnightDb, mMedRepo, mLogRepo, mSettingsRepo);
      final mStock = StockService(midnightDb, mMedRepo, mEngine);
      final mGateway = FakeAlarmPlatformGateway();
      final mCoord = ReminderCoordinator(
        gateway: mGateway,
        scheduleEngine: mEngine,
        doseActionService: mActions,
        settingsRepository: mSettingsRepo,
        medicineRepository: mMedRepo,
        stockService: mStock,
      );
      addTearDown(mCoord.dispose);

      final ms = await mSettingsRepo.getSettings();
      await mSettingsRepo.updateSettings(ms.copyWith(reRemindIntervalMinutes: 30));

      await mMedRepo.createMedicine(
        MedicineDraft(
          name: 'LateNightMed',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.everyXDays,
          intervalDays: 2,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 22, minute: 0, quantity: 1.0)],
      );
      final earlyNextDayId = await mMedRepo.createMedicine(
        MedicineDraft(
          name: 'EarlyNextDayMed',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 2, 0, 0),
        ),
        const [DoseSlotDraft(hour: 0, minute: 10, quantity: 1.0)],
      );

      await mCoord.resyncNextAlarm(now: DateTime(2026, 6, 1, 23, 55));
      final nextDayAlarm = mGateway.scheduledAlarms.last;
      expect(nextDayAlarm.dueAt.toLocal(), equals(DateTime(2026, 6, 2, 0, 10)));
      expect(nextDayAlarm.doses.map((d) => d.medicineId).toList(), equals([earlyNextDayId]));
    });
  });
}
