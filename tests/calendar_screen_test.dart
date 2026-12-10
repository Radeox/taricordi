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
  group('SPEC-004 CalendarScreen', () {
    // Covers: SPEC-004 AC-3
    testWidgets('shows low-stock banner, quick-confirms dose into Resolved, decrements stock, and resyncs',
        (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      final gateway = FakeAlarmPlatformGateway();
      addTearDown(db.close);

      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          alarmPlatformGatewayProvider.overrideWithValue(gateway),
          clockProvider.overrideWithValue(() => DateTime(2026, 6, 1, 10, 0)),
        ],
      );
      addTearDown(container.dispose);

      final medId = await container.read(medicineRepositoryProvider).createMedicine(
        MedicineDraft(
          name: 'Policol',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
          trackStock: true,
          stockQuantity: 2.0,
          lowStockThreshold: 5.0,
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

      // Low-stock banner and 19:30 dose card visible
      expect(find.byKey(Key('low_stock_banner_$medId')), findsOneWidget);
      expect(find.text('19:30'), findsOneWidget);
      expect(find.text('Policol'), findsWidgets);

      // Tap quick-confirm button
      await tester.tap(find.byKey(Key('quick_confirm_$medId')));
      await tester.pumpAndSettle();

      // Stock decremented to 1.0 and alarm resynced
      final updated = await container.read(medicineRepositoryProvider).getMedicineById(medId);
      expect(updated!.medicine.stockQuantity, equals(1.0));
      expect(gateway.scheduledAlarms, isNotEmpty);

      // Resolved section exists
      expect(find.byKey(const Key('resolved_section_toggle')), findsOneWidget);
    });

    // Covers: SPEC-004 AC-4
    testWidgets('navigates to future week and refills stock from low-stock banner', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      final gateway = FakeAlarmPlatformGateway();
      addTearDown(db.close);

      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          alarmPlatformGatewayProvider.overrideWithValue(gateway),
          clockProvider.overrideWithValue(() => DateTime(2026, 6, 1, 10, 0)),
        ],
      );
      addTearDown(container.dispose);

      final medId = await container.read(medicineRepositoryProvider).createMedicine(
        MedicineDraft(
          name: 'Policol',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
          trackStock: true,
          stockQuantity: 2.0,
          lowStockThreshold: 5.0,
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

      // Navigate to next week
      await tester.tap(find.byKey(const Key('calendar_next_week')));
      await tester.pumpAndSettle();
      expect(find.text('Policol'), findsWidgets);

      // Refill stock from banner
      await tester.tap(find.byKey(Key('refill_button_$medId')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('refill_quantity_input')), '30');
      await tester.tap(find.byKey(const Key('refill_confirm_button')));
      await tester.pumpAndSettle();

      final updated = await container.read(medicineRepositoryProvider).getMedicineById(medId);
      expect(updated!.medicine.stockQuantity, equals(32.0));
    });
  });
}
