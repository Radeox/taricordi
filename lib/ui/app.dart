import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taricordi/domain/alarm_models.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/models.dart';
import 'package:taricordi/l10n/generated/app_localizations.dart';
import 'package:taricordi/providers/app_providers.dart';
import 'package:taricordi/ui/screens/calendar_screen.dart';
import 'package:taricordi/ui/screens/lockscreen_reminder_screen.dart';
import 'package:taricordi/ui/screens/medicines_screen.dart';
import 'package:taricordi/ui/screens/settings_screen.dart';
import 'package:taricordi/ui/theme/liquid_glass_theme.dart';
import 'package:taricordi/ui/widgets/floating_glass_nav_bar.dart';

class TaricordiApp extends ConsumerStatefulWidget {
  const TaricordiApp({super.key});

  @override
  ConsumerState<TaricordiApp> createState() => _TaricordiAppState();
}

class _TaricordiAppState extends ConsumerState<TaricordiApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  StreamSubscription<ActiveReminderEvent>? _reminderSub;

  @override
  void initState() {
    super.initState();
    final coordinator = ref.read(reminderCoordinatorProvider);
    _reminderSub = coordinator.activeReminderStream.listen(_onActiveReminder);
  }

  void _onActiveReminder(ActiveReminderEvent event) {
    final nav = _navigatorKey.currentState;
    if (nav == null) return;
    nav.push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => LockscreenReminderScreen(event: event),
      ),
    );
  }

  @override
  void dispose() {
    _reminderSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsStreamProvider).valueOrNull ?? const AppSettings();

    final themeMode = switch (settings.themePreference) {
      ThemePreference.system => ThemeMode.system,
      ThemePreference.light => ThemeMode.light,
      ThemePreference.dark => ThemeMode.dark,
    };

    final locale = switch (settings.localePreference) {
      LocalePreference.system => null,
      LocalePreference.en => const Locale('en'),
      LocalePreference.it => const Locale('it'),
    };

    return MaterialApp(
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: locale,
      themeMode: themeMode,
      theme: LiquidGlassTheme.light(),
      darkTheme: LiquidGlassTheme.dark(),
      home: const HomeShell(),
    );
  }
}

class HomeShell extends ConsumerWidget {
  const HomeShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = ref.watch(activeTabIndexProvider);

    return Container(
      decoration: LiquidGlassTheme.backgroundDecoration(Theme.of(context).brightness),
      child: Scaffold(
        extendBody: true,
        body: IndexedStack(
          index: currentIndex,
          children: const [
            CalendarScreen(),
            MedicinesScreen(),
            SettingsScreen(),
          ],
        ),
        bottomNavigationBar: FloatingGlassNavBar(
          currentIndex: currentIndex,
          onTap: (idx) => ref.read(activeTabIndexProvider.notifier).state = idx,
        ),
      ),
    );
  }
}
