import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taricordi/data/database/app_database.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/models.dart';
import 'package:taricordi/providers/app_providers.dart';
import 'package:taricordi/services/alarm_platform_gateway.dart';
import 'package:taricordi/ui/app.dart';

void main() {
  group('SPEC-004 Medicines Flow', () {
    // Covers: SPEC-004 AC-5
    testWidgets('creates medicine with custom unit, everyXDays, and 2 slots, then resyncs alarm',
        (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      final gateway = FakeAlarmPlatformGateway();
      addTearDown(db.close);

      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          alarmPlatformGatewayProvider.overrideWithValue(gateway),
          clockProvider.overrideWithValue(() => DateTime(2026, 6, 1, 7, 0)),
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

      await tester.tap(find.byKey(const Key('nav_tab_medicines')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('add_medicine_button')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('medicine_name_input')), 'Atenololo');

      // Select custom unit
      await tester.tap(find.byKey(const Key('unit_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('unit_option_custom')).last);
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('custom_unit_input')), 'fiala');

      // Select everyXDays and enter 3
      final everyXDaysFinder = find.byKey(const Key('recurrence_everyXDays'));
      await tester.ensureVisible(everyXDaysFinder);
      await tester.tap(everyXDaysFinder);
      await tester.pumpAndSettle();
      final intervalFinder = find.byKey(const Key('interval_days_input'));
      await tester.ensureVisible(intervalFinder);
      await tester.enterText(intervalFinder, '3');

      // Add a second slot
      final addSlotFinder = find.byKey(const Key('add_slot_button'));
      await tester.ensureVisible(addSlotFinder);
      await tester.tap(addSlotFinder);
      await tester.pumpAndSettle();

      // Enter quantity 2 on second slot
      final qty1Finder = find.byKey(const Key('slot_quantity_1'));
      await tester.ensureVisible(qty1Finder);
      await tester.enterText(qty1Finder, '2');

      // Save
      final saveFinder = find.byKey(const Key('save_medicine_button'));
      await tester.ensureVisible(saveFinder);
      await tester.tap(saveFinder);
      await tester.pumpAndSettle();

      expect(find.text('Atenololo'), findsOneWidget);
      final all = await container.read(medicineRepositoryProvider).getAllMedicines();
      expect(all.length, equals(1));
      expect(all.single.medicine.customUnitLabel, equals('fiala'));
      expect(all.single.medicine.intervalDays, equals(3));
      expect(all.single.slots.length, equals(2));
      expect(gateway.scheduledAlarms, isNotEmpty);
    });

    // Covers: SPEC-004 AC-6
    testWidgets('shows inline validation error on blank name and inserts zero medicines', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      final gateway = FakeAlarmPlatformGateway();
      addTearDown(db.close);

      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          alarmPlatformGatewayProvider.overrideWithValue(gateway),
          clockProvider.overrideWithValue(() => DateTime(2026, 6, 1, 7, 0)),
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

      await tester.tap(find.byKey(const Key('nav_tab_medicines')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('add_medicine_button')));
      await tester.pumpAndSettle();

      // Submit with empty name
      final saveFinder = find.byKey(const Key('save_medicine_button'));
      await tester.ensureVisible(saveFinder);
      await tester.tap(saveFinder);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('editor_validation_error')), findsOneWidget);
      expect(await container.read(medicineRepositoryProvider).getAllMedicines(), isEmpty);
    });

    // Covers: SPEC-004 AC-7
    testWidgets('MedicineDetailScreen pauses and deletes medicine with confirmation dialog',
        (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      final gateway = FakeAlarmPlatformGateway();
      addTearDown(db.close);

      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          alarmPlatformGatewayProvider.overrideWithValue(gateway),
          clockProvider.overrideWithValue(() => DateTime(2026, 6, 1, 7, 0)),
        ],
      );
      addTearDown(container.dispose);

      final medId = await container.read(medicineRepositoryProvider).createMedicine(
        MedicineDraft(
          name: 'Policol',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 19, minute: 30, quantity: 1.0)],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TaricordiApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('nav_tab_medicines')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(Key('medicine_card_$medId')));
      await tester.pumpAndSettle();

      // Toggle pause
      await tester.tap(find.byKey(const Key('detail_pause_button')));
      await tester.pumpAndSettle();
      expect((await container.read(medicineRepositoryProvider).getMedicineById(medId))!.medicine.isPaused, isTrue);

      // Delete with confirmation
      await tester.tap(find.byKey(const Key('detail_delete_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm_delete_button')));
      await tester.pumpAndSettle();

      expect(await container.read(medicineRepositoryProvider).getAllMedicines(), isEmpty);
    });
  });
}
