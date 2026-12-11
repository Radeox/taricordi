import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taricordi/data/database/app_database.dart';
import 'package:taricordi/data/repositories/medicine_repository.dart';
import 'package:taricordi/data/repositories/settings_repository.dart';
import 'package:taricordi/domain/alarm_models.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/models.dart';
import 'package:taricordi/domain/schedule_models.dart';
import 'package:taricordi/l10n/generated/app_localizations.dart';
import 'package:taricordi/providers/app_providers.dart';
import 'package:taricordi/services/alarm_platform_gateway.dart';
import 'package:taricordi/services/reminder_coordinator.dart';
import 'package:taricordi/ui/screens/lockscreen_reminder_screen.dart';

void main() {
  group('SPEC-005 Lockscreen Snooze Polish', () {
    // Covers: SPEC-005 AC-7
    test('ReminderCoordinator.snoozePresetsFor deduplicates base presets and sorts custom default',
        () {
      expect(
        ReminderCoordinator.snoozePresetsFor(30),
        equals(const [
          Duration(minutes: 10),
          Duration(minutes: 30),
          Duration(minutes: 60),
        ]),
      );
      expect(
        ReminderCoordinator.snoozePresetsFor(10),
        equals(const [
          Duration(minutes: 10),
          Duration(minutes: 30),
          Duration(minutes: 60),
        ]),
      );
      expect(
        ReminderCoordinator.snoozePresetsFor(15),
        equals(const [
          Duration(minutes: 10),
          Duration(minutes: 15),
          Duration(minutes: 30),
          Duration(minutes: 60),
        ]),
      );
    });

    // Covers: SPEC-005 AC-7
    testWidgets(
        'LockscreenReminderScreen shows Snooze title without duplicate top button and adapts to custom delay',
        (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final gateway = FakeAlarmPlatformGateway();
      final medRepo = MedicineRepository(db);
      final settingsRepo = SettingsRepository(db);

      final dueAt = DateTime(2026, 6, 1, 19, 30);
      final medId = await medRepo.createMedicine(
        MedicineDraft(
          name: 'Aspirin',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 19, minute: 30, quantity: 1.0)],
      );
      final medWithSlots = (await medRepo.getMedicineById(medId))!;

      final event = ActiveReminderEvent(
        notificationId: 42,
        dueAt: dueAt,
        items: [
          ActiveReminderItem(
            dose: ScheduledDose(
              medicine: medWithSlots.medicine,
              slot: medWithSlots.slots.single,
              scheduledAt: dueAt,
              effectiveDueAt: dueAt,
              expectedQuantity: 1.0,
              status: ScheduledDoseStatus.pending,
              log: null,
              isOverdue: false,
            ),
            stockStatus: const StockStatus(
              isTracked: false,
              isLowStock: false,
            ),
          ),
        ],
      );

      // Default delay = 30m -> no lockscreen_delay_default, title shown, 3 chips (10m, 30m, 60m)
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            alarmPlatformGatewayProvider.overrideWithValue(gateway),
            clockProvider.overrideWithValue(() => DateTime(2026, 6, 1, 19, 30)),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: LockscreenReminderScreen(event: event),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('lockscreen_delay_default')), findsNothing);
      expect(find.byKey(const Key('lockscreen_snooze_title')), findsOneWidget);
      expect(find.byKey(const Key('lockscreen_delay_10m')), findsOneWidget);
      expect(find.byKey(const Key('lockscreen_delay_30m')), findsOneWidget);
      expect(find.byKey(const Key('lockscreen_delay_60m')), findsOneWidget);
      expect(find.byKey(const Key('lockscreen_delay_15m')), findsNothing);

      // Change default delay to 15m -> 4 sorted chips (10m, 15m, 30m, 60m)
      final current = await settingsRepo.getSettings();
      await settingsRepo.updateSettings(current.copyWith(defaultDelayMinutes: 15));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('lockscreen_delay_15m')), findsOneWidget);
      await tester.tap(find.byKey(const Key('lockscreen_delay_15m')));
      await tester.pumpAndSettle();

      expect(gateway.scheduledAlarms.last.dueAt.toLocal(), equals(DateTime(2026, 6, 1, 19, 45)));
    });
  });
}
