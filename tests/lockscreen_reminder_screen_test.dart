import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taricordi/data/database/app_database.dart';
import 'package:taricordi/domain/alarm_models.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/models.dart';
import 'package:taricordi/providers/app_providers.dart';
import 'package:taricordi/services/alarm_platform_gateway.dart';
import 'package:taricordi/ui/app.dart';
import 'package:taricordi/ui/screens/lockscreen_reminder_screen.dart';

void main() {
  group('SPEC-004 LockscreenReminderScreen', () {
    // Covers: SPEC-004 AC-9
    testWidgets('displays simultaneous medicines and handles Confirm, Delay (10m), and Dismiss (X)',
        (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      final gateway = FakeAlarmPlatformGateway();
      addTearDown(db.close);

      final dueAt = DateTime(2026, 6, 1, 19, 30);

      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          alarmPlatformGatewayProvider.overrideWithValue(gateway),
          clockProvider.overrideWithValue(() => DateTime(2026, 6, 1, 19, 31)),
        ],
      );
      addTearDown(container.dispose);

      final m1 = await container.read(medicineRepositoryProvider).createMedicine(
        MedicineDraft(
          name: 'Atenololo',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
          trackStock: true,
          stockQuantity: 2.0,
          lowStockThreshold: 5.0,
        ),
        const [DoseSlotDraft(hour: 19, minute: 30, quantity: 1.0)],
      );
      final m2 = await container.read(medicineRepositoryProvider).createMedicine(
        MedicineDraft(
          name: 'Gastrotaxil',
          unit: MeasurementUnit.ml,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 19, minute: 30, quantity: 5.0)],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TaricordiApp(),
        ),
      );
      await tester.pumpAndSettle();

      final payload = AlarmPayload.forGroup(
        dueAt: dueAt,
        doses: [
          DoseRef(medicineId: m1, scheduledAt: dueAt),
          DoseRef(medicineId: m2, scheduledAt: dueAt),
        ],
      );

      // 1) Trigger -> Dismiss (X) -> re-arms after reRemindIntervalMinutes (15m)
      await container.read(reminderCoordinatorProvider).handleAlarmTriggered(payload, now: dueAt);
      await tester.pumpAndSettle();

      expect(find.byType(LockscreenReminderScreen), findsOneWidget);
      expect(find.text('Atenololo'), findsOneWidget);
      expect(find.text('Gastrotaxil'), findsOneWidget);

      await tester.tap(find.byKey(const Key('lockscreen_dismiss_button')));
      await tester.pumpAndSettle();
      expect(find.byType(LockscreenReminderScreen), findsNothing);
      expect(gateway.scheduledAlarms.last.dueAt.toLocal(), equals(DateTime(2026, 6, 1, 19, 46)));

      // 2) Trigger again -> Delay 10m chip
      await container.read(reminderCoordinatorProvider).handleAlarmTriggered(payload, now: dueAt);
      await tester.pumpAndSettle();
      expect(find.byType(LockscreenReminderScreen), findsOneWidget);

      await tester.tap(find.byKey(const Key('lockscreen_delay_10m')));
      await tester.pumpAndSettle();
      expect(find.byType(LockscreenReminderScreen), findsNothing);
      expect(gateway.scheduledAlarms.last.dueAt.toLocal(), equals(DateTime(2026, 6, 1, 19, 41)));

      // 3) Trigger again -> Confirm all -> logged as taken & overlay closes
      await container.read(reminderCoordinatorProvider).handleAlarmTriggered(payload, now: dueAt);
      await tester.pumpAndSettle();
      expect(find.byType(LockscreenReminderScreen), findsOneWidget);

      await tester.tap(find.byKey(const Key('lockscreen_confirm_all')));
      await tester.pumpAndSettle();
      expect(find.byType(LockscreenReminderScreen), findsNothing);

      final logRepo = container.read(doseLogRepositoryProvider);
      expect((await logRepo.getLogForOccurrence(m1, dueAt))!.status, equals(DoseStatus.taken));
      expect((await logRepo.getLogForOccurrence(m2, dueAt))!.status, equals(DoseStatus.taken));
    });
  });
}
