import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taricordi/data/database/app_database.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/providers/app_providers.dart';
import 'package:taricordi/services/alarm_platform_gateway.dart';
import 'package:taricordi/ui/app.dart';
import 'package:taricordi/ui/screens/calendar_screen.dart';
import 'package:taricordi/ui/screens/medicines_screen.dart';
import 'package:taricordi/ui/screens/settings_screen.dart';
import 'package:taricordi/ui/widgets/floating_glass_nav_bar.dart';

void main() {
  group('SPEC-004 Navigation, Theme & Locale', () {
    // Covers: SPEC-004 AC-1
    testWidgets('FloatingGlassNavBar renders 3 tabs [Calendar, Medicines, Settings] and switches screens',
        (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      final gateway = FakeAlarmPlatformGateway();
      addTearDown(db.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            alarmPlatformGatewayProvider.overrideWithValue(gateway),
            clockProvider.overrideWithValue(() => DateTime(2026, 6, 1, 10, 0)),
          ],
          child: const TaricordiApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(FloatingGlassNavBar), findsOneWidget);
      expect(find.byType(CalendarScreen), findsOneWidget);

      // Verify exact horizontal order: Settings (left) < Calendar (center) < Medicines (right)
      final setX = tester.getCenter(find.byKey(const Key('nav_tab_settings'))).dx;
      final calX = tester.getCenter(find.byKey(const Key('nav_tab_calendar'))).dx;
      final medX = tester.getCenter(find.byKey(const Key('nav_tab_medicines'))).dx;
      expect(setX, lessThan(calX));
      expect(calX, lessThan(medX));

      await tester.tap(find.byKey(const Key('nav_tab_medicines')));
      await tester.pumpAndSettle();
      expect(find.byType(MedicinesScreen), findsOneWidget);

      await tester.tap(find.byKey(const Key('nav_tab_settings')));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);

      await tester.tap(find.byKey(const Key('nav_tab_calendar')));
      await tester.pumpAndSettle();
      expect(find.byType(CalendarScreen), findsOneWidget);
    });

    // Covers: SPEC-004 AC-2
    testWidgets('switching theme and language in Settings updates MaterialApp and persists settings',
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

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TaricordiApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('nav_tab_settings')));
      await tester.pumpAndSettle();

      // Switch Theme to Dark
      await tester.tap(find.byKey(const Key('theme_dark')));
      await tester.pumpAndSettle();
      var materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(materialApp.themeMode, equals(ThemeMode.dark));

      // Switch Theme to Light
      await tester.tap(find.byKey(const Key('theme_light')));
      await tester.pumpAndSettle();
      materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(materialApp.themeMode, equals(ThemeMode.light));

      // Switch Language to Italiano
      await tester.tap(find.byKey(const Key('locale_it')));
      await tester.pumpAndSettle();

      expect(find.text('Oggi'), findsWidgets);
      expect(find.text('Farmaci'), findsWidgets);
      expect(find.text('Impostazioni'), findsWidgets);

      final saved = await container.read(settingsRepositoryProvider).getSettings();
      expect(saved.themePreference, equals(ThemePreference.light));
      expect(saved.localePreference, equals(LocalePreference.it));
    });
  });
}
