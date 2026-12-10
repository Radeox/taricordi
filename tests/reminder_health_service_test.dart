import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taricordi/data/database/app_database.dart';
import 'package:taricordi/data/repositories/settings_repository.dart';
import 'package:taricordi/domain/alarm_models.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/models.dart';
import 'package:taricordi/services/alarm_platform_gateway.dart';
import 'package:taricordi/services/reminder_health_service.dart';

void main() {
  late AppDatabase db;
  late SettingsRepository settingsRepo;
  late FakeAlarmPlatformGateway gateway;
  late ReminderHealthService healthService;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    settingsRepo = SettingsRepository(db);
    gateway = FakeAlarmPlatformGateway();
    healthService = ReminderHealthService(gateway, settingsRepo);
  });

  tearDown(() async {
    await db.close();
  });

  group('SPEC-003 ReminderHealthService', () {
    // Covers: SPEC-003 AC-10
    test('evaluates fullScreenIntent conditionally based on ReminderMode', () async {
      gateway.permissionSnapshot = const PlatformPermissionSnapshot(
        notificationsGranted: true,
        exactAlarmsGranted: true,
        fullScreenIntentGranted: false,
        batteryOptimizationIgnored: false,
      );

      // Default is lockscreenPopup -> 4 checks, 2 resolved
      final lockscreenHealth = await healthService.checkHealth();
      expect(lockscreenHealth.resolvedCount, equals(2));
      expect(lockscreenHealth.totalChecks, equals(4));
      expect(lockscreenHealth.isFullyReady, isFalse);
      expect(
        lockscreenHealth.missingRequirements,
        equals({ReminderPermission.fullScreenIntent, ReminderPermission.batteryOptimization}),
      );

      // Switch to standard notification -> 3 checks, fullScreenIntent excluded
      await settingsRepo.updateSettings(
        const AppSettings(reminderMode: ReminderMode.notification),
      );
      final notifHealth = await healthService.checkHealth();
      expect(notifHealth.resolvedCount, equals(2));
      expect(notifHealth.totalChecks, equals(3));
      expect(notifHealth.isFullyReady, isFalse);
      expect(
        notifHealth.missingRequirements,
        equals({ReminderPermission.batteryOptimization}),
      );
    });
  });
}
