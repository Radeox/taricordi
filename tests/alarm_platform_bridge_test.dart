import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taricordi/data/database/app_database.dart';
import 'package:taricordi/data/repositories/dose_log_repository.dart';
import 'package:taricordi/data/repositories/medicine_repository.dart';
import 'package:taricordi/domain/alarm_models.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/models.dart';
import 'package:taricordi/providers/app_providers.dart';
import 'package:taricordi/services/alarm_platform_gateway.dart';
import 'package:taricordi/ui/app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AndroidAlarmPlatformGateway MethodChannel bridge', () {
    const channel = MethodChannel(AndroidAlarmPlatformGateway.channelName);
    late AndroidAlarmPlatformGateway gateway;

    setUp(() {
      gateway = AndroidAlarmPlatformGateway(channel: channel);
    });

    tearDown(() {
      gateway.unbindHandlers();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test('bindHandlers drains cold-start pending actions and alarmEvent', () async {
      final dueAt = DateTime.utc(2026, 6, 1, 8, 0);
      final payload = AlarmPayload.forGroup(
        dueAt: dueAt,
        doses: [DoseRef(medicineId: 1, scheduledAt: dueAt)],
        title: 'Taricordi',
        body: 'Aspirin (1)',
        reminderMode: 'lockscreenPopup',
        reRemindIntervalMinutes: 15,
      );
      final payloadJson = jsonEncode(payload.toJson());

      var drainCalled = false;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'drainPendingEvents') {
          drainCalled = true;
          return <String, dynamic>{
            'actions': <Map<String, dynamic>>[
              {
                'action': 'it.radeox.taricordi.ACTION_SKIP',
                'notificationId': payload.notificationId,
                'payloadJson': payloadJson,
              },
            ],
            'alarmEvent': <String, dynamic>{
              'payloadJson': payloadJson,
              'alreadyNotified': true,
            },
          };
        }
        return null;
      });

      final receivedAlarms = <(AlarmPayload, bool)>[];
      final receivedActions = <(String, int?, AlarmPayload)>[];
      var resyncCount = 0;

      await gateway.bindHandlers(
        onAlarmTriggered: (p, {required alreadyNotified}) async {
          receivedAlarms.add((p, alreadyNotified));
        },
        onNotificationAction: (action, notifId, p, {actedAt}) async {
          receivedActions.add((action, notifId, p));
        },
        onSystemResync: () async {
          resyncCount++;
        },
      );

      expect(drainCalled, isTrue);
      expect(receivedActions.length, equals(1));
      expect(receivedActions.single.$1, equals('it.radeox.taricordi.ACTION_SKIP'));
      expect(receivedActions.single.$2, equals(payload.notificationId));
      expect(receivedAlarms.length, equals(1));
      expect(receivedAlarms.single.$1.notificationId, equals(payload.notificationId));
      expect(receivedAlarms.single.$2, isTrue);
      expect(resyncCount, equals(0));
    });

    test('receives live onAlarmTriggered, onNotificationAction, and onSystemResync from native',
        () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'drainPendingEvents') {
          return <String, dynamic>{'alarmEvent': null, 'actions': <dynamic>[]};
        }
        return null;
      });

      final receivedAlarms = <(AlarmPayload, bool)>[];
      final receivedActions = <(String, int?, AlarmPayload)>[];
      var resyncCount = 0;

      await gateway.bindHandlers(
        onAlarmTriggered: (p, {required alreadyNotified}) async {
          receivedAlarms.add((p, alreadyNotified));
        },
        onNotificationAction: (action, notifId, p, {actedAt}) async {
          receivedActions.add((action, notifId, p));
        },
        onSystemResync: () async {
          resyncCount++;
        },
      );

      final dueAt = DateTime.utc(2026, 6, 1, 19, 30);
      final payload = AlarmPayload.forGroup(
        dueAt: dueAt,
        doses: [DoseRef(medicineId: 7, scheduledAt: dueAt)],
      );
      final payloadJson = jsonEncode(payload.toJson());
      const codec = StandardMethodCodec();

      await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .handlePlatformMessage(
        channel.name,
        codec.encodeMethodCall(
          MethodCall('onAlarmTriggered', {
            'payloadJson': payloadJson,
            'alreadyNotified': false,
          }),
        ),
        (_) {},
      );

      await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .handlePlatformMessage(
        channel.name,
        codec.encodeMethodCall(
          MethodCall('onNotificationAction', {
            'action': 'it.radeox.taricordi.ACTION_CONFIRM',
            'notificationId': payload.notificationId,
            'payloadJson': payloadJson,
          }),
        ),
        (_) {},
      );

      await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .handlePlatformMessage(
        channel.name,
        codec.encodeMethodCall(const MethodCall('onSystemResync')),
        (_) {},
      );

      expect(receivedAlarms.length, equals(1));
      expect(receivedAlarms.single.$1.doses.single.medicineId, equals(7));
      expect(receivedAlarms.single.$2, isFalse);
      expect(receivedActions.length, equals(1));
      expect(receivedActions.single.$1, equals('it.radeox.taricordi.ACTION_CONFIRM'));
      expect(resyncCount, equals(1));
    });

    test('scheduleExactAlarm sends upcomingAlarms and drainPendingEvents preserves actedAtMillis',
        () async {
      final due1900 = DateTime.utc(2026, 6, 1, 19, 0);
      final due1930 = DateTime.utc(2026, 6, 1, 19, 30);
      final actedAt = DateTime.utc(2026, 6, 1, 19, 2);

      final p1900 = AlarmPayload.forGroup(
        dueAt: due1900,
        doses: [DoseRef(medicineId: 1, scheduledAt: due1900, label: 'MedA (1)')],
        defaultDelayMinutes: 30,
      );
      final p1930 = AlarmPayload.forGroup(
        dueAt: due1930,
        doses: [DoseRef(medicineId: 2, scheduledAt: due1930, label: 'MedB (1)')],
        defaultDelayMinutes: 30,
      );

      Map<String, dynamic>? capturedScheduleArgs;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'scheduleExactAlarm') {
          capturedScheduleArgs = Map<String, dynamic>.from(call.arguments as Map);
          return null;
        }
        if (call.method == 'drainPendingEvents') {
          return <String, dynamic>{
            'actions': <Map<String, dynamic>>[
              {
                'action': 'it.radeox.taricordi.ACTION_DELAY',
                'notificationId': p1900.notificationId,
                'payloadJson': jsonEncode(p1900.toJson()),
                'actedAtMillis': actedAt.millisecondsSinceEpoch,
              },
            ],
            'alarmEvent': null,
          };
        }
        return null;
      });

      await gateway.scheduleExactAlarm(p1900, upcomingAlarms: [p1930]);
      expect(capturedScheduleArgs, isNotNull);
      final upcoming = capturedScheduleArgs!['upcomingAlarms'] as List<dynamic>;
      expect(upcoming.length, equals(1));
      final firstUpcoming = Map<String, dynamic>.from(upcoming.single as Map);
      expect(firstUpcoming['triggerAtMillis'], equals(due1930.millisecondsSinceEpoch));

      DateTime? receivedActedAt;
      await gateway.bindHandlers(
        onAlarmTriggered: (_, {required alreadyNotified}) async {},
        onNotificationAction: (_, __, ___, {actedAt}) async {
          receivedActedAt = actedAt;
        },
        onSystemResync: () async {},
      );
      expect(receivedActedAt?.toUtc(), equals(actedAt));
    });
  });

  group('TaricordiApp platform alarm integration', () {
    testWidgets(
      'startup resyncs next alarm, native alarm opens lockscreen once, and notification action logs dose',
      (tester) async {
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(db.close);
        final gateway = FakeAlarmPlatformGateway();
        final fixedNow = DateTime(2026, 6, 1, 18, 0);

        final medRepo = MedicineRepository(db);
        final logRepo = DoseLogRepository(db);
        final medId = await medRepo.createMedicine(
          MedicineDraft(
            name: 'Magnesium',
            unit: MeasurementUnit.pills,
            recurrenceType: RecurrenceType.daily,
            startAt: DateTime(2026, 6, 1, 0, 0),
          ),
          const [DoseSlotDraft(hour: 19, minute: 30, quantity: 1.0)],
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

        // Startup automatically schedules the 19:30 alarm with metadata
        expect(gateway.scheduledAlarms, isNotEmpty);
        final armed = gateway.scheduledAlarms.last;
        expect(armed.dueAt.toLocal(), equals(DateTime(2026, 6, 1, 19, 30)));
        expect(armed.body, equals('Magnesium (1 pill(s))'));

        // Simulate native receiver firing while locked (alreadyNotified: true)
        await gateway.simulateAlarmTriggered(armed, alreadyNotified: true);
        await tester.pumpAndSettle();

        // LockscreenReminderScreen is shown without re-posting the notification
        expect(find.byKey(const Key('lockscreen_confirm_all')), findsOneWidget);
        expect(gateway.shownLockscreenAlarms, isEmpty);

        // Duplicate delivery for same notificationId does not stack a second screen
        await gateway.simulateAlarmTriggered(armed, alreadyNotified: true);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('lockscreen_confirm_all')), findsOneWidget);

        // Simulate notification confirm action
        await gateway.simulateNotificationAction(
          'it.radeox.taricordi.ACTION_CONFIRM',
          armed.notificationId,
          armed,
        );
        await tester.pumpAndSettle();

        final logs = await logRepo.getLogsForMedicine(medId);
        expect(logs.single.status, equals(DoseStatus.taken));
      },
    );
  });

  group('Android native alarm receiver contract', () {
    test('TaricordiAlarmReceiver posts notification natively without background startActivity', () {
      final receiver = File(
        'android/app/src/main/kotlin/it/radeox/taricordi/TaricordiAlarmReceiver.kt',
      ).readAsStringSync();
      final helper = File(
        'android/app/src/main/kotlin/it/radeox/taricordi/AlarmHelper.kt',
      ).readAsStringSync();

      expect(receiver, isNot(contains('startActivity(')));
      expect(receiver, contains('AlarmHelper.showNotificationFromPayload'));
      expect(receiver, contains('AlarmHelper.restorePersistedAlarm'));
      expect(helper, contains('setFullScreenIntent(fullScreenPi, true)'));
      expect(helper, contains('setContentIntent(fullScreenPi)'));
      expect(helper, contains('setAlarmClock('));
      expect(helper, contains('R.string.notif_action_confirm'));
      expect(helper, contains('R.string.notif_action_skip'));
      expect(helper, contains('R.string.notif_action_delay'));
      expect(receiver, contains('AlarmHelper.cancelScheduledAlarm(context)'));
    });
  });
}
