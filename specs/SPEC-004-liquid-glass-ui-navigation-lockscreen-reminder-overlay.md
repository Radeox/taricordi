---
id: SPEC-004
title: "Liquid Glass UI, Navigation & Lockscreen Reminder Overlay"
status: completed
depends_on:
  - SPEC-003
supersedes: null
refs:
  - specs/SPEC-001-project-bootstrap-core-domain-models-local-database.md
  - specs/SPEC-002-recurrence-schedule-engine-stock-tracking.md
  - specs/SPEC-003-android-alarm-lockscreen-popup-notification-engine.md
created_at: 2026-12-10
completed_at: 2026-12-10
test_files:
  - tests/calendar_screen_test.dart
  - tests/lockscreen_reminder_screen_test.dart
  - tests/medicines_flow_test.dart
  - tests/navigation_and_theme_test.dart
  - tests/settings_screen_test.dart
---



# SPEC-004: Liquid Glass UI, Navigation & Lockscreen Reminder Overlay

## 1. Context & Motivation (Why)

`SPEC-001` through `SPEC-003` deliver the complete local database, recurrence & stock engine, and Android exact alarm/notification infrastructure. `SPEC-004` delivers the complete user-facing Flutter UI for **Taricordi** in a **Liquid Glass** aesthetic (both Light and Dark modes, auto-following system and switchable in Settings) with English and Italian localization.

The layout mirrors the proven medication-tracking workflows (daily/historical calendar, medicine management with stock & refill alerts, full-screen lockscreen reminder popup) while presenting them through a clean 3-tab floating glass bottom navigation bar with **Calendar** on the left, **Medicines** in the center, and **Settings** on the right.

## 2. Requirements & Behavior (What)

### 2.1 Functional Requirements

- **REQ-1 (Liquid Glass Design System, Theme & Locale Binding)**:
  - The app MUST provide a reusable `GlassSurface` widget rendering a frosted liquid glass surface (`ClipRRect` + `BackdropFilter(ImageFilter.blur)` + translucent tint + specular border + subtle shadow) with distinct tokens for `Brightness.light` and `Brightness.dark`.
  - `TaricordiApp` MUST watch `SettingsRepository.watchSettings()` via Riverpod and bind:
    - `MaterialApp.themeMode` to `ThemePreference` (`system` -> `ThemeMode.system`, `light` -> `ThemeMode.light`, `dark` -> `ThemeMode.dark`).
    - `MaterialApp.locale` to `LocalePreference` (`system` -> `null`, `en` -> `Locale('en')`, `it` -> `Locale('it')`).
  - All user-visible strings across all screens MUST be localized in both `lib/l10n/app_en.arb` and `lib/l10n/app_it.arb`.

- **REQ-2 (Floating Bottom Navigation Bar & 3-Tab Shell)**:
  - `HomeShell` MUST display a floating pill-shaped `FloatingGlassNavBar` anchored above the bottom safe area with exactly 3 tabs in this order:
    1. Index `0` (Left): **Calendar / Today** (`CalendarScreen`)
    2. Index `1` (Center): **Medicines** (`MedicinesScreen`)
    3. Index `2` (Right): **Settings** (`SettingsScreen`)
  - Initial selected tab MUST be Index `0` (Calendar / Today).
  - Switching tabs MUST preserve scroll/selected-date state within the session.

- **REQ-3 (Calendar / Today Screen — Past, Present & Future Doses)**:
  - `CalendarScreen` MUST display a 7-day week strip (`Mon..Sun`) highlighting the selected date, with previous/next week navigation and a calendar date-picker button to jump to any past or future date (plus a "Today" jump button when viewing a date other than today).
  - When any tracked medicine has `StockStatus.isLowStock == true`, `CalendarScreen` MUST display a low-stock alert card showing remaining stock, `estimatedDaysRemaining` (when non-null), and a **Refill** button that opens a refill dialog calling `StockService.refillStock`.
  - Pending and delayed doses for the selected date MUST be grouped by `effectiveDueAt` (`ScheduleEngine.groupByEffectiveTime`) and display medicine icon, name, quantity + localized/custom unit, overdue indicator when `isOverdue == true`, a quick-confirm action, and a tap-to-open dose action bottom sheet (**Confirm**, **Skip**, **Delay** with default + `10m / 30m / 1h` presets, optional note).
  - Resolved doses (`taken` and `skipped`) for the selected date MUST appear in a collapsible **Resolved** section with tap-to-undo (`DoseActionService.undoDoseAction`).
  - Every dose action from `CalendarScreen` MUST invoke `ReminderCoordinator.resyncNextAlarm()`.

