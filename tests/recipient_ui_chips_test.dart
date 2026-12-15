import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taricordi/data/database/app_database.dart';
import 'package:taricordi/domain/alarm_models.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/models.dart';
import 'package:taricordi/domain/schedule_models.dart';
import 'package:taricordi/l10n/generated/app_localizations.dart';
import 'package:taricordi/providers/app_providers.dart';
import 'package:taricordi/services/alarm_platform_gateway.dart';
import 'package:taricordi/ui/screens/calendar_screen.dart';
import 'package:taricordi/ui/screens/lockscreen_reminder_screen.dart';
import 'package:taricordi/ui/screens/medicine_detail_screen.dart';
import 'package:taricordi/ui/screens/medicines_screen.dart';

void main() {
  Widget wrapScreen({
    required ProviderContainer container,
    required Widget child,
  }) {
    return UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: child,
      ),
    );
  }

  group('SPEC-009 Recipient Chip Across UI Surfaces', () {
    // Covers: SPEC-009 AC-6
    testWidgets(
        'renders RecipientChip when set and omits it when null across Medicines, Detail, Calendar, and Lockscreen',
        (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      final gateway = FakeAlarmPlatformGateway();
      addTearDown(db.close);

      final now = DateTime(2026, 6, 1, 9, 0);
      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          alarmPlatformGatewayProvider.overrideWithValue(gateway),
          clockProvider.overrideWithValue(() => now),
        ],
      );
      addTearDown(container.dispose);

      final repo = container.read(medicineRepositoryProvider);
      final start = DateTime(2026, 6, 1, 0, 0);

      final idWithRecipient = await repo.createMedicine(
        MedicineDraft(
          name: 'Aspirin',
          unit: MeasurementUnit.pills,
          recipient: 'Mario',
          notes: 'After breakfast',
          recurrenceType: RecurrenceType.daily,
          startAt: start,
          trackStock: true,
          stockQuantity: 10,
          lowStockThreshold: 2,
        ),
        const [
          DoseSlotDraft(hour: 8, minute: 0, quantity: 1.0),
          DoseSlotDraft(hour: 12, minute: 0, quantity: 1.0),
        ],
      );
      final idWithoutRecipient = await repo.createMedicine(
        MedicineDraft(
          name: 'Vitamin D',
          unit: MeasurementUnit.drops,
          recipient: null,
          recurrenceType: RecurrenceType.daily,
          startAt: start,
        ),
        const [DoseSlotDraft(hour: 12, minute: 0, quantity: 2.0)],
      );

      // Mark 08:00 Aspirin as taken so we have BOTH a resolved card AND a pending 12:00 card
      await container.read(doseActionServiceProvider).confirmDose(
            idWithRecipient,
            DateTime(2026, 6, 1, 8, 0),
            now: now,
          );

      // 1. MedicinesScreen
      await tester.pumpWidget(
        wrapScreen(
          container: container,
          child: const Scaffold(body: MedicinesScreen()),
        ),
      );
      await tester.pumpAndSettle();

      final listChipWith = find.byKey(Key('medicine_recipient_chip_$idWithRecipient'));
      final listChipWithout = find.byKey(Key('medicine_recipient_chip_$idWithoutRecipient'));
      expect(listChipWith, findsOneWidget);
      expect(find.descendant(of: listChipWith, matching: find.text('Mario')), findsOneWidget);
      expect(listChipWithout, findsNothing);

      // 2. MedicineDetailScreen (with recipient, then without recipient)
      await tester.pumpWidget(
        wrapScreen(
          container: container,
          child: MedicineDetailScreen(medicineId: idWithRecipient),
        ),
      );
      await tester.pumpAndSettle();

      final detailChip = find.byKey(const Key('detail_recipient_chip'));
      expect(detailChip, findsOneWidget);
      expect(find.descendant(of: detailChip, matching: find.text('Mario')), findsOneWidget);

      await tester.pumpWidget(
        wrapScreen(
          container: container,
          child: MedicineDetailScreen(
            key: const ValueKey('detail_without'),
            medicineId: idWithoutRecipient,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('detail_recipient_chip')), findsNothing);

      // 3. CalendarScreen (pending _DoseCard, resolved _ResolvedDoseCard, and dose action bottom sheet)
      await tester.pumpWidget(
        wrapScreen(
          container: container,
          child: const Scaffold(body: CalendarScreen()),
        ),
      );
      await tester.pumpAndSettle();

      final pendingChipWith = find.byKey(Key('dose_recipient_chip_$idWithRecipient'));
      final pendingChipWithout = find.byKey(Key('dose_recipient_chip_$idWithoutRecipient'));
      final resolvedChipWith = find.byKey(Key('resolved_recipient_chip_$idWithRecipient'));
      final resolvedChipWithout = find.byKey(Key('resolved_recipient_chip_$idWithoutRecipient'));

      expect(pendingChipWith, findsOneWidget);
      expect(find.descendant(of: pendingChipWith, matching: find.text('Mario')), findsOneWidget);
      expect(pendingChipWithout, findsNothing);

      expect(resolvedChipWith, findsOneWidget);
      expect(find.descendant(of: resolvedChipWith, matching: find.text('Mario')), findsOneWidget);
      expect(resolvedChipWithout, findsNothing);

      // Tap pending Aspirin card to open dose action bottom sheet -> sheet_recipient_chip shown
      await tester.tap(pendingChipWith);
      await tester.pumpAndSettle();
      final sheetChip = find.byKey(const Key('sheet_recipient_chip'));
      expect(sheetChip, findsOneWidget);
      expect(find.descendant(of: sheetChip, matching: find.text('Mario')), findsOneWidget);

      // Dismiss bottom sheet, then open Vitamin D sheet -> sheet_recipient_chip omitted
      Navigator.of(tester.element(sheetChip)).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Vitamin D'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sheet_recipient_chip')), findsNothing);
      Navigator.of(tester.element(find.text('Confirm'))).pop();
      await tester.pumpAndSettle();

      // 4. LockscreenReminderScreen
      final medWith = (await repo.getMedicineById(idWithRecipient))!;
      final medWithout = (await repo.getMedicineById(idWithoutRecipient))!;
      final stockService = container.read(stockServiceProvider);
      final dueAt = DateTime(2026, 6, 1, 12, 0);

      final event = ActiveReminderEvent(
        notificationId: 42,
        dueAt: dueAt,
        items: [
          ActiveReminderItem(
            dose: ScheduledDose(
              medicine: medWith.medicine,
              slot: medWith.slots.last,
              scheduledAt: dueAt,
              effectiveDueAt: dueAt,
              expectedQuantity: 1.0,
              status: ScheduledDoseStatus.pending,
              isOverdue: false,
            ),
            stockStatus: stockService.computeStockStatus(medWith, now: now),
          ),
          ActiveReminderItem(
            dose: ScheduledDose(
              medicine: medWithout.medicine,
              slot: medWithout.slots.single,
              scheduledAt: dueAt,
              effectiveDueAt: dueAt,
              expectedQuantity: 2.0,
              status: ScheduledDoseStatus.pending,
              isOverdue: false,
            ),
            stockStatus: stockService.computeStockStatus(medWithout, now: now),
          ),
        ],
      );

      await tester.pumpWidget(
        wrapScreen(
          container: container,
          child: LockscreenReminderScreen(event: event),
        ),
      );
      await tester.pumpAndSettle();

      final lockChipWith = find.byKey(Key('lockscreen_recipient_chip_$idWithRecipient'));
      final lockChipWithout = find.byKey(Key('lockscreen_recipient_chip_$idWithoutRecipient'));
      expect(lockChipWith, findsOneWidget);
      expect(find.descendant(of: lockChipWith, matching: find.text('Mario')), findsOneWidget);
      expect(lockChipWithout, findsNothing);
    });
  });
}
