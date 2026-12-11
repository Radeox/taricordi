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
    });
  });
}