- **REQ-4 (Medicines Screen, Details & Create/Edit Form)**:
  - `MedicinesScreen` MUST display a top device-health warning banner whenever `!ReminderHealthStatus.isFullyReady` (showing `resolvedCount` of `totalChecks` and navigating to Settings on tap).
  - `MedicinesScreen` MUST list all medicines sorted alphabetically, showing icon, name, localized recurrence + slot times summary, paused badge when `isPaused == true`, and remaining stock badge (highlighted when `isLowStock == true`), plus an **Add Medicine** button.
  - Tapping a medicine MUST open `MedicineDetailScreen` displaying name/notes, stock summary with **Refill** action, schedule summary with **Edit** button, **Pause / Resume** toggle (`MedicineRepository.setPaused` + `resyncNextAlarm`), and **Delete** action with confirmation dialog (`MedicineRepository.deleteMedicine` + `resyncNextAlarm`).
  - `MedicineEditorScreen` MUST support creating and editing a medicine with:
    - Name, `MedicineIcon`, `MeasurementUnit` (standard list + required custom text input when `MeasurementUnit.custom` is chosen), optional notes.
    - `RecurrenceType` (`daily`, `everyXDays` with interval input, `specificWeekdays` with Mon–Sun chips, `monthly` with day-of-month `1..31`).
    - Start date/time (required) and optional End date/time.
    - Dynamic list of `1..N` `DoseScheduleSlot` entries (time + quantity) with add/remove controls.
    - Optional stock tracking toggle (`trackStock`) with `stockQuantity` and optional `lowStockThreshold`.
  - Validation failures (`DomainValidationException`) MUST display clear inline error messages on the form without discarding entered values; successful save MUST persist and call `ReminderCoordinator.resyncNextAlarm()`.

- **REQ-5 (Settings Screen)**:
  - `SettingsScreen` MUST allow configuring and immediately persisting all `AppSettings` fields:
    - **Reminder Mode**: `Lockscreen Popup` (`lockscreenPopup`) vs `Standard Notification` (`notification`).
    - **Default Delay Duration**: `defaultDelayMinutes` (`1..1440`, with quick presets `10m / 15m / 30m / 60m` + custom input).
    - **Auto Re-Remind Interval**: `reRemindIntervalMinutes` (`1..1440`, default `15m`) for dismissed popups / swiped notifications.
    - **Theme**: `System` / `Light` / `Dark`.
    - **Language**: `System` / `English` / `Italiano`.
  - `SettingsScreen` MUST include a **Reminder Permissions & Device Health** section displaying each requirement from `ReminderHealthService.checkHealth()` with granted/missing status and a button calling `AlarmPlatformGateway.openPermissionSettings(permission)`.

- **REQ-6 (Lockscreen Reminder Popup Screen)**:
  - `TaricordiApp` MUST listen to `ReminderCoordinator.activeReminderStream` and present `LockscreenReminderScreen` as a full-screen Liquid Glass overlay whenever an `ActiveReminderEvent` arrives.
  - `LockscreenReminderScreen` MUST render:
    - Header with due time, number of due medicines, and a dismiss (`X`) button that calls `ReminderCoordinator.handleActionDismiss(remainingTargets)` and closes the overlay.
    - Each `ActiveReminderItem` showing icon, medicine name, dosage + unit, low-stock banner if `stockStatus.isLowStock == true`, and optional note input.
    - Action buttons for **Skip**, **Confirm**, and **Delay** (using `AppSettings.defaultDelayMinutes`, plus quick preset chips `10m`, `30m`, `1h`), calling the corresponding `ReminderCoordinator` handlers and closing the overlay once all items in the event are handled.

### 2.2 Data Models, Schemas & Contracts

- **Riverpod Providers (`lib/providers/`)**:
  - `appDatabaseProvider`, `medicineRepositoryProvider`, `doseLogRepositoryProvider`, `settingsRepositoryProvider`
  - `scheduleEngineProvider`, `doseActionServiceProvider`, `stockServiceProvider`
  - `alarmPlatformGatewayProvider`, `reminderCoordinatorProvider`, `reminderHealthServiceProvider`
  - `appSettingsStreamProvider`, `medicinesStreamProvider`, `reminderHealthProvider`
- **Key Widget Contracts**:
  - `GlassSurface({required Widget child, BorderRadius? borderRadius, EdgeInsetsGeometry? padding, double blurSigma = 18.0})`
  - `FloatingGlassNavBar({required int currentIndex, required ValueChanged<int> onTap})`
  - `LockscreenReminderScreen({required ActiveReminderEvent event})`
- **Schema Changes**: None.

### 2.3 Edge Cases & Error Handling

- **Empty States**:
  - When no medicines exist, `MedicinesScreen` shows a localized empty-state message with a direct **Add Medicine** call-to-action, and `CalendarScreen` shows a localized "No medications scheduled for this day" state.
- **Invalid Form Submissions**:
  - Submitting `MedicineEditorScreen` with an empty name, `custom` unit with blank label, zero/negative slot quantity, duplicate slot times, or `endAt < startAt` displays a localized inline error message and does NOT close the screen or insert partial rows.
  - Submitting a refill amount `<= 0` or invalid minutes (`<= 0` or `> 1440`) in Settings displays an inline error and keeps previous valid persisted values.
- **Multiple Simultaneous Medicines on Lockscreen**:
  - When an `ActiveReminderEvent` contains `2+` medicines due at the same minute, `LockscreenReminderScreen` displays all of them in a scrollable list so none overflow on small Android viewports, and supports acting on all remaining items or individual items.
