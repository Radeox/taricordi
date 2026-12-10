import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taricordi/data/database/app_database.dart';
import 'package:taricordi/domain/alarm_models.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/providers/app_providers.dart';
import 'package:taricordi/services/alarm_platform_gateway.dart';
import 'package:taricordi/ui/app.dart';

void main() {
  group('SPEC-004 SettingsScreen & Health Banner', () {
    // Covers: SPEC-004 AC-8
    testWidgets('updates reminder mode, delay, re-remind interval, and surfaces missing permissions',
        (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      final gateway = FakeAlarmPlatformGateway()
        ..permissionSnapshot = const PlatformPermissionSnapshot(
          notificationsGranted: true,
          exactAlarmsGranted: false,
          fullScreenIntentGranted: true,
          batteryOptimizationIgnored: false,
        );
      addTearDown(db.close);

      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          alarmPlatformGatewayProvider.overrideWithValue(gateway),
          clockProvider.overrideWithValue(() => DateTime(2026, 6, 1, 10, 0)),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TaricordiApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Medicines tab shows health warning banner
      await tester.tap(find.byKey(const Key('nav_tab_medicines')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('health_warning_banner')), findsOneWidget);

      // Tap banner -> navigates to Settings
      await tester.tap(find.byKey(const Key('health_warning_banner')));
      await tester.pumpAndSettle();

      // Switch to Standard Notification mode
      await tester.tap(find.byKey(const Key('reminder_mode_notification')));
      await tester.pumpAndSettle();

      // Update defaultDelayMinutes to 20
      await tester.enterText(find.byKey(const Key('default_delay_input')), '20');
      await tester.tap(find.byKey(const Key('save_timing_button')));
      await tester.pumpAndSettle();

      // Update reRemindIntervalMinutes to 10
      await tester.enterText(find.byKey(const Key('re_remind_input')), '10');
      await tester.tap(find.byKey(const Key('save_timing_button')));
      await tester.pumpAndSettle();

      final saved = await container.read(settingsRepositoryProvider).getSettings();
      expect(saved.reminderMode, equals(ReminderMode.notification));
      expect(saved.defaultDelayMinutes, equals(20));
      expect(saved.reRemindIntervalMinutes, equals(10));

      // Tap missing permission action button -> invokes gateway.openPermissionSettings
      final permButton = find.byKey(const Key('permission_fix_exactAlarms'));
      await tester.ensureVisible(permButton);
      await tester.tap(permButton);
      await tester.pumpAndSettle();

      expect(gateway.openedPermissionSettings, contains(ReminderPermission.exactAlarms));
    });
  });
}
