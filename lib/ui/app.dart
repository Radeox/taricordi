import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taricordi/domain/alarm_models.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/models.dart';
import 'package:taricordi/l10n/generated/app_localizations.dart';
import 'package:taricordi/providers/app_providers.dart';
import 'package:taricordi/services/alarm_platform_gateway.dart';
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
  AlarmPlatformGateway? _gateway;
  Route<void>? _activeLockscreenRoute;
  int? _activeLockscreenNotificationId;
  List<String>? _activeLockscreenDoseKeys;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final coordinator = ref.read(reminderCoordinatorProvider);
    _gateway = ref.read(alarmPlatformGatewayProvider);
    _reminderSub = coordinator.activeReminderStream.listen(_onActiveReminder);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_bootstrapPlatformBridge());
    });
  }

  Future<void> _bootstrapPlatformBridge() async {
    final coordinator = ref.read(reminderCoordinatorProvider);
    final gateway = _gateway;
    if (gateway == null) return;

    await gateway.bindHandlers(
      onAlarmTriggered: (payload, {required alreadyNotified}) async {
        final now = ref.read(clockProvider)();
        await coordinator.handleAlarmTriggered(
          payload,
          now: now,
          alreadyNotified: alreadyNotified,
        );
        if (mounted) {
          ref.read(calendarRefreshTickProvider.notifier).state++;
        }
      },
      onNotificationAction: (action, notificationId, payload, {actedAt}) async {
        final now = actedAt ?? ref.read(clockProvider)();
        await coordinator.handlePlatformNotificationAction(
          action,
          notificationId,
          payload,
          now: now,
        );
        if (mounted) {
          ref.read(calendarRefreshTickProvider.notifier).state++;
        }
      },
      onSystemResync: () async {
        final now = ref.read(clockProvider)();
        await coordinator.handleSystemResync(now: now);
      },
    );

    if (mounted) {
      await coordinator.resyncNextAlarm(now: ref.read(clockProvider)());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(reminderHealthProvider);
      ref.read(calendarRefreshTickProvider.notifier).state++;
      unawaited(
        ref.read(reminderCoordinatorProvider).resyncNextAlarm(now: ref.read(clockProvider)()),
      );
    }
  }

  List<String> _doseKeysFor(ActiveReminderEvent event) {
    return event.items
        .map((i) => '${i.dose.medicine.id}:${i.dose.scheduledAt.toUtc().millisecondsSinceEpoch}')
        .toList(growable: false);
  }

  bool _sameKeys(List<String>? a, List<String> b) {
    if (a == null || a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  void _onActiveReminder(ActiveReminderEvent event) {
    final nav = _navigatorKey.currentState;
    if (nav == null) return;

    final newKeys = _doseKeysFor(event);
    final existingRoute = _activeLockscreenRoute;
    final hasActiveRoute = existingRoute != null && existingRoute.isActive;

    if (hasActiveRoute &&
        _activeLockscreenNotificationId == event.notificationId &&
        _sameKeys(_activeLockscreenDoseKeys, newKeys)) {
      return;
    }

    final previousNotificationId = _activeLockscreenNotificationId;
    if (hasActiveRoute &&
        previousNotificationId != null &&
        previousNotificationId != event.notificationId) {
      unawaited(_gateway?.cancelNotification(previousNotificationId));
    }

    final newRoute = MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => LockscreenReminderScreen(event: event),
    );

    _activeLockscreenRoute = newRoute;
    _activeLockscreenNotificationId = event.notificationId;
    _activeLockscreenDoseKeys = newKeys;

    final Future<void> routeFuture;
    if (hasActiveRoute) {
      if (existingRoute.isCurrent) {
        routeFuture = nav.pushReplacement<void, void>(newRoute);
      } else {
        nav.removeRoute(existingRoute);
        routeFuture = nav.push<void>(newRoute);
      }
    } else {
      routeFuture = nav.push<void>(newRoute);
    }

    routeFuture.whenComplete(() {
      if (identical(_activeLockscreenRoute, newRoute)) {
        _activeLockscreenRoute = null;
        _activeLockscreenNotificationId = null;
        _activeLockscreenDoseKeys = null;
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _gateway?.unbindHandlers();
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