- **Permission Banner Disappears When Resolved**:
  - When `ReminderHealthStatus.isFullyReady == true`, the red warning banner on `MedicinesScreen` is hidden.

## 3. Non-Goals & Boundaries (What NOT to do)

- **No Multi-Profile / Pet Switcher UI**: Single-user only; do NOT render profile badges or profile pickers.
- **No Analytics / Streaks / Progress Tab**: Only the 3 specified tabs (`Calendar`, `Medicines`, `Settings`) exist in the floating bottom bar.
- **No Advertisements or Subscription Paywalls**: Zero ad SDKs or sponsored banners.
- **No iOS Cupertino-Specific Platform Code**: Standard Flutter widgets + `BackdropFilter` targeting Android.

## 4. Acceptance Criteria

- **AC-1** (covers REQ-1, REQ-2): Given `TaricordiApp` launched with an in-memory database and `FakeAlarmPlatformGateway`, when rendered, then `FloatingGlassNavBar` displays 3 tabs in exact order `[Calendar, Medicines, Settings]` with Calendar active by default, and tapping each tab switches to `CalendarScreen`, `MedicinesScreen`, and `SettingsScreen` respectively.
- **AC-2** (covers REQ-1, REQ-5): Given `SettingsScreen`, when the user switches Theme from `System` to `Dark` (and `Light`) and switches Language from `English` to `Italiano`, then `SettingsRepository` persists the changes and the `MaterialApp` updates `themeMode` and renders Italian localized strings (e.g., `"Oggi"`, `"Farmaci"`, `"Impostazioni"`).
- **AC-3** (covers REQ-3): Given a daily medicine at `19:30` with `trackStock: true`, `stockQuantity: 2.0`, `lowStockThreshold: 5.0`, when viewing `CalendarScreen` on today's date, then the low-stock banner is displayed, the `19:30` group card is visible, tapping quick-confirm logs the dose as `taken`, moves it into the **Resolved** section, decrements stock to `1.0`, and triggers `resyncNextAlarm`.
- **AC-4** (covers REQ-3): Given `CalendarScreen`, when navigating to a future date (next week) or past date, then doses projected for that selected date are displayed; when opening **Refill** from the low-stock banner and entering `30`, then `stockQuantity` increases by `30`.
- **AC-5** (covers REQ-4): Given `MedicinesScreen`, when tapping **Add Medicine**, filling in name `"Atenololo"`, unit `custom` (`"fiala"`), `everyXDays` (`3`), two slots (`08:00` qty `1`, `19:30` qty `2`), and saving, then `"Atenololo"` appears in `MedicinesScreen`, is persisted in `MedicineRepository`, and `resyncNextAlarm` is called.
- **AC-6** (covers REQ-4): Given `MedicineEditorScreen`, when submitting with an empty name or `custom` unit with blank custom label, then a validation error is displayed, the form remains open, and zero medicines are created.
- **AC-7** (covers REQ-4): Given `MedicineDetailScreen` for an existing medicine, when toggling **Pause**, the medicine's `isPaused` becomes `true` and `resyncNextAlarm` is called; when tapping **Delete** and confirming the dialog, the medicine is deleted and removed from `MedicinesScreen`.
- **AC-8** (covers REQ-5): Given `SettingsScreen`, when toggling Reminder Mode to `Standard Notification`, changing `defaultDelayMinutes` to `20`, and changing `reRemindIntervalMinutes` to `10`, then all three values are persisted in `SettingsRepository`; when `ReminderHealthStatus` has missing permissions, `MedicinesScreen` displays the warning banner and tapping a missing permission in `SettingsScreen` invokes `gateway.openPermissionSettings`.
- **AC-9** (covers REQ-6): Given an active `ActiveReminderEvent` with 2 simultaneous medicines emitted on `ReminderCoordinator.activeReminderStream`, when `LockscreenReminderScreen` is displayed, then both medicines are shown; tapping **Confirm** marks them `taken` and closes the overlay; tapping **Delay** (`10m` chip) delays them by `10` minutes and closes the overlay; tapping **Dismiss (`X`)** invokes `handleActionDismiss` (re-arming after `reRemindIntervalMinutes`) and closes the overlay.

## 5. Verification & Test Strategy

- **Test Levels**:
  - Flutter widget & integration tests using `ProviderScope` overrides with real in-memory SQLite (`AppDatabase(NativeDatabase.memory())`) and `FakeAlarmPlatformGateway`.
- **Target Test Files**:
  - `tests/navigation_and_theme_test.dart` (AC-1, AC-2)
  - `tests/calendar_screen_test.dart` (AC-3, AC-4)
  - `tests/medicines_flow_test.dart` (AC-5, AC-6, AC-7)
  - `tests/settings_screen_test.dart` (AC-2, AC-8)
  - `tests/lockscreen_reminder_screen_test.dart` (AC-9)
- **Mocks / Fixtures Needed**:
  - Real in-memory SQLite (`NativeDatabase.memory()`) + `FakeAlarmPlatformGateway`.
- **Test Runner Command**:
  - `docker compose run --rm flutter flutter test tests/`
