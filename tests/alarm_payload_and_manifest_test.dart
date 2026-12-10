import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:taricordi/domain/alarm_models.dart';

void main() {
  group('SPEC-003 AlarmPayload & Android Manifest', () {
    // Covers: SPEC-003 AC-1
    test('AndroidManifest declares required permissions, receivers, and Kotlin lockscreen flags exist', () {
      final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();

      expect(manifest, contains('android.permission.POST_NOTIFICATIONS'));
      expect(manifest, contains('android.permission.SCHEDULE_EXACT_ALARM'));
      expect(manifest, contains('android.permission.USE_FULL_SCREEN_INTENT'));
      expect(manifest, contains('android.permission.RECEIVE_BOOT_COMPLETED'));
      expect(manifest, contains('android.permission.WAKE_LOCK'));
      expect(manifest, contains('android.permission.VIBRATE'));

      expect(manifest, contains('BOOT_COMPLETED'));
      expect(manifest, contains('TIMEZONE_CHANGED'));
      expect(manifest, contains('TIME_SET'));
      expect(manifest, contains('MY_PACKAGE_REPLACED'));
      expect(manifest, contains('TaricordiAlarmReceiver'));

      final mainActivity =
          File('android/app/src/main/kotlin/it/radeox/taricordi/MainActivity.kt').readAsStringSync();
      expect(mainActivity, contains('setShowWhenLocked'));
      expect(mainActivity, contains('setTurnScreenOn'));
      expect(mainActivity, contains('it.radeox.taricordi/alarms'));
    });

    // Covers: SPEC-003 AC-1
    test('AlarmPayload round-trips cleanly through toJson and fromJson', () {
      final dueAt = DateTime.utc(2026, 6, 1, 19, 30);
      final payload = AlarmPayload.forGroup(
        dueAt: dueAt,
        doses: [
          DoseRef(medicineId: 1, scheduledAt: dueAt),
          DoseRef(medicineId: 2, scheduledAt: DateTime.utc(2026, 6, 1, 19, 0)),
        ],
      );

      final json = payload.toJson();
      final decoded = AlarmPayload.fromJson(json);

      expect(decoded.notificationId, equals(payload.notificationId));
      expect(decoded.notificationId, greaterThan(0));
      expect(decoded.dueAt, equals(dueAt));
      expect(decoded.doses.length, equals(2));
      expect(decoded.doses[0].medicineId, equals(1));
      expect(decoded.doses[1].medicineId, equals(2));
    });

    // Covers: SPEC-003 AC-11
    test('AlarmPayload.fromJson throws FormatException on malformed or empty payload', () {
      expect(() => AlarmPayload.fromJson(<String, dynamic>{}), throwsFormatException);
      expect(
        () => AlarmPayload.fromJson(<String, dynamic>{
          'notificationId': 1,
          'dueAt': DateTime.utc(2026, 6, 1, 19, 30).millisecondsSinceEpoch,
          'doses': <dynamic>[],
        }),
        throwsFormatException,
      );
    });
  });
}
