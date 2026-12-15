import 'dart:io';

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
import 'package:taricordi/ui/screens/medicines_screen.dart';
import 'package:taricordi/ui/theme/liquid_glass_theme.dart';
import 'package:taricordi/ui/widgets/glass_surface.dart';

void main() {
  group('SPEC-008 AC-4: Flutter UI performance optimizations', () {
    // Covers: SPEC-008 AC-4
    testWidgets('MedicinesScreen uses lazy CustomScrollView/SliverList and avoids Material Chip for paused badge', (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final medRepo = MedicineRepository(db);
      final medId = await medRepo.createMedicine(
        MedicineDraft(
          name: 'PausedMed',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
          isPaused: true,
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
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            theme: LiquidGlassTheme.light(),
            home: const Scaffold(body: MedicinesScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(Key('medicine_card_$medId')), findsOneWidget);
      expect(find.byType(CustomScrollView), findsOneWidget);
      expect(find.byType(SliverList), findsOneWidget);
      expect(
        find.byType(Chip),
        findsNothing,
        reason: 'Paused badge must use lightweight DecoratedBox pill instead of Material Chip',
      );
      expect(find.text('Paused'), findsOneWidget);
    });

    // Covers: SPEC-008 AC-4
    test('lowStockMedicinesProvider derives low-stock items and CalendarScreen uses it with scoped rebuilds', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final medRepo = MedicineRepository(db);

      await medRepo.createMedicine(
        MedicineDraft(
          name: 'LowStockMed',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
          trackStock: true,
          stockQuantity: 2.0,
          lowStockThreshold: 5.0,
        ),
        const [DoseSlotDraft(hour: 8, minute: 0, quantity: 1.0)],
      );
      await medRepo.createMedicine(
        MedicineDraft(
          name: 'PlentyStockMed',
          unit: MeasurementUnit.pills,
          recurrenceType: RecurrenceType.daily,
          startAt: DateTime(2026, 6, 1, 0, 0),
          trackStock: true,
          stockQuantity: 30.0,
          lowStockThreshold: 5.0,
        ),
        const [DoseSlotDraft(hour: 8, minute: 0, quantity: 1.0)],
      );

      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          alarmPlatformGatewayProvider.overrideWithValue(FakeAlarmPlatformGateway()),
          clockProvider.overrideWithValue(() => DateTime(2026, 6, 1, 9, 0)),
        ],
      );
      addTearDown(container.dispose);

      await container.read(medicinesStreamProvider.future);
      final lowStock = container.read(lowStockMedicinesProvider);
      expect(lowStock.length, 1);
      expect(lowStock.first.$1.medicine.name, 'LowStockMed');

      final calendarSrc = File('lib/ui/screens/calendar_screen.dart').readAsStringSync();
      expect(calendarSrc, contains('lowStockMedicinesProvider'));
      expect(calendarSrc, contains('class _ResolvedDosesSection extends StatefulWidget'));
      expect(calendarSrc, isNot(contains('MediaQuery.of(')));
    });

    // Covers: SPEC-008 AC-4
    testWidgets('GlassSurface renders a single DecoratedBox layer without nested DecoratedBox', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: LiquidGlassTheme.light(),
          home: const Scaffold(
            body: GlassSurface(
              padding: EdgeInsets.all(12),
              child: Text('Hello'),
            ),
          ),
        ),
      );

      final decoratedBoxes = find.descendant(
        of: find.byType(GlassSurface),
        matching: find.byType(DecoratedBox),
      );
      expect(
        decoratedBoxes,
        findsOneWidget,
        reason: 'GlassSurface must combine shadow, fill/gradient, border, and borderRadius in one BoxDecoration',
      );
    });

    // Covers: SPEC-008 AC-4
    test('_AmbientCloudPainter reuses instance-level Paint objects instead of allocating per blob', () {
      final painterSrc = File('lib/ui/widgets/ambient_cloud_background.dart').readAsStringSync();
      final paintMethodStart = painterSrc.indexOf('void paint(Canvas canvas, Size size)');
      expect(paintMethodStart, greaterThan(-1));
      final paintMethodBody = painterSrc.substring(paintMethodStart);

      expect(
        paintMethodBody,
        isNot(contains('Paint()')),
        reason: '_AmbientCloudPainter.paint must reuse instance-level Paint fields',
      );
    });
  });
}
