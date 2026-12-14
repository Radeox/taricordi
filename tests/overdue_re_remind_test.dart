import 'dart:io';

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

  group('SPEC-005 Automatic Overdue & Unanswered Re-Remind', () {
    // Covers: SPEC-005 AC-8
    test('overdue dose from earlier today and unanswered alarm auto-arm reRemindIntervalMinutes',
        () async {
      final s = await settingsRepo.getSettings();
      await settingsRepo.updateSettings(s.copyWith(reRemindIntervalMinutes: 1));

      final medId = await medRepo.createMedicine(
        MedicineDraft(
          name: 'Morning Med',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 8, minute: 0, quantity: 1.0)],
      );

      // Overdue since 08:00 today, now is 14:53 -> should arm for 14:54
      await coordinator.resyncNextAlarm(now: DateTime(2026, 6, 1, 14, 53));
      expect(gateway.scheduledAlarms.last.dueAt.toLocal(), equals(DateTime(2026, 6, 1, 14, 54)));
      expect(gateway.scheduledAlarms.last.doses.single.medicineId, equals(medId));

      // Unanswered alarm at 14:54 -> still re-arms for 14:55
      await coordinator.handleAlarmTriggered(
        gateway.scheduledAlarms.last,
        now: DateTime(2026, 6, 1, 14, 54),
      );
      expect(gateway.scheduledAlarms.last.dueAt.toLocal(), equals(DateTime(2026, 6, 1, 14, 55)));

      // Confirming the overdue dose clears re-remind and schedules tomorrow 08:00
      await coordinator.handleActionConfirm(
        [DoseRef(medicineId: medId, scheduledAt: DateTime(2026, 6, 1, 8, 0))],
        now: DateTime(2026, 6, 1, 14, 55),
      );
      expect(gateway.scheduledAlarms.last.dueAt.toLocal(), equals(DateTime(2026, 6, 2, 8, 0)));
    });

    // Covers: SPEC-005 AC-9
    test('yesterday overdue doses are ignored and earlier upcoming dose takes precedence', () async {
      final s = await settingsRepo.getSettings();
      await settingsRepo.updateSettings(s.copyWith(reRemindIntervalMinutes: 30));

      // Medicine that was due yesterday (June 1 at 08:00) and next due June 3 (every 2 days)
      await medRepo.createMedicine(
        MedicineDraft(
          name: 'EveryTwoDays',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.everyXDays,
          intervalDays: 2,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 8, minute: 0, quantity: 1.0)],
      );

      // On June 2 at 14:53, June 1 08:00 is from YESTERDAY -> must NOT re-remind
      final overdueOnJune2 = await engine.getOverdueDosesForDay(now: DateTime(2026, 6, 2, 14, 53));
      expect(overdueOnJune2, isEmpty);

      await coordinator.resyncNextAlarm(now: DateTime(2026, 6, 2, 14, 53));
      expect(gateway.scheduledAlarms.last.dueAt.toLocal(), equals(DateTime(2026, 6, 3, 8, 0)));

      // Add a daily medicine with an overdue dose at 08:00 today AND an upcoming dose at 15:03 (+10m)
      final dailyMedId = await medRepo.createMedicine(
        MedicineDraft(
          name: 'TwiceDaily',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 2, 0, 0),
        ),
        const [
          DoseSlotDraft(hour: 8, minute: 0, quantity: 1.0),
          DoseSlotDraft(hour: 15, minute: 3, quantity: 1.0),
        ],
      );

      // Re-remind would be 14:53 + 30m = 15:23, which is AFTER upcoming 15:03 -> 15:03 wins
      // Per SPEC-006 REQ-3 (superseding SPEC-005 REQ-7), same-day overdue 08:00 is merged with 15:03
      await coordinator.resyncNextAlarm(now: DateTime(2026, 6, 2, 14, 53));
      expect(gateway.scheduledAlarms.last.dueAt.toLocal(), equals(DateTime(2026, 6, 2, 15, 3)));
      expect(gateway.scheduledAlarms.last.doses.length, equals(2));
      expect(
        gateway.scheduledAlarms.last.doses.every((d) => d.medicineId == dailyMedId),
        isTrue,
      );
    });

    // Covers: SPEC-005 AC-8 (native fallback re-remind on unanswered alarm)
    test('TaricordiAlarmReceiver arms fallback re-remind when alarm fires in background', () {
      final receiver = File(
        'android/app/src/main/kotlin/it/radeox/taricordi/TaricordiAlarmReceiver.kt',
      ).readAsStringSync();

      // Count occurrences of scheduleFallbackReRemindIfNeeded: must appear in ACTION_ALARM_TRIGGERED and ACTION_DISMISS
      final matches = 'scheduleFallbackReRemindIfNeeded'.allMatches(receiver).length;
      expect(matches, greaterThanOrEqualTo(2));
      expect(receiver, contains('handleResolvedActionInBackground'));
      expect(receiver, contains('handleDelayActionInBackground'));
    });

    test('skipping 19:00 schedules 19:30 with upcoming queue and 19:30 re-reminds when unanswered',
        () async {
      final s = await settingsRepo.getSettings();
      await settingsRepo.updateSettings(
        s.copyWith(reRemindIntervalMinutes: 15, defaultDelayMinutes: 30),
      );

      final med1900 = await medRepo.createMedicine(
        MedicineDraft(
          name: 'EveningEarly',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 19, minute: 0, quantity: 1.0)],
      );
      final med1930 = await medRepo.createMedicine(
        MedicineDraft(
          name: 'EveningMain',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 19, minute: 30, quantity: 2.0)],
      );

      // Before 19:00: primary alarm is 19:00, upcoming queue starts with 19:30 and carries metadata
      await coordinator.resyncNextAlarm(now: DateTime(2026, 6, 1, 18, 0));
      final armed1900 = gateway.scheduledAlarms.last;
      final upcomingBefore1900 = gateway.scheduledUpcomingAlarms.last;
      expect(armed1900.dueAt.toLocal(), equals(DateTime(2026, 6, 1, 19, 0)));
      expect(armed1900.defaultDelayMinutes, equals(30));
      expect(armed1900.doses.single.label, equals('EveningEarly (1 pill(s))'));
      expect(upcomingBefore1900, isNotEmpty);
      expect(upcomingBefore1900.first.dueAt.toLocal(), equals(DateTime(2026, 6, 1, 19, 30)));
      expect(upcomingBefore1900.first.doses.single.medicineId, equals(med1930));
      expect(upcomingBefore1900.first.doses.single.label, equals('EveningMain (2 pill(s))'));

      // Skip 19:00 at 19:01 -> arms 19:30 immediately
      await coordinator.handleActionSkip(
        [DoseRef(medicineId: med1900, scheduledAt: DateTime(2026, 6, 1, 19, 0))],
        notificationId: armed1900.notificationId,
        now: DateTime(2026, 6, 1, 19, 1),
      );
      final armed1930 = gateway.scheduledAlarms.last;
      expect(armed1930.dueAt.toLocal(), equals(DateTime(2026, 6, 1, 19, 30)));
      expect(armed1930.doses.single.medicineId, equals(med1930));

      // 19:30 fires unanswered -> re-arms for 19:45
      await coordinator.handleAlarmTriggered(
        armed1930,
        now: DateTime(2026, 6, 1, 19, 30),
      );
      expect(gateway.scheduledAlarms.last.dueAt.toLocal(), equals(DateTime(2026, 6, 1, 19, 45)));
      expect(gateway.scheduledAlarms.last.doses.single.medicineId, equals(med1930));
    });

    test('resyncNextAlarm keeps nextGroup in upcomingAlarms when re-remind fires earlier', () async {
      final s = await settingsRepo.getSettings();
      await settingsRepo.updateSettings(s.copyWith(reRemindIntervalMinutes: 15));

      await medRepo.createMedicine(
        MedicineDraft(
          name: 'Med1900',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 19, minute: 0, quantity: 1.0)],
      );
      final med1930 = await medRepo.createMedicine(
        MedicineDraft(
          name: 'Med1930',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 19, minute: 30, quantity: 1.0)],
      );

      // At 19:00, Med1900 is overdue -> re-remind armed for 19:15, and 19:30 MUST be first in upcomingAlarms
      await coordinator.resyncNextAlarm(now: DateTime(2026, 6, 1, 19, 0));
      expect(gateway.scheduledAlarms.last.dueAt.toLocal(), equals(DateTime(2026, 6, 1, 19, 15)));
      expect(gateway.scheduledUpcomingAlarms.last.first.dueAt.toLocal(), equals(DateTime(2026, 6, 1, 19, 30)));
      expect(gateway.scheduledUpcomingAlarms.last.first.doses.single.medicineId, equals(med1930));
    });

    test('delayed dose with sub-minute seconds in current minute is never scheduled in the past',
        () async {
      final medId = await medRepo.createMedicine(
        MedicineDraft(
          name: 'TimedMed',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 18, minute: 50, quantity: 1.0)],
      );

      // Delayed at 18:50:45 by 10m -> effectiveDueAt = 19:00:45
      await actions.delayDose(
        medId,
        DateTime(2026, 6, 1, 18, 50),
        delay: const Duration(minutes: 10),
        now: DateTime(2026, 6, 1, 18, 50, 45),
      );

      // Resync at 19:00:20 -> must NOT truncate to 19:00:00 (past); must schedule 19:00:45
      final now = DateTime(2026, 6, 1, 19, 0, 20);
      await coordinator.resyncNextAlarm(now: now);
      final scheduledDue = gateway.scheduledAlarms.last.dueAt.toLocal();
      expect(scheduledDue.isAfter(now), isTrue);
      expect(scheduledDue, equals(DateTime(2026, 6, 1, 19, 0, 45)));
    });

    test('getNextPendingDoseGroup includes both delayed and regular doses of same medicine at same minute',
        () async {
      final medId = await medRepo.createMedicine(
        MedicineDraft(
          name: 'DualSlotMed',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [
          DoseSlotDraft(hour: 19, minute: 0, quantity: 1.0),
          DoseSlotDraft(hour: 19, minute: 30, quantity: 1.0),
        ],
      );

      // Delay 19:00 slot by 30m -> lands on 19:30 alongside regular 19:30 slot
      await actions.delayDose(
        medId,
        DateTime(2026, 6, 1, 19, 0),
        delay: const Duration(minutes: 30),
        now: DateTime(2026, 6, 1, 19, 0),
      );

      final group = await engine.getNextPendingDoseGroup(after: DateTime(2026, 6, 1, 19, 5));
      expect(group, isNotNull);
      expect(group!.dueAt, equals(DateTime(2026, 6, 1, 19, 30)));
      expect(group.doses.length, equals(2));
    });
  });
}
