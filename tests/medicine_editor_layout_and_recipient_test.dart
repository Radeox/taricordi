import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taricordi/data/database/app_database.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/models.dart';
import 'package:taricordi/l10n/generated/app_localizations.dart';
import 'package:taricordi/providers/app_providers.dart';
import 'package:taricordi/services/alarm_platform_gateway.dart';
import 'package:taricordi/services/system_actions_gateway.dart';
import 'package:taricordi/ui/screens/medicine_editor_screen.dart';
import 'package:taricordi/ui/screens/settings_screen.dart';
import 'package:taricordi/ui/widgets/glass_surface.dart';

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

  group('SPEC-009 Medicine Editor Layout & Recipient Picker', () {
    // Covers: SPEC-009 AC-3
    testWidgets(
        'renders 5 external GlassSectionHeaders with icons in reordered layout (EN & IT) and Settings uses GlassSectionHeader',
        (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      final gateway = FakeAlarmPlatformGateway();
      final sysGateway = FakeSystemActionsGateway();
      addTearDown(db.close);

      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          alarmPlatformGatewayProvider.overrideWithValue(gateway),
          systemActionsGatewayProvider.overrideWithValue(sysGateway),
          clockProvider.overrideWithValue(() => DateTime(2026, 6, 1, 7, 0)),
        ],
      );
      addTearDown(container.dispose);

      // Use a tall viewport so all 5 sections are laid out and inspectable without clipping
      tester.view.physicalSize = const Size(800, 2200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        wrapScreen(
          container: container,
          child: const MedicineEditorScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final secMed = find.byKey(const Key('editor_section_medicine'));
      final secTimes = find.byKey(const Key('editor_section_dose_times'));
      final secRec = find.byKey(const Key('editor_section_recurrence'));
      final secStock = find.byKey(const Key('editor_section_stock'));
      final secDetails = find.byKey(const Key('editor_section_details'));

      expect(secMed, findsOneWidget);
      expect(secTimes, findsOneWidget);
      expect(secRec, findsOneWidget);
      expect(secStock, findsOneWidget);
      expect(secDetails, findsOneWidget);

      // Verify each is a GlassSectionHeader with the expected icon and NOT inside a GlassSurface
      final expectedIcons = <Finder, IconData>{
        secMed: Icons.medication_outlined,
        secTimes: Icons.schedule_rounded,
        secRec: Icons.repeat_rounded,
        secStock: Icons.inventory_2_outlined,
        secDetails: Icons.person_outline_rounded,
      };
      for (final entry in expectedIcons.entries) {
        final headerWidget = tester.widget<GlassSectionHeader>(entry.key);
        expect(headerWidget.icon, equals(entry.value));
        expect(
          find.ancestor(of: entry.key, matching: find.byType(GlassSurface)),
          findsNothing,
        );
      }

      // Verify exact vertical order: Medicine < Reminder times < Frequency < Stock < Details
      final yMed = tester.getTopLeft(secMed).dy;
      final yTimes = tester.getTopLeft(secTimes).dy;
      final yRec = tester.getTopLeft(secRec).dy;
      final yStock = tester.getTopLeft(secStock).dy;
      final yDetails = tester.getTopLeft(secDetails).dy;

      expect(yMed, lessThan(yTimes));
      expect(yTimes, lessThan(yRec));
      expect(yRec, lessThan(yStock));
      expect(yStock, lessThan(yDetails));

      // Verify no Frequency or Reminder times titles appear inside any GlassSurface box
      expect(
        find.descendant(of: find.byType(GlassSurface), matching: find.text('Frequency')),
        findsNothing,
      );
      expect(
        find.descendant(of: find.byType(GlassSurface), matching: find.text('Reminder times')),
        findsNothing,
      );

      // Verify exact quantity is closer to unit (above recurrence) and recipient is above notes at bottom
      final yUnit = tester.getTopLeft(find.byKey(const Key('unit_dropdown'))).dy;
      final yQty = tester.getTopLeft(find.byKey(const Key('slot_quantity_0'))).dy;
      final yRecChip = tester.getTopLeft(find.byKey(const Key('recurrence_daily'))).dy;
      final yStockSwitch = tester.getTopLeft(find.byKey(const Key('track_stock_switch'))).dy;
      final yRecipient = tester.getTopLeft(find.byKey(const Key('medicine_recipient_input'))).dy;
      final yNotes = tester.getTopLeft(find.byKey(const Key('medicine_notes_input'))).dy;

      expect(yUnit, lessThan(yQty));
      expect(yQty, lessThan(yRecChip));
      expect(yRecChip, lessThan(yStockSwitch));
      expect(yStockSwitch, lessThan(yRecipient));
      expect(yRecipient, lessThan(yNotes));

      // Verify Italian localization
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: Locale('it'),
            home: MedicineEditorScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Farmaco'), findsOneWidget);
      expect(find.text('Orari promemoria'), findsOneWidget);
      expect(find.text('Frequenza'), findsOneWidget);
      expect(find.text('Scorte'), findsOneWidget);
      expect(find.text('Dettagli aggiuntivi'), findsOneWidget);

      // Verify SettingsScreen renders all its section headers using GlassSectionHeader
      await tester.pumpWidget(
        wrapScreen(
          container: container,
          child: const Scaffold(body: SettingsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      final settingsHeaders = tester
          .widgetList<GlassSectionHeader>(find.byType(GlassSectionHeader))
          .map((h) => h.title)
          .toList();
      expect(
        settingsHeaders,
        containsAll([
          'Appearance',
          'Language',
          'Reminder delivery',
          'Reminder timing',
          'Backup & Data',
        ]),
      );
    });

    // Covers: SPEC-009 AC-4
    testWidgets(
        'recipient chips select/deselect, create new recipient, reappear on reopen, and pre-populate on edit',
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

      final repo = container.read(medicineRepositoryProvider);
      final start = DateTime(2026, 6, 1, 0, 0);
      await repo.createMedicine(
        MedicineDraft(
          name: 'Aspirin',
          unit: MeasurementUnit.pills,
          recipient: 'Mario',
          recurrenceType: RecurrenceType.daily,
          startAt: start,
        ),
        const [DoseSlotDraft(hour: 8, minute: 0, quantity: 1.0)],
      );
      await repo.createMedicine(
        MedicineDraft(
          name: 'Syrup',
          unit: MeasurementUnit.ml,
          recipient: 'Anna',
          recurrenceType: RecurrenceType.daily,
          startAt: start,
        ),
        const [DoseSlotDraft(hour: 9, minute: 0, quantity: 5.0)],
      );
      await repo.createMedicine(
        MedicineDraft(
          name: 'Vitamin D',
          unit: MeasurementUnit.drops,
          recipient: null,
          recurrenceType: RecurrenceType.daily,
          startAt: start,
        ),
        const [DoseSlotDraft(hour: 10, minute: 0, quantity: 2.0)],
      );

      tester.view.physicalSize = const Size(800, 2200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        wrapScreen(
          container: container,
          child: const MedicineEditorScreen(),
        ),
      );
      await tester.pumpAndSettle();

      final annaChip = find.byKey(const Key('recipient_chip_anna'));
      final marioChip = find.byKey(const Key('recipient_chip_mario'));
      final recipientInput = find.byKey(const Key('medicine_recipient_input'));
      final notesInput = find.byKey(const Key('medicine_notes_input'));

      expect(annaChip, findsOneWidget);
      expect(marioChip, findsOneWidget);
      expect(tester.getTopLeft(marioChip).dy, lessThan(tester.getTopLeft(notesInput).dy));

      // Tap Mario chip -> selects & fills input
      await tester.tap(marioChip);
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(marioChip).selected, isTrue);
      expect(tester.widget<TextField>(recipientInput).controller!.text, equals('Mario'));

      // Tap Mario chip again -> deselects & clears input
      await tester.tap(marioChip);
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(marioChip).selected, isFalse);
      expect(tester.widget<TextField>(recipientInput).controller!.text, isEmpty);

      // Type a brand-new recipient 'Nonna' and save
      await tester.enterText(find.byKey(const Key('medicine_name_input')), 'Magnesium');
      await tester.enterText(recipientInput, '  Nonna  ');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('save_medicine_button')));
      await tester.pumpAndSettle();

      final all = await repo.getAllMedicines();
      final magnesium = all.firstWhere((m) => m.medicine.name == 'Magnesium');
      expect(magnesium.medicine.recipient, equals('Nonna'));

      // Reopen editor for a new medicine -> 'Nonna' chip now appears
      await tester.pumpWidget(
        wrapScreen(
          container: container,
          child: const MedicineEditorScreen(key: ValueKey('reopen_new')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('recipient_chip_nonna')), findsOneWidget);
      expect(find.byKey(const Key('recipient_chip_anna')), findsOneWidget);
      expect(find.byKey(const Key('recipient_chip_mario')), findsOneWidget);

      // Open editor for existing 'Magnesium' -> pre-populates 'Nonna' and selects chip
      await tester.pumpWidget(
        wrapScreen(
          container: container,
          child: MedicineEditorScreen(
            key: const ValueKey('edit_existing'),
            existing: magnesium,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final editInput = find.byKey(const Key('medicine_recipient_input'));
      final editNonnaChip = find.byKey(const Key('recipient_chip_nonna'));
      expect(tester.widget<TextField>(editInput).controller!.text, equals('Nonna'));
      expect(tester.widget<ChoiceChip>(editNonnaChip).selected, isTrue);
    });

    // Covers: SPEC-009 AC-2
    testWidgets('shows inline validation error when recipient exceeds 50 characters and saves nothing',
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

      tester.view.physicalSize = const Size(800, 2200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        wrapScreen(
          container: container,
          child: const MedicineEditorScreen(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('medicine_name_input')), 'ValidMed');
      await tester.enterText(find.byKey(const Key('medicine_recipient_input')), 'X' * 51);
      await tester.tap(find.byKey(const Key('save_medicine_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('editor_validation_error')), findsOneWidget);
      expect(await container.read(medicineRepositoryProvider).getAllMedicines(), isEmpty);
    });
  });
}
