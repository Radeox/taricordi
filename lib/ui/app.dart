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
import 'package:taricordi/ui/widgets/ambient_cloud_background.dart';
import 'package:taricordi/ui/widgets/floating_glass_nav_bar.dart';

class TaricordiApp extends ConsumerStatefulWidget {
  const TaricordiApp({super.key});

  @override
  ConsumerState<TaricordiApp> createState() => _TaricordiAppState();
}

class _TaricordiAppState extends ConsumerState<TaricordiApp> with WidgetsBindingObserver {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  StreamSubscription<ActiveReminderEvent>? _reminderSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final coordinator = ref.read(reminderCoordinatorProvider);
    _reminderSub = coordinator.activeReminderStream.listen(_onActiveReminder);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(reminderHealthProvider);
    }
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
    WidgetsBinding.instance.removeObserver(this);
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

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: ref.read(activeTabIndexProvider));
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _animateToPage(int index) {
    if (!_pageController.hasClients) return;
    final currentPage = _pageController.page?.round();
    if (currentPage == index) return;
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = ref.watch(activeTabIndexProvider);

    ref.listen<int>(activeTabIndexProvider, (prev, next) {
      if (prev != next) {
        _animateToPage(next);
      }
    });

    return AmbientCloudBackground(
      child: Scaffold(
        extendBody: true,
        body: RepaintBoundary(
          child: PageView(
            controller: _pageController,
            physics: const BouncingScrollPhysics(),
            onPageChanged: (idx) {
              if (ref.read(activeTabIndexProvider) != idx) {
                ref.read(activeTabIndexProvider.notifier).state = idx;
              }
            },
            children: const [
              RepaintBoundary(child: SettingsScreen()),
              RepaintBoundary(child: CalendarScreen()),
              RepaintBoundary(child: MedicinesScreen()),
            ],
          ),
        ),
        bottomNavigationBar: FloatingGlassNavBar(
          currentIndex: currentIndex,
          onTap: (idx) {
            ref.read(activeTabIndexProvider.notifier).state = idx;
          },
        ),
      ),
    );
  }
}
