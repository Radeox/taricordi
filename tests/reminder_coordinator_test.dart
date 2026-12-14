import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taricordi/data/database/app_database.dart';
import 'package:taricordi/data/repositories/dose_log_repository.dart';
import 'package:taricordi/data/repositories/medicine_repository.dart';
import 'package:taricordi/data/repositories/settings_repository.dart';
import 'package:taricordi/domain/alarm_models.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/exceptions.dart';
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

  group('SPEC-003 ReminderCoordinator', () {
    // Covers: SPEC-003 AC-2
    test('resyncNextAlarm schedules earliest grouped alarm and cancels when none remain', () async {
      final m1 = await medRepo.createMedicine(
        MedicineDraft(
          name: 'Atenololo',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 19, minute: 30, quantity: 1.0)],
      );
      final m2 = await medRepo.createMedicine(
        MedicineDraft(
          name: 'Piroxicam',
          unit: MeasurementUnit.applications,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 19, minute: 30, quantity: 1.0)],
      );

      await coordinator.resyncNextAlarm(now: DateTime(2026, 6, 1, 18, 0));

      expect(gateway.scheduledAlarms.length, equals(1));
      final scheduled = gateway.scheduledAlarms.last;
      expect(scheduled.dueAt.toLocal(), equals(DateTime(2026, 6, 1, 19, 30)));
      expect(scheduled.doses.map((d) => d.medicineId).toSet(), equals({m1, m2}));

      await medRepo.setPaused(m1, true);
      await medRepo.setPaused(m2, true);
      await coordinator.resyncNextAlarm(now: DateTime(2026, 6, 1, 18, 5));
      expect(gateway.cancelScheduledAlarmCount, equals(1));
    });

    // Covers: SPEC-003 AC-3
    test('handleAlarmTriggered dispatches lockscreen alarm with stock status and chains next alarm', () async {
      final m1 = await medRepo.createMedicine(
        MedicineDraft(
          name: 'Policol',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
          trackStock: true,
          stockQuantity: 2.0,
          lowStockThreshold: 5.0,
        ),
        const [DoseSlotDraft(hour: 19, minute: 30, quantity: 1.0)],
      );
      final m2 = await medRepo.createMedicine(
        MedicineDraft(
          name: 'Gastrotaxil',
          unit: MeasurementUnit.ml,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 19, minute: 30, quantity: 5.0)],
      );

      final events = <ActiveReminderEvent>[];
      final sub = coordinator.activeReminderStream.listen(events.add);

      final dueAt = DateTime(2026, 6, 1, 19, 30);
      final payload = AlarmPayload.forGroup(
        dueAt: dueAt,
        doses: [
          DoseRef(medicineId: m1, scheduledAt: dueAt),
          DoseRef(medicineId: m2, scheduledAt: dueAt),
        ],
      );

      await coordinator.handleAlarmTriggered(payload, now: dueAt);

      expect(gateway.shownLockscreenAlarms.length, equals(1));
      expect(gateway.shownStandardNotifications, isEmpty);
      final shown = gateway.shownLockscreenAlarms.single;
      expect(shown.items.length, equals(2));
      final policolItem = shown.items.firstWhere((i) => i.dose.medicine.id == m1);
      expect(policolItem.stockStatus.isLowStock, isTrue);

      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(events.length, equals(1));

      // Unanswered alarm auto-arms re-remind after default reRemindIntervalMinutes (15m)
      expect(gateway.scheduledAlarms.last.dueAt.toLocal(), equals(DateTime(2026, 6, 1, 19, 45)));
      await sub.cancel();
    });

    // Covers: SPEC-003 AC-4
    test('handleAlarmTriggered dispatches standard notification in notification mode', () async {
      await settingsRepo.updateSettings(
        const AppSettings(reminderMode: ReminderMode.notification),
      );
      final m1 = await medRepo.createMedicine(
        MedicineDraft(
          name: 'Policol',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 19, minute: 30, quantity: 1.0)],
      );

      final dueAt = DateTime(2026, 6, 1, 19, 30);
      await coordinator.handleAlarmTriggered(
        AlarmPayload.forGroup(
          dueAt: dueAt,
          doses: [DoseRef(medicineId: m1, scheduledAt: dueAt)],
        ),
        now: dueAt,
      );

      expect(gateway.shownStandardNotifications.length, equals(1));
      expect(gateway.shownLockscreenAlarms, isEmpty);
      expect(gateway.scheduledAlarms.last.dueAt.toLocal(), equals(DateTime(2026, 6, 1, 19, 45)));
    });

    // Covers: SPEC-003 AC-5
    test('filters out already-taken or paused doses on alarm trigger and suppresses empty alerts', () async {
      final m1 = await medRepo.createMedicine(
        MedicineDraft(
          name: 'MedA',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 19, minute: 30, quantity: 1.0)],
      );
      final m2 = await medRepo.createMedicine(
        MedicineDraft(
          name: 'MedB',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 19, minute: 30, quantity: 1.0)],
      );

      final dueAt = DateTime(2026, 6, 1, 19, 30);
      await actions.confirmDose(m1, dueAt, now: DateTime(2026, 6, 1, 19, 0));

      final payload = AlarmPayload.forGroup(
        dueAt: dueAt,
        doses: [
          DoseRef(medicineId: m1, scheduledAt: dueAt),
          DoseRef(medicineId: m2, scheduledAt: dueAt),
        ],
      );

      await coordinator.handleAlarmTriggered(payload, now: dueAt);
      expect(gateway.shownLockscreenAlarms.length, equals(1));
      expect(gateway.shownLockscreenAlarms.single.items.single.dose.medicine.id, equals(m2));

      // Now mark m2 taken too -> suppressed completely
      await actions.confirmDose(m2, dueAt, now: DateTime(2026, 6, 1, 19, 31));
      await coordinator.handleAlarmTriggered(payload, now: dueAt);
      expect(gateway.shownLockscreenAlarms.length, equals(1));
    });

    // Covers: SPEC-003 AC-6
    test('handleActionConfirm logs doses, decrements stock, cancels notification, and resyncs', () async {
      final m1 = await medRepo.createMedicine(
        MedicineDraft(
          name: 'MedA',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
          trackStock: true,
          stockQuantity: 10.0,
        ),
        const [DoseSlotDraft(hour: 19, minute: 30, quantity: 2.0)],
      );
      final m2 = await medRepo.createMedicine(
        MedicineDraft(
          name: 'MedB',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 19, minute: 30, quantity: 1.0)],
      );

      final dueAt = DateTime(2026, 6, 1, 19, 30);
      final payload = AlarmPayload.forGroup(
        dueAt: dueAt,
        doses: [
          DoseRef(medicineId: m1, scheduledAt: dueAt),
          DoseRef(medicineId: m2, scheduledAt: dueAt),
        ],
      );

      await coordinator.handleActionConfirm(
        payload.doses,
        notificationId: payload.notificationId,
        now: DateTime(2026, 6, 1, 19, 31),
      );

      expect((await medRepo.getMedicineById(m1))!.medicine.stockQuantity, equals(8.0));
      expect((await logRepo.getLogForOccurrence(m1, dueAt))!.status, equals(DoseStatus.taken));
      expect((await logRepo.getLogForOccurrence(m2, dueAt))!.status, equals(DoseStatus.taken));
      expect(gateway.cancelledNotificationIds, contains(payload.notificationId));
      expect(gateway.scheduledAlarms.last.dueAt.toLocal(), equals(DateTime(2026, 6, 2, 19, 30)));
    });

    // Covers: SPEC-003 AC-7
    test('handleActionDelay uses defaultDelayMinutes or explicit delay and arms delayed alarm', () async {
      final m1 = await medRepo.createMedicine(
        MedicineDraft(
          name: 'Policol',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 19, minute: 30, quantity: 1.0)],
      );

      final dueAt = DateTime(2026, 6, 1, 19, 30);
      final target = [DoseRef(medicineId: m1, scheduledAt: dueAt)];

      await coordinator.handleActionDelay(
        target,
        notificationId: 42,
        now: DateTime(2026, 6, 1, 19, 31),
      );
      expect(gateway.cancelledNotificationIds, contains(42));
      expect(gateway.scheduledAlarms.last.dueAt.toLocal(), equals(DateTime(2026, 6, 1, 20, 1)));

      await coordinator.handleActionDelay(
        target,
        delay: const Duration(minutes: 10),
        notificationId: 43,
        now: DateTime(2026, 6, 1, 19, 31),
      );
      expect(gateway.scheduledAlarms.last.dueAt.toLocal(), equals(DateTime(2026, 6, 1, 19, 41)));
    });

    // Covers: SPEC-003 AC-8
    test('handleActionSkip logs skipped, cancels notification, and resyncs', () async {
      final m1 = await medRepo.createMedicine(
        MedicineDraft(
          name: 'Policol',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 19, minute: 30, quantity: 1.0)],
      );

      final dueAt = DateTime(2026, 6, 1, 19, 30);
      await coordinator.handleActionSkip(
        [DoseRef(medicineId: m1, scheduledAt: dueAt)],
        notificationId: 77,
        now: DateTime(2026, 6, 1, 19, 31),
      );

      expect((await logRepo.getLogForOccurrence(m1, dueAt))!.status, equals(DoseStatus.skipped));
      expect(gateway.cancelledNotificationIds, contains(77));
      expect(gateway.scheduledAlarms.last.dueAt.toLocal(), equals(DateTime(2026, 6, 2, 19, 30)));
    });

    // Covers: SPEC-003 AC-9
    test('handleSystemResync re-arms next exact alarm after reboot', () async {
      await medRepo.createMedicine(
        MedicineDraft(
          name: 'MorningMed',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 8, minute: 0, quantity: 1.0)],
      );

      await coordinator.handleSystemResync(now: DateTime(2026, 6, 1, 21, 0));
      expect(gateway.scheduledAlarms.length, equals(1));
      // June 1 08:00 is overdue today -> re-remind armed for 21:00 + 15m
      expect(gateway.scheduledAlarms.single.dueAt.toLocal(), equals(DateTime(2026, 6, 1, 21, 15)));
    });

    // Covers: SPEC-003 AC-11
    test('handles ExactAlarmPermissionException cleanly and validates reRemindIntervalMinutes', () async {
      await medRepo.createMedicine(
        MedicineDraft(
          name: 'Med',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 8, minute: 0, quantity: 1.0)],
      );

      gateway.throwExactAlarmPermissionOnSchedule = true;
      final ok = await coordinator.resyncNextAlarm(now: DateTime(2026, 6, 1, 7, 0));
      expect(ok, isFalse);

      final current = await settingsRepo.getSettings();
      await expectLater(
        settingsRepo.updateSettings(current.copyWith(reRemindIntervalMinutes: 0)),
        throwsA(isA<DomainValidationException>().having((e) => e.field, 'field', 'reRemindIntervalMinutes')),
      );
      await expectLater(
        settingsRepo.updateSettings(current.copyWith(reRemindIntervalMinutes: 1441)),
        throwsA(isA<DomainValidationException>().having((e) => e.field, 'field', 'reRemindIntervalMinutes')),
      );
    });

    // Covers: SPEC-003 AC-12
    test('handleActionDismiss re-arms repeatedly after reRemindIntervalMinutes until acted upon', () async {
      final m1 = await medRepo.createMedicine(
        MedicineDraft(
          name: 'Policol',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 19, minute: 30, quantity: 1.0)],
      );

      final dueAt = DateTime(2026, 6, 1, 19, 30);
      final targets = [DoseRef(medicineId: m1, scheduledAt: dueAt)];

      // First dismiss at 19:31 -> default 15 min -> 19:46
      await coordinator.handleActionDismiss(
        targets,
        notificationId: 101,
        now: DateTime(2026, 6, 1, 19, 31),
      );
      expect(gateway.cancelledNotificationIds, contains(101));
      expect(gateway.scheduledAlarms.last.dueAt.toLocal(), equals(DateTime(2026, 6, 1, 19, 46)));

      // Second dismiss at 19:47 -> +15 min -> 20:02
      await coordinator.handleActionDismiss(
        targets,
        notificationId: 102,
        now: DateTime(2026, 6, 1, 19, 47),
      );
      expect(gateway.scheduledAlarms.last.dueAt.toLocal(), equals(DateTime(2026, 6, 1, 20, 2)));

      // Change reRemindIntervalMinutes to 20 -> next dismiss at 20:03 arms for 20:23
      final s = await settingsRepo.getSettings();
      await settingsRepo.updateSettings(s.copyWith(reRemindIntervalMinutes: 20));
      await coordinator.handleActionDismiss(
        targets,
        notificationId: 103,
        now: DateTime(2026, 6, 1, 20, 3),
      );
      expect(gateway.scheduledAlarms.last.dueAt.toLocal(), equals(DateTime(2026, 6, 1, 20, 23)));
    });

    test('resyncNextAlarm embeds notification metadata and alreadyNotified avoids duplicate post', () async {
      final m1 = await medRepo.createMedicine(
        MedicineDraft(
          name: 'Aspirin',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 19, minute: 30, quantity: 1.0)],
      );

      await coordinator.resyncNextAlarm(now: DateTime(2026, 6, 1, 18, 0));
      final scheduled = gateway.scheduledAlarms.last;
      expect(scheduled.title, equals('Taricordi'));
      expect(scheduled.body, equals('Aspirin (1 pill(s))'));
      expect(scheduled.reminderMode, equals('lockscreenPopup'));
      expect(scheduled.reRemindIntervalMinutes, equals(15));

      final events = <ActiveReminderEvent>[];
      final sub = coordinator.activeReminderStream.listen(events.add);

      await coordinator.handleAlarmTriggered(
        scheduled,
        now: DateTime(2026, 6, 1, 19, 30),
        alreadyNotified: true,
      );

      // Notification was already posted natively by TaricordiAlarmReceiver
      expect(gateway.shownLockscreenAlarms, isEmpty);
      expect(gateway.shownStandardNotifications, isEmpty);

      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(events.length, equals(1));
      expect(events.single.items.single.dose.medicine.id, equals(m1));
      // Unanswered alarm auto-arms re-remind (15m)
      expect(gateway.scheduledAlarms.last.dueAt.toLocal(), equals(DateTime(2026, 6, 1, 19, 45)));
      await sub.cancel();
    });

    test('handlePlatformNotificationAction routes confirm action and resyncs', () async {
      final m1 = await medRepo.createMedicine(
        MedicineDraft(
          name: 'Aspirin',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 19, minute: 30, quantity: 1.0)],
      );

      final dueAt = DateTime(2026, 6, 1, 19, 30);
      final payload = AlarmPayload.forGroup(
        dueAt: dueAt,
        doses: [DoseRef(medicineId: m1, scheduledAt: dueAt)],
      );

      await coordinator.handlePlatformNotificationAction(
        'it.radeox.taricordi.ACTION_CONFIRM',
        payload.notificationId,
        payload,
        now: DateTime(2026, 6, 1, 19, 31),
      );

      expect(gateway.cancelledNotificationIds, contains(payload.notificationId));
      final logs = await logRepo.getLogsForMedicine(m1);
      expect(logs.single.status, equals(DoseStatus.taken));
      expect(gateway.scheduledAlarms.last.dueAt.toLocal(), equals(DateTime(2026, 6, 2, 19, 30)));
    });
  });
}
