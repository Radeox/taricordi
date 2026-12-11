import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taricordi/data/database/app_database.dart';
import 'package:taricordi/data/repositories/medicine_repository.dart';
import 'package:taricordi/domain/alarm_models.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/models.dart';
import 'package:taricordi/providers/app_providers.dart';
import 'package:taricordi/services/alarm_platform_gateway.dart';
import 'package:taricordi/ui/app.dart';
import 'package:taricordi/ui/screens/lockscreen_reminder_screen.dart';

void main() {
  group('SPEC-006 Single Active Fullscreen Popup & Notification Replacement', () {
    // Covers: SPEC-006 AC-1
    testWidgets(
      'new alarm replaces active LockscreenReminderScreen instead of stacking and cancels previous notification',
      (tester) async {
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(db.close);
        final gateway = FakeAlarmPlatformGateway();
        var currentNow = DateTime(2026, 6, 1, 8, 0);

        final medRepo = MedicineRepository(db);
        final medAId = await medRepo.createMedicine(
          MedicineDraft(
            name: 'FirstMed',
            unit: MeasurementUnit.pills,
            recurrenceType: RecurrenceType.daily,
            startAt: DateTime(2026, 6, 1, 0, 0),
          ),
          const [DoseSlotDraft(hour: 8, minute: 0, quantity: 1.0)],
        );
        final medBId = await medRepo.createMedicine(
          MedicineDraft(
            name: 'SecondMed',
            unit: MeasurementUnit.pills,
            recurrenceType: RecurrenceType.daily,
            startAt: DateTime(2026, 6, 1, 0, 0),
          ),
          const [DoseSlotDraft(hour: 9, minute: 0, quantity: 1.0)],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              alarmPlatformGatewayProvider.overrideWithValue(gateway),
              clockProvider.overrideWithValue(() => currentNow),
            ],
            child: const TaricordiApp(),
          ),
        );
        await tester.pumpAndSettle();

        final payload1 = AlarmPayload(
          notificationId: 1001,
          dueAt: DateTime(2026, 6, 1, 8, 0).toUtc(),
          doses: [DoseRef(medicineId: medAId, scheduledAt: DateTime(2026, 6, 1, 8, 0))],
        );
        await gateway.simulateAlarmTriggered(payload1, alreadyNotified: true);
        await tester.pumpAndSettle();

        expect(find.byType(LockscreenReminderScreen), findsOneWidget);
        expect(find.text('FirstMed'), findsOneWidget);

        // Second alarm arrives with a different notificationId while first popup is still open
        currentNow = DateTime(2026, 6, 1, 9, 0);
        final payload2 = AlarmPayload(
          notificationId: 1002,
          dueAt: DateTime(2026, 6, 1, 9, 0).toUtc(),
          doses: [DoseRef(medicineId: medBId, scheduledAt: DateTime(2026, 6, 1, 9, 0))],
        );
        await gateway.simulateAlarmTriggered(payload2, alreadyNotified: true);
        await tester.pumpAndSettle();

        // Exactly 1 LockscreenReminderScreen in the widget tree, showing the latest event
        expect(find.byType(LockscreenReminderScreen), findsOneWidget);
        expect(find.text('SecondMed'), findsOneWidget);
        expect(gateway.cancelledNotificationIds, contains(1001));

        // Dismissing once returns directly to HomeShell with 0 LockscreenReminderScreens remaining
        await tester.tap(find.byKey(const Key('lockscreen_dismiss_button')));
        await tester.pumpAndSettle();

        expect(find.byType(LockscreenReminderScreen), findsNothing);
        expect(find.byType(HomeShell), findsOneWidget);
      },
    );

    // Covers: SPEC-006 AC-2
    testWidgets(
      'identical duplicate ActiveReminderEvent is a no-op and does not cancel active notification',
      (tester) async {
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(db.close);
        final gateway = FakeAlarmPlatformGateway();
        final fixedNow = DateTime(2026, 6, 1, 8, 0);

        final medRepo = MedicineRepository(db);
        final medId = await medRepo.createMedicine(
          MedicineDraft(
            name: 'SteadyMed',
            unit: MeasurementUnit.pills,
            recurrenceType: RecurrenceType.daily,
            startAt: DateTime(2026, 6, 1, 0, 0),
          ),
          const [DoseSlotDraft(hour: 8, minute: 0, quantity: 1.0)],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              alarmPlatformGatewayProvider.overrideWithValue(gateway),
              clockProvider.overrideWithValue(() => fixedNow),
            ],
            child: const TaricordiApp(),
          ),
        );
        await tester.pumpAndSettle();

        final payload = AlarmPayload(
          notificationId: 2001,
          dueAt: DateTime(2026, 6, 1, 8, 0).toUtc(),
          doses: [DoseRef(medicineId: medId, scheduledAt: DateTime(2026, 6, 1, 8, 0))],
        );

        await gateway.simulateAlarmTriggered(payload, alreadyNotified: true);
        await tester.pumpAndSettle();
        expect(find.byType(LockscreenReminderScreen), findsOneWidget);
        expect(gateway.cancelledNotificationIds, isEmpty);

        // Emit identical event again
        await gateway.simulateAlarmTriggered(payload, alreadyNotified: true);
        await tester.pumpAndSettle();

        expect(find.byType(LockscreenReminderScreen), findsOneWidget);
        expect(gateway.cancelledNotificationIds, isEmpty);

        // Dismissing once returns cleanly to HomeShell
        await tester.tap(find.byKey(const Key('lockscreen_dismiss_button')));
        await tester.pumpAndSettle();
        expect(find.byType(LockscreenReminderScreen), findsNothing);
      },
    );

    // Covers: SPEC-006 AC-3
    test('Android AlarmHelper replaces previous active notification ID and clears on cancel', () {
      final helper = File(
        'android/app/src/main/kotlin/it/radeox/taricordi/AlarmHelper.kt',
      ).readAsStringSync();
      final mainActivity = File(
        'android/app/src/main/kotlin/it/radeox/taricordi/MainActivity.kt',
      ).readAsStringSync();
      final receiver = File(
        'android/app/src/main/kotlin/it/radeox/taricordi/TaricordiAlarmReceiver.kt',
      ).readAsStringSync();

      expect(helper, contains('KEY_ACTIVE_NOTIFICATION_ID'));
      expect(helper, contains('replaceActiveNotificationId('));
      expect(helper, contains('clearActiveNotificationIdIfMatches('));
      // Must be invoked in both lockscreen and standard notification paths
      expect('replaceActiveNotificationId('.allMatches(helper).length, greaterThanOrEqualTo(3));
      expect(mainActivity, contains('AlarmHelper.clearActiveNotificationIdIfMatches('));
      expect(receiver, contains('AlarmHelper.clearActiveNotificationIdIfMatches('));
    });
  });
}
