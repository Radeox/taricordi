import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taricordi/data/database/app_database.dart';
import 'package:taricordi/providers/app_providers.dart';
import 'package:taricordi/services/alarm_platform_gateway.dart';
import 'package:taricordi/services/system_actions_gateway.dart';
import 'package:taricordi/ui/app.dart';

void main() {
  group('SPEC-007 Settings App Version', () {
    Future<void> pumpSettingsWithVersion(
      WidgetTester tester,
      String? appVersion,
    ) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final alarmGateway = FakeAlarmPlatformGateway();
      final systemGateway = FakeSystemActionsGateway()..appVersion = appVersion;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            alarmPlatformGatewayProvider.overrideWithValue(alarmGateway),
            systemActionsGatewayProvider.overrideWithValue(systemGateway),
          ],
          child: const TaricordiApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('nav_tab_settings')));
      await tester.pumpAndSettle();
    }

    // Covers: SPEC-007 AC-4
    testWidgets('Settings footer renders app version inline after Source Code with matching style',
        (tester) async {
      await pumpSettingsWithVersion(tester, '1.1.2');

      final sourceLink = find.byKey(const Key('settings_source_code_link'));
      final versionFinder = find.byKey(const Key('settings_app_version'));
      await tester.ensureVisible(sourceLink);
      await tester.pumpAndSettle();

      expect(versionFinder, findsOneWidget);
      expect(find.text('v1.1.2'), findsOneWidget);
      expect(find.text('·'), findsNWidgets(2));

      final sourceRect = tester.getRect(sourceLink);
      final versionRect = tester.getRect(versionFinder);
      expect(sourceRect.left, lessThan(versionRect.left));
      expect((sourceRect.center.dy - versionRect.center.dy).abs(), lessThan(8));

      final versionText = tester.widget<Text>(
        find.descendant(of: versionFinder, matching: find.byType(Text)).evaluate().isNotEmpty
            ? find.descendant(of: versionFinder, matching: find.byType(Text))
            : versionFinder,
      );
      final context = tester.element(versionFinder);
      final expectedColor = Theme.of(context).colorScheme.onSurfaceVariant;
      final expectedSize = Theme.of(context).textTheme.bodySmall?.fontSize;
      expect(versionText.style?.color, equals(expectedColor));
      expect(versionText.style?.fontSize, equals(expectedSize));
    });

    // Covers: SPEC-007 AC-4 (Android gateway & MainActivity contract)
    test('AndroidSystemActionsGateway.getAppVersion invokes channel and handles errors gracefully',
        () async {
      const channel = MethodChannel('it.radeox.taricordi/system_spec007_test');
      final calls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        if (call.method == 'getAppVersion') {
          return '1.2.3';
        }
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });

      final gateway = AndroidSystemActionsGateway(channel: channel);
      expect(await gateway.getAppVersion(), equals('1.2.3'));
      expect(calls.single.method, equals('getAppVersion'));

      // MissingPluginException -> returns null without throwing
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
      expect(await gateway.getAppVersion(), isNull);

      // PlatformException -> returns null without throwing
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        throw PlatformException(code: 'ERR', message: 'failed');
      });
      expect(await gateway.getAppVersion(), isNull);
    });

    // Covers: SPEC-007 AC-4 (native channel contract)
    test('MainActivity registers getAppVersion on it.radeox.taricordi/system', () {
      final mainActivity = File(
        'android/app/src/main/kotlin/it/radeox/taricordi/MainActivity.kt',
      ).readAsStringSync();

      expect(mainActivity, contains('"getAppVersion"'));
      expect(mainActivity, contains('getPackageInfo'));
      expect(mainActivity, contains('versionName'));
    });

    // Covers: SPEC-007 AC-5
    testWidgets('Settings footer omits version when null or blank and avoids duplicate v prefix',
        (tester) async {
      await pumpSettingsWithVersion(tester, null);
      await tester.ensureVisible(find.byKey(const Key('settings_source_code_link')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('settings_app_version')), findsNothing);
      expect(find.text('·'), findsOneWidget);

      await pumpSettingsWithVersion(tester, '   ');
      await tester.ensureVisible(find.byKey(const Key('settings_source_code_link')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('settings_app_version')), findsNothing);
      expect(find.text('·'), findsOneWidget);

      await pumpSettingsWithVersion(tester, 'v2.0.0');
      await tester.ensureVisible(find.byKey(const Key('settings_source_code_link')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('settings_app_version')), findsOneWidget);
      expect(find.text('v2.0.0'), findsOneWidget);
      expect(find.text('vv2.0.0'), findsNothing);
    });
  });
}
