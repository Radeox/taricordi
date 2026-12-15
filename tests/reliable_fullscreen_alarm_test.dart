import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taricordi/data/database/app_database.dart';
import 'package:taricordi/data/repositories/dose_log_repository.dart';
import 'package:taricordi/data/repositories/medicine_repository.dart';
import 'package:taricordi/data/repositories/settings_repository.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/models.dart';
import 'package:taricordi/services/alarm_platform_gateway.dart';
import 'package:taricordi/services/dose_action_service.dart';
import 'package:taricordi/services/reminder_coordinator.dart';
import 'package:taricordi/services/schedule_engine.dart';
import 'package:taricordi/services/stock_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SPEC-008 AC-5: Reliable fullscreen popup & native reminderMode sync', () {
    // Covers: SPEC-008 AC-5
    test('AndroidManifest declares showWhenLocked and turnScreenOn without SYSTEM_ALERT_WINDOW', () {
      final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();

      expect(manifest, contains('android:showWhenLocked="true"'));
      expect(manifest, contains('android:turnScreenOn="true"'));
      expect(
        manifest,
        isNot(contains('SYSTEM_ALERT_WINDOW')),
        reason: 'Must not request restricted SYSTEM_ALERT_WINDOW permission',
      );
    });

    // Covers: SPEC-008 AC-5
    test('AlarmHelper, TaricordiAlarmReceiver and MainActivity implement reliable fullscreen launch and reminderMode sync', () {
      final alarmHelper = File(
        'android/app/src/main/kotlin/it/radeox/taricordi/AlarmHelper.kt',
      ).readAsStringSync();
      final receiver = File(
        'android/app/src/main/kotlin/it/radeox/taricordi/TaricordiAlarmReceiver.kt',
      ).readAsStringSync();
      final mainActivity = File(
        'android/app/src/main/kotlin/it/radeox/taricordi/MainActivity.kt',
      ).readAsStringSync();

      expect(alarmHelper, contains('KEY_REMINDER_MODE'));
      expect(alarmHelper, contains('fun saveReminderMode('));
      expect(alarmHelper, contains('fun loadReminderMode('));
      expect(alarmHelper, contains('fun resolveEffectiveReminderMode('));
      expect(alarmHelper, contains('Intent.FLAG_ACTIVITY_CLEAR_TOP'));
      expect(alarmHelper, contains('Intent.FLAG_ACTIVITY_REORDER_TO_FRONT'));
      expect(alarmHelper, contains('.setOngoing(true)'));
      expect(alarmHelper, contains('attemptDirectLaunch: Boolean'));
      expect(alarmHelper, contains('context.startActivity(fullScreenIntent)'));

      expect(
        receiver,
        contains('attemptDirectLaunch = true'),
        reason: 'Background alarm trigger must attempt direct fullscreen launch when in lockscreenPopup mode',
      );
      expect(
        mainActivity,
        contains('"setReminderMode"'),
        reason: 'MainActivity must expose setReminderMode on alarm MethodChannel',
      );
    });

    // Covers: SPEC-008 AC-5
    test('ReminderCoordinator.resyncNextAlarm and AndroidAlarmPlatformGateway sync setReminderMode', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final medRepo = MedicineRepository(db);
      final logRepo = DoseLogRepository(db);
      final settingsRepo = SettingsRepository(db);
      final scheduleEngine = ScheduleEngine(medRepo, logRepo);
      final doseActions = DoseActionService(db, medRepo, logRepo, settingsRepo);
      final stockService = StockService(db, medRepo, scheduleEngine);
      final fakeGateway = FakeAlarmPlatformGateway();
      final coordinator = ReminderCoordinator(
        gateway: fakeGateway,
        scheduleEngine: scheduleEngine,
        doseActionService: doseActions,
        settingsRepository: settingsRepo,
        medicineRepository: medRepo,
        stockService: stockService,
      );
      addTearDown(coordinator.dispose);

      await settingsRepo.updateSettings(
        const AppSettings(reminderMode: ReminderMode.notification),
      );
      await coordinator.resyncNextAlarm(now: DateTime(2026, 6, 1, 9, 0));
      expect(fakeGateway.syncedReminderModes, [ReminderMode.notification]);

      await settingsRepo.updateSettings(
        const AppSettings(reminderMode: ReminderMode.lockscreenPopup),
      );
      await coordinator.resyncNextAlarm(now: DateTime(2026, 6, 1, 9, 0));
      expect(
        fakeGateway.syncedReminderModes,
        [ReminderMode.notification, ReminderMode.lockscreenPopup],
      );

      // Verify AndroidAlarmPlatformGateway MethodChannel contract
      final calls = <MethodCall>[];
      const channel = MethodChannel(AndroidAlarmPlatformGateway.channelName);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });

      final androidGateway = AndroidAlarmPlatformGateway(channel: channel);
      await androidGateway.setReminderMode(ReminderMode.notification);
      await androidGateway.setReminderMode(ReminderMode.lockscreenPopup);

      expect(calls.length, 2);
      expect(calls[0].method, 'setReminderMode');
      expect(calls[0].arguments, {'reminderMode': 'notification'});
      expect(calls[1].method, 'setReminderMode');
      expect(calls[1].arguments, {'reminderMode': 'lockscreenPopup'});
    });
  });

  group('SPEC-008 AC-6: Strict notification mode enforcement & fallback contract', () {
    // Covers: SPEC-008 AC-6
    test('AlarmHelper prefers persisted reminderMode and never launches fullscreen in notification mode', () {
      final alarmHelper = File(
        'android/app/src/main/kotlin/it/radeox/taricordi/AlarmHelper.kt',
      ).readAsStringSync();

      // Verify showNotificationFromPayload resolves effective mode via persisted setting
      final showFromPayloadStart = alarmHelper.indexOf('fun showNotificationFromPayload(');
      final showLockscreenStart = alarmHelper.indexOf('fun showLockscreenAlarmNotification(');
      expect(showFromPayloadStart, greaterThan(-1));
      expect(showLockscreenStart, greaterThan(showFromPayloadStart));

      final showFromPayloadBody = alarmHelper.substring(showFromPayloadStart, showLockscreenStart);
      expect(showFromPayloadBody, contains('resolveEffectiveReminderMode('));
      expect(showFromPayloadBody, contains('loadReminderMode(context)'));
      expect(showFromPayloadBody, contains('== "notification"'));
      expect(showFromPayloadBody, contains('showStandardReminderNotification('));

      // Verify showStandardReminderNotification has no fullScreenIntent and no startActivity
      final showStandardStart = alarmHelper.indexOf('fun showStandardReminderNotification(');
      final replaceActiveStart = alarmHelper.indexOf('fun replaceActiveNotificationId(');
      expect(showStandardStart, greaterThan(-1));
      expect(replaceActiveStart, greaterThan(showStandardStart));
      final showStandardBody = alarmHelper.substring(showStandardStart, replaceActiveStart);
      expect(showStandardBody, isNot(contains('setFullScreenIntent')));
      expect(showStandardBody, isNot(contains('startActivity')));
    });
  });
}
