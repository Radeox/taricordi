import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taricordi/data/database/app_database.dart';
import 'package:taricordi/data/repositories/medicine_repository.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/models.dart';
import 'package:taricordi/l10n/generated/app_localizations.dart';
import 'package:taricordi/providers/app_providers.dart';
import 'package:taricordi/services/alarm_platform_gateway.dart';
import 'package:taricordi/ui/screens/calendar_screen.dart';
import 'package:taricordi/ui/screens/medicine_detail_screen.dart';
import 'package:taricordi/ui/screens/medicine_editor_screen.dart';
import 'package:taricordi/ui/theme/liquid_glass_theme.dart';

void main() {
  const edgeToEdgeMediaQuery = MediaQueryData(
    size: Size(400, 840),
    padding: EdgeInsets.only(top: 48, bottom: 34),
    viewPadding: EdgeInsets.only(top: 48, bottom: 34),
  );

  group('SPEC-008 AC-3: Edge-to-edge bottom inset handling', () {
    // Covers: SPEC-008 AC-3
    testWidgets('MedicineDetailScreen applies bottom safe-area inset protection', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final medRepo = MedicineRepository(db);
      final medId = await medRepo.createMedicine(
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
            alarmPlatformGatewayProvider.overrideWithValue(FakeAlarmPlatformGateway()),
            clockProvider.overrideWithValue(() => DateTime(2026, 6, 1, 9, 0)),
          ],
          child: MediaQuery(
            data: edgeToEdgeMediaQuery,
            child: MaterialApp(
              useInheritedMediaQuery: true,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('en'),
              theme: LiquidGlassTheme.light(),
              home: MedicineDetailScreen(medicineId: medId),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final listViewFinder = find.byType(ListView);
      expect(listViewFinder, findsOneWidget);
      final listView = tester.widget<ListView>(listViewFinder);
      final hasSafeArea = find.ancestor(of: listViewFinder, matching: find.byType(SafeArea)).evaluate().isNotEmpty;
      final resolvedPadding = listView.padding?.resolve(TextDirection.ltr) ?? EdgeInsets.zero;

      expect(
        hasSafeArea || resolvedPadding.bottom >= 16 + 34,
        isTrue,
        reason: 'MedicineDetailScreen must protect bottom content from 34px navigation bar inset',
      );
    });

    // Covers: SPEC-008 AC-3
    testWidgets('MedicineEditorScreen applies bottom safe-area inset protection', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            alarmPlatformGatewayProvider.overrideWithValue(FakeAlarmPlatformGateway()),
            clockProvider.overrideWithValue(() => DateTime(2026, 6, 1, 9, 0)),
          ],
          child: MediaQuery(
            data: edgeToEdgeMediaQuery,
            child: MaterialApp(
              useInheritedMediaQuery: true,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('en'),
              theme: LiquidGlassTheme.light(),
              home: const MedicineEditorScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final scrollFinder = find.byType(SingleChildScrollView);
      expect(scrollFinder, findsOneWidget);
      final scrollView = tester.widget<SingleChildScrollView>(scrollFinder);
      final hasSafeArea = find.ancestor(of: scrollFinder, matching: find.byType(SafeArea)).evaluate().isNotEmpty;
      final resolvedPadding = scrollView.padding?.resolve(TextDirection.ltr) ?? EdgeInsets.zero;

      expect(
        hasSafeArea || resolvedPadding.bottom >= 16 + 34,
        isTrue,
        reason: 'MedicineEditorScreen must protect bottom actions from 34px navigation bar inset',
      );
    });

    // Covers: SPEC-008 AC-3
    testWidgets('CalendarScreen dose-note bottom sheet clears navigation bar and soft keyboard', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final medRepo = MedicineRepository(db);
      await medRepo.createMedicine(
        MedicineDraft(
          name: 'Vitamin D',
          unit: MeasurementUnit.drops,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
        ),
        const [DoseSlotDraft(hour: 8, minute: 0, quantity: 2.0)],
      );

      Future<void> pumpWithMediaQuery(MediaQueryData mq) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appDatabaseProvider.overrideWithValue(db),
              alarmPlatformGatewayProvider.overrideWithValue(FakeAlarmPlatformGateway()),
              clockProvider.overrideWithValue(() => DateTime(2026, 6, 1, 9, 0)),
              selectedDateProvider.overrideWith((ref) => DateTime(2026, 6, 1)),
            ],
            child: MediaQuery(
              data: mq,
              child: MaterialApp(
                useInheritedMediaQuery: true,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                locale: const Locale('en'),
                theme: LiquidGlassTheme.light(),
                home: const Scaffold(body: CalendarScreen()),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      // Case 1: Keyboard closed, 34px navigation bar inset present
      await pumpWithMediaQuery(edgeToEdgeMediaQuery);
      await tester.tap(find.text('Vitamin D').first);
      await tester.pumpAndSettle();

      final noteFieldFinder = find.byType(TextField);
      expect(noteFieldFinder, findsOneWidget);
      final sheetPaddingWidgets = find
          .ancestor(of: noteFieldFinder, matching: find.byType(Padding))
          .evaluate()
          .map((e) => e.widget as Padding)
          .toList();
      final hasBottomNavClearance = sheetPaddingWidgets.any(
        (p) => p.padding.resolve(TextDirection.ltr).bottom >= 20 + 34,
      );
      expect(
        hasBottomNavClearance,
        isTrue,
        reason: 'Bottom sheet must clear 34px navigation bar inset when keyboard is closed',
      );

      // Dismiss sheet
      Navigator.of(tester.element(noteFieldFinder)).pop();
      await tester.pumpAndSettle();

      // Case 2: Keyboard open (viewInsets.bottom = 280 > viewPadding.bottom = 34)
      await pumpWithMediaQuery(
        edgeToEdgeMediaQuery.copyWith(
          viewInsets: const EdgeInsets.only(bottom: 280),
        ),
      );
      await tester.tap(find.text('Vitamin D').first);
      await tester.pumpAndSettle();

      final noteFieldOpen = find.byType(TextField);
      expect(noteFieldOpen, findsOneWidget);
      final openPaddingWidgets = find
          .ancestor(of: noteFieldOpen, matching: find.byType(Padding))
          .evaluate()
          .map((e) => e.widget as Padding)
          .toList();
      final hasKeyboardClearance = openPaddingWidgets.any(
        (p) => p.padding.resolve(TextDirection.ltr).bottom >= 20 + 280,
      );
      expect(
        hasKeyboardClearance,
        isTrue,
        reason: 'Bottom sheet must clear 280px soft keyboard inset when keyboard is open',
      );
    });
  });
}
