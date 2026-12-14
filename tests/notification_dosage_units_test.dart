import 'dart:convert';
import 'dart:ui';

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
import 'package:taricordi/domain/models.dart';
import 'package:taricordi/domain/schedule_models.dart';
import 'package:taricordi/services/alarm_platform_gateway.dart';
import 'package:taricordi/services/dose_action_service.dart';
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

  group('SPEC-007 Notification Dosage Units', () {
    // Covers: SPEC-007 AC-1
    test('formats whole, fractional, and trimmed custom units in AlarmPayload body and DoseRef labels',
        () async {
      expect(formatExactQuantity(1.0), equals('1'));
      expect(formatExactQuantity(3.0), equals('3'));
      expect(formatExactQuantity(0.5), equals('0.5'));
      expect(formatExactQuantity(0.25), equals('0.25'));
      expect(formatExactQuantity(2.5), equals('2.5'));
      expect(formatExactQuantity(0.125), equals('0.125'));

      final currentSettings = await settingsRepo.getSettings();
      await settingsRepo.updateSettings(
        currentSettings.copyWith(localePreference: LocalePreference.en),
      );

      await medRepo.createMedicine(
        MedicineDraft(
          name: 'Ampoule',
          unit: MeasurementUnit.custom,
          customUnitLabel: '  vials  ',
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 8, minute: 0, quantity: 3.0)],
      );
      await medRepo.createMedicine(
        MedicineDraft(
          name: 'Aspirin',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 8, minute: 0, quantity: 1.0)],
      );
      await medRepo.createMedicine(
        MedicineDraft(
          name: 'MedB',
          unit: MeasurementUnit.mg,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 8, minute: 0, quantity: 0.25)],
      );
      await medRepo.createMedicine(
        MedicineDraft(
          name: 'Syrup',
          unit: MeasurementUnit.ml,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 8, minute: 0, quantity: 2.5)],
      );

      await coordinator.resyncNextAlarm(now: DateTime(2026, 6, 1, 7, 0));

      expect(gateway.scheduledAlarms, isNotEmpty);
      final payload = gateway.scheduledAlarms.last;
      expect(
        payload.doses.map((d) => d.label).toList(),
        equals([
          'Ampoule (3 vials)',
          'Aspirin (1 pill(s))',
          'MedB (0.25 mg)',
          'Syrup (2.5 ml)',
        ]),
      );
      expect(
        payload.body,
        equals('Ampoule (3 vials), Aspirin (1 pill(s)), MedB (0.25 mg), Syrup (2.5 ml)'),
      );
    });

    // Covers: SPEC-007 AC-2
    test('uses Italian units when LocalePreference.it is active and serializes units over MethodChannel',
        () async {
      final currentSettings = await settingsRepo.getSettings();
      await settingsRepo.updateSettings(
        currentSettings.copyWith(
          localePreference: LocalePreference.it,
          reminderMode: ReminderMode.notification,
        ),
      );

      await medRepo.createMedicine(
        MedicineDraft(
          name: 'Aspirina',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 9, minute: 0, quantity: 1.0)],
      );
      await medRepo.createMedicine(
        MedicineDraft(
          name: 'Gocce',
          unit: MeasurementUnit.drops,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 9, minute: 0, quantity: 0.125)],
      );

      await coordinator.resyncNextAlarm(now: DateTime(2026, 6, 1, 8, 0));
      final scheduled = gateway.scheduledAlarms.last;

      expect(
        scheduled.doses.map((d) => d.label).toList(),
        equals(['Aspirina (1 pillola/e)', 'Gocce (0.125 goccia/e)']),
      );
      expect(scheduled.body, equals('Aspirina (1 pillola/e), Gocce (0.125 goccia/e)'));

      await coordinator.handleAlarmTriggered(
        scheduled,
        now: DateTime(2026, 6, 1, 9, 0),
      );
      expect(gateway.shownStandardNotifications.length, equals(1));
      final event = gateway.shownStandardNotifications.single;
      expect(
        event.notificationBody,
        equals('Aspirina (1 pillola/e), Gocce (0.125 goccia/e)'),
      );

      // Verify AndroidAlarmPlatformGateway serializes event with exact quantity + unit
      const channel = MethodChannel('it.radeox.taricordi/alarms_spec007_test');
      final capturedCalls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        capturedCalls.add(call);
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });

      final androidGateway = AndroidAlarmPlatformGateway(channel: channel);
      await androidGateway.showStandardNotification(event);

      // Also verify fallback when ActiveReminderEvent.notificationBody is null
      final eventWithoutBody = ActiveReminderEvent(
        notificationId: event.notificationId,
        dueAt: event.dueAt,
        items: event.items,
      );
      await androidGateway.showLockscreenAlarm(eventWithoutBody);

      expect(capturedCalls.length, equals(2));

      final stdArgs = Map<String, dynamic>.from(capturedCalls[0].arguments as Map);
      expect(stdArgs['body'], equals('Aspirina (1 pillola/e), Gocce (0.125 goccia/e)'));
      final stdPayload = AlarmPayload.fromJson(
        jsonDecode(stdArgs['payloadJson'] as String) as Map<String, dynamic>,
      );
      expect(stdPayload.doses.every((d) => d.label != null && d.label!.isNotEmpty), isTrue);

      final lockArgs = Map<String, dynamic>.from(capturedCalls[1].arguments as Map);
      expect(lockArgs['body'], isNot(contains('(1.0)')));
      expect(lockArgs['body'], equals('Aspirina (1 pill(s)), Gocce (0.125 drop(s))'));
      final lockPayload = AlarmPayload.fromJson(
        jsonDecode(lockArgs['payloadJson'] as String) as Map<String, dynamic>,
      );
      expect(
        lockPayload.doses.map((d) => d.label).toList(),
        equals(['Aspirina (1 pill(s))', 'Gocce (0.125 drop(s))']),
      );
    });

    // Covers: SPEC-007 AC-3
    test('falls back to localized Custom label when customUnitLabel is null or blank', () {
      final now = DateTime(2026, 6, 1, 8, 0);
      final medNull = Medicine(
        id: 1,
        name: 'RemedyA',
        icon: MedicineIcon.other,
        unit: MeasurementUnit.custom,
        customUnitLabel: null,
        recurrenceType: RecurrenceType.daily,
        startAt: now,
        isPaused: false,
        trackStock: false,
        createdAt: now,
        updatedAt: now,
      );
      final medBlank = Medicine(
        id: 2,
        name: 'RemedyB',
        icon: MedicineIcon.other,
        unit: MeasurementUnit.custom,
        customUnitLabel: '   ',
        recurrenceType: RecurrenceType.daily,
        startAt: now,
        isPaused: false,
        trackStock: false,
        createdAt: now,
        updatedAt: now,
      );

      final doseNull = ScheduledDose(
        medicine: medNull,
        scheduledAt: now,
        effectiveDueAt: now,
        expectedQuantity: 1.0,
        status: ScheduledDoseStatus.pending,
        isOverdue: false,
      );
      final doseBlank = ScheduledDose(
        medicine: medBlank,
        scheduledAt: now,
        effectiveDueAt: now,
        expectedQuantity: 2.5,
        status: ScheduledDoseStatus.pending,
        isOverdue: false,
      );

      final enL10n = resolveNotificationLocalizations(LocalePreference.en);
      final itL10n = resolveNotificationLocalizations(LocalePreference.it);
      final sysItL10n = resolveNotificationLocalizations(
        LocalePreference.system,
        systemLocale: const Locale('it', 'IT'),
      );
      final sysFrL10n = resolveNotificationLocalizations(
        LocalePreference.system,
        systemLocale: const Locale('fr', 'FR'),
      );

      expect(formatDoseNotificationLabel(doseNull, enL10n), equals('RemedyA (1 Custom)'));
      expect(formatDoseNotificationLabel(doseBlank, enL10n), equals('RemedyB (2.5 Custom)'));
      expect(formatDoseNotificationLabel(doseNull, itL10n), equals('RemedyA (1 Personalizzato)'));
      expect(formatDoseNotificationLabel(doseBlank, itL10n), equals('RemedyB (2.5 Personalizzato)'));
      expect(formatDoseNotificationLabel(doseNull, sysItL10n), equals('RemedyA (1 Personalizzato)'));
      expect(formatDoseNotificationLabel(doseNull, sysFrL10n), equals('RemedyA (1 Custom)'));
    });
  });
}
