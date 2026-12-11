import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taricordi/data/database/app_database.dart';
import 'package:taricordi/data/repositories/medicine_repository.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/models.dart';
import 'package:taricordi/providers/app_providers.dart';
import 'package:taricordi/services/alarm_platform_gateway.dart';
import 'package:taricordi/services/system_actions_gateway.dart';
import 'package:taricordi/ui/app.dart';

void main() {
  group('SPEC-005 Settings Backup & External Links', () {
    // Covers: SPEC-005 AC-5
    testWidgets('Settings Backup card exports and imports JSON and handles cancellation cleanly',
        (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final alarmGateway = FakeAlarmPlatformGateway();
      final systemGateway = FakeSystemActionsGateway();
      final medRepo = MedicineRepository(db);

      await medRepo.createMedicine(
        MedicineDraft(
          name: 'Aspirin',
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
            alarmPlatformGatewayProvider.overrideWithValue(alarmGateway),
            systemActionsGatewayProvider.overrideWithValue(systemGateway),
            clockProvider.overrideWithValue(() => DateTime(2026, 12, 11, 10, 0)),
          ],
          child: const TaricordiApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Navigate to Settings tab
      await tester.tap(find.byKey(const Key('nav_tab_settings')));
      await tester.pumpAndSettle();

      // Both buttons exist side-by-side
      final importBtn = find.byKey(const Key('backup_import_button'));
      final exportBtn = find.byKey(const Key('backup_export_button'));
      await tester.ensureVisible(exportBtn);
      await tester.pumpAndSettle();

      final importRect = tester.getRect(importBtn);
      final exportRect = tester.getRect(exportBtn);
      expect(importRect.left, lessThan(exportRect.left));
      expect((importRect.center.dy - exportRect.center.dy).abs(), lessThan(8));

      // Export success
      systemGateway.exportResult = true;
      await tester.tap(exportBtn);
      await tester.pumpAndSettle();

      expect(systemGateway.exportedFiles.length, equals(1));
      expect(systemGateway.exportedFiles.single.$1, equals('taricordi-backup-2026-12-11.json'));
      final decoded = jsonDecode(systemGateway.exportedFiles.single.$2) as Map<String, dynamic>;
      expect((decoded['medicines'] as List).length, equals(1));
      expect(find.byType(SnackBar), findsOneWidget);

      // Dismiss SnackBar
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      // Import valid JSON containing 1 duplicate + 1 new medicine
      systemGateway.nextPickedJsonContent = jsonEncode({
        'schemaVersion': 1,
        'medicines': [
          {
            'name': 'Aspirin',
            'unit': 'pills',
            'recurrenceType': 'daily',
            'slots': [
              {'hour': 8, 'minute': 0, 'quantity': 1.0},
            ],
          },
          {
            'name': 'Vitamin C',
            'unit': 'pills',
            'recurrenceType': 'daily',
            'slots': [
              {'hour': 9, 'minute': 0, 'quantity': 1.0},
            ],
          },
        ],
      });

      await tester.ensureVisible(importBtn);
      await tester.tap(importBtn);
      await tester.pumpAndSettle();

      final allMeds = await medRepo.getAllMedicines();
      expect(allMeds.map((m) => m.medicine.name).toSet(), equals({'Aspirin', 'Vitamin C'}));
      expect(find.byType(SnackBar), findsOneWidget);

      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      // Cancel import (null) -> no SnackBar error
      systemGateway.nextPickedJsonContent = null;
      await tester.tap(importBtn);
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
    });

    // Covers: SPEC-005 AC-6
    testWidgets('Settings footer shows side-by-side Privacy Policy and Source Code links',
        (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final alarmGateway = FakeAlarmPlatformGateway();
      final systemGateway = FakeSystemActionsGateway();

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

      final privacyLink = find.byKey(const Key('settings_privacy_policy_link'));
      final sourceLink = find.byKey(const Key('settings_source_code_link'));
      await tester.ensureVisible(privacyLink);
      await tester.pumpAndSettle();

      final privacyRect = tester.getRect(privacyLink);
      final sourceRect = tester.getRect(sourceLink);
      expect(privacyRect.left, lessThan(sourceRect.left));
      expect((privacyRect.center.dy - sourceRect.center.dy).abs(), lessThan(8));

      await tester.tap(privacyLink);
      await tester.pumpAndSettle();
      await tester.tap(sourceLink);
      await tester.pumpAndSettle();

      expect(
        systemGateway.openedUrls,
        equals([
          'https://github.com/Radeox/taricordi/blob/main/PRIVACY_POLICY.md',
          'https://github.com/Radeox/taricordi',
        ]),
      );
    });

    // Covers: SPEC-005 AC-5, AC-6 (native channel contract)
    test('MainActivity registers it.radeox.taricordi/system MethodChannel handlers', () {
      final mainActivity = File(
        'android/app/src/main/kotlin/it/radeox/taricordi/MainActivity.kt',
      ).readAsStringSync();

      expect(mainActivity, contains('it.radeox.taricordi/system'));
      expect(mainActivity, contains('exportJsonFile'));
      expect(mainActivity, contains('pickJsonFileContent'));
      expect(mainActivity, contains('openExternalUrl'));
      expect(mainActivity, contains('ACTION_CREATE_DOCUMENT'));
      expect(mainActivity, contains('ACTION_OPEN_DOCUMENT'));
    });
  });
}
