---
id: SPEC-008
title: "Flutter 3.50 & AGP 9 Upgrade, Edge-to-Edge, UI Performance & Reliable Fullscreen Alarms"
status: completed
depends_on:
  - SPEC-007
supersedes: null
refs:
  - specs/SPEC-003-android-alarm-lockscreen-popup-notification-engine.md
  - specs/SPEC-004-liquid-glass-ui-navigation-lockscreen-reminder-overlay.md
  - specs/SPEC-006-single-active-alarm-popup-overduedelayed-alarm-merging.md
created_at: 2026-12-15
completed_at: 2026-12-15
test_files:
  - tests/edge_to_edge_insets_test.dart
  - tests/reliable_fullscreen_alarm_test.dart
  - tests/toolchain_and_edge_to_edge_contract_test.dart
  - tests/ui_performance_optimizations_test.dart
---



# SPEC-008: Flutter 3.50 & AGP 9 Upgrade, Edge-to-Edge, UI Performance & Reliable Fullscreen Alarms

## 1. Context & Motivation (Why)

Following release `1.1.3+7` on Google Play Console, four concrete quality and reliability gaps need to be resolved together:

1. **Google Play Console — Deprecated Android 15 Edge-to-Edge Window APIs**: Play Console reports calls to `android.view.Window.setStatusBarColor`, `setNavigationBarColor`, and `setNavigationBarDividerColor` from `io.flutter.plugin.platform.e.a` (`PlatformPlugin`) and Flutter's Android embedding. Taricordi's own code has zero direct calls to these APIs; the calls originate from Flutter `3.29.3`'s Android embedding, which Flutter fixed in `3.44.0+`.
2. **Google Play Console — R8 Memory & Performance Optimization (AGP 9.0+)**: Play Console recommends upgrading Android Gradle Plugin (AGP) to `9.0` or higher (currently `8.7.0` with Gradle `8.10.2`). AGP `9.0+` requires Gradle `9.1+`, JDK `17+`, and Flutter `3.47+`. Upgrading the toolchain to Flutter `3.50.3` and AGP `9.0.1+` resolves both Play Console warnings in one coherent toolchain update.
3. **Google Play Console — Edge-to-Edge Backward Compatibility & Inset Coverage**: `MainActivity` currently extends `FlutterActivity` without calling `enableEdgeToEdge()`, `main.dart` does not invoke `SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge)`, and three UI surfaces (`MedicineDetailScreen`, `MedicineEditorScreen`, and the dose-note bottom sheet in `CalendarScreen`) lack bottom system-bar inset padding.
4. **Flutter UI Performance Best Practices (`docs.flutter.dev/perf/best-practices`)**: Auditing `lib/` against Flutter's official performance guide identified eager `ListView` + `Column` construction in `MedicinesScreen`, redundant `lowStockItems` computation and full-screen `setState()` rebuilds in `CalendarScreen`, double-layered `DecoratedBox` + `Container` nesting in `GlassSurface`, per-tick `Paint` allocations in `_AmbientCloudPainter`, `MediaQuery.of(context)` instead of `MediaQuery.viewInsetsOf`/`viewPaddingOf`, and a Material `Chip` badge on medicine cards.
5. **Unreliable Fullscreen Alarm Popup When Unlocked**: When `ReminderMode.lockscreenPopup` is active and the phone is unlocked, Android intentionally downgrades `Notification.Builder.setFullScreenIntent(...)` to a classic heads-up notification. Because `AlarmHelper.showLockscreenAlarmNotification` never attempts a direct `startActivity(...)` launch during the `AlarmManager.setAlarmClock` Background Activity Launch (BAL) window—and `MainActivity` lacks manifest `showWhenLocked`/`turnScreenOn` attributes and `FLAG_ACTIVITY_CLEAR_TOP | FLAG_ACTIVITY_REORDER_TO_FRONT`—the fullscreen popup frequently fails to surface. Furthermore, persisting the active `reminderMode` natively ensures background triggers and re-reminds strictly honor the user's `lockscreenPopup` vs `notification` setting.

## 2. Requirements & Behavior (What)

### 2.1 Functional Requirements

- **REQ-1**: **Flutter 3.50.3 Toolchain Upgrade Across Docker & CI** —
  - `Dockerfile` MUST replace the unmaintained `ghcr.io/cirruslabs/flutter:3.29.3` base image with a reproducible Debian/Ubuntu-based image that installs JDK `17+`, Android SDK command-line tools (matching `compileSdk = 36`), `libsqlite3-dev`, `sqlite3`, and official Flutter `3.50.3` (`flutter_linux_3.50.3-stable.tar.xz`), with `flutter` on `PATH` and `FLUTTER_ROOT=/sdks/flutter`.
  - `.github/workflows/release.yml` MUST pin `flutter-version: '3.50.3'`.
  - `pubspec.yaml` and `lib/` MUST compile and pass `flutter analyze` and `flutter test tests/` on Flutter `3.50.3` / Dart `3.14.x` with zero errors.

- **REQ-2**: **AGP 9.0+, Gradle 9.1+ & R8 Optimization** —
  - `android/settings.gradle.kts` MUST upgrade `com.android.application` to version `9.0.1` or higher (`>= 9.0.0`).
  - `android/gradle/wrapper/gradle-wrapper.properties` MUST upgrade the Gradle distribution URL to Gradle `9.1.0` or higher (`>= 9.1.0`).
  - `android/gradle.properties` MUST remove legacy `android.enableJetifier=true` (and set AGP 9 compatibility flags such as `android.builtInKotlin` / `android.newDsl` only if required by transitive plugins `path_provider` or `sqlite3_flutter_libs`).
  - `android/app/build.gradle.kts` MUST explicitly configure the `release` build type with `isMinifyEnabled = true`, `isShrinkResources = true`, and `proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")`, with `android/app/proguard-rules.pro` present so release APK/AAB builds succeed cleanly under R8.

- **REQ-3**: **Backward-Compatible Edge-to-Edge & Zero Deprecated Window Color APIs** —
  - `android/app/src/main/kotlin/it/radeox/taricordi/MainActivity.kt` MUST extend `FlutterFragmentActivity` (from `io.flutter.embedding.android.FlutterFragmentActivity`) and invoke `enableEdgeToEdge()` (from `androidx.activity.enableEdgeToEdge`) in `onCreate` before `super.onCreate(savedInstanceState)`.
  - `android/app/build.gradle.kts` MUST declare `implementation("androidx.activity:activity-ktx:1.9.3")` (or compatible `>= 1.8.0`) if required for `enableEdgeToEdge()`.
  - `lib/main.dart` MUST invoke `SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge)` during startup before `runApp(...)`.
  - Neither `lib/` nor `android/` MUST invoke deprecated Android 15 window color APIs (`setStatusBarColor`, `setNavigationBarColor`, `setNavigationBarDividerColor`) or set `windowOptOutEdgeToEdgeEnforcement`.

- **REQ-4**: **Complete Edge-to-Edge UI Inset Handling** —
  - `MedicineDetailScreen` (`lib/ui/screens/medicine_detail_screen.dart`) MUST apply bottom safe-area inset protection (`SafeArea(top: false, ...)` or adding `MediaQuery.paddingOf(context).bottom` to `ListView` bottom padding) so content does not clip under the system navigation bar.
  - `MedicineEditorScreen` (`lib/ui/screens/medicine_editor_screen.dart`) MUST apply bottom safe-area inset protection (`SafeArea(top: false, ...)` or adding `MediaQuery.paddingOf(context).bottom` to `SingleChildScrollView` bottom padding) so Save/Delete actions remain unobstructed above the system navigation bar.
  - The dose-note modal bottom sheet in `CalendarScreen` (`lib/ui/screens/calendar_screen.dart`) MUST pad its bottom edge by at least `max(MediaQuery.viewInsetsOf(ctx).bottom, MediaQuery.viewPaddingOf(ctx).bottom) + 20` (or wrap in `SafeArea(top: false)` + `MediaQuery.viewInsetsOf(ctx).bottom`) so action buttons stay clear of both the soft keyboard and the system navigation bar.

- **REQ-5**: **Flutter Performance — Lazy Lists, Derived Providers & Scoped Rebuilds** —
  - `MedicinesScreen` (`lib/ui/screens/medicines_screen.dart`) MUST replace its eager `ListView(children: [..., Column(children: medicines.map(...).toList())])` with a lazy `CustomScrollView` + `SliverList.builder` (or `ListView.builder`), extracting each medicine item into a dedicated `StatelessWidget` (`_MedicineListCard`), and MUST replace the paused Material `Chip` with a lightweight `DecoratedBox` pill to avoid `Chip`'s potential `saveLayer` allocation.
  - `CalendarScreen` (`lib/ui/screens/calendar_screen.dart`) MUST:
    - Consume low-stock medicines from a derived Riverpod provider (`lowStockMedicinesProvider` in `lib/providers/app_providers.dart`) rather than looping over all medicines inside `CalendarScreen.build()`.
    - Isolate the collapsible resolved-doses section into its own `StatefulWidget` (`_ResolvedDosesSection`) so toggling expand/collapse invokes `setState()` only within that subtree rather than rebuilding the full `CalendarScreen`.
    - Replace `MediaQuery.of(ctx)` with targeted `MediaQuery.viewInsetsOf(ctx)` / `MediaQuery.viewPaddingOf(ctx)`.

- **REQ-6**: **Flutter Performance — Single-Layer GlassSurface & Reusable Painter Paint** —
  - `GlassSurface` (`lib/ui/widgets/glass_surface.dart`) MUST render its background fill/gradient, border, borderRadius, and `boxShadow` in a single `BoxDecoration` (a single `Container` or `DecoratedBox` + `Padding`), eliminating the redundant nested `DecoratedBox` + `Container` pair while keeping zero `BackdropFilter` calls and preserving existing visual styling.
  - `_AmbientCloudPainter` (`lib/ui/widgets/ambient_cloud_background.dart`) MUST reuse instance-level `Paint` objects (`_bgPaint`, `_blobPaint`) across frames instead of allocating a new `Paint()` per blob on every tick.

- **REQ-7**: **Authoritative Native reminderMode Persistence & Strict Mode Enforcement** —
  - `AlarmHelper.kt` MUST persist the active `reminderMode` (`"lockscreenPopup"` or `"notification"`) in `SharedPreferences` (`KEY_REMINDER_MODE`), updating it whenever `scheduleExactAlarm` is called (from the payload's `reminderMode`) and via a new `setReminderMode` method on `MethodChannel('it.radeox.taricordi/alarms')` (`AlarmPlatformGateway.setReminderMode(ReminderMode mode)` called when settings change or during `ReminderCoordinator.resyncNextAlarm`).
  - `AlarmHelper.showNotificationFromPayload(context, payloadJson, attemptDirectLaunch)` MUST resolve the effective mode by preferring the persisted `KEY_REMINDER_MODE` when present, falling back to `parsed.reminderMode`, and defaulting to `"lockscreenPopup"` only if neither is set.
  - When effective mode is `"notification"`, `AlarmHelper` MUST post only `showStandardReminderNotification`—it MUST NOT attach `setFullScreenIntent`, MUST NOT call `context.startActivity(...)`, and `MainActivity` MUST keep `updateLockscreenDisplay(false)`.

- **REQ-8**: **Reliable Fullscreen Popup Launch on Locked & Unlocked Devices** —
  - `android/app/src/main/AndroidManifest.xml` MUST declare `android:showWhenLocked="true"` and `android:turnScreenOn="true"` on `.MainActivity`.
  - `AlarmHelper.showLockscreenAlarmNotification(...)` MUST:
    - Construct `fullScreenIntent` with `Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_REORDER_TO_FRONT`.
    - Set `.setOngoing(true)`, `.setCategory(Notification.CATEGORY_ALARM)`, and `.setFullScreenIntent(fullScreenPi, true)` on the alarm notification.
    - Accept `attemptDirectLaunch: Boolean = false`: when `attemptDirectLaunch` is `true` and `!MainActivity.isForeground`, attempt `context.startActivity(fullScreenIntent)` inside a `try/catch (e: Exception)` block so that during the `AlarmManager.setAlarmClock` BAL window, unlocked devices launch `MainActivity` directly into `LockscreenReminderScreen` instead of downgrading to a heads-up notification, while safely retaining the posted `fullScreenIntent` notification if the OS/OEM blocks direct launch.
  - `TaricordiAlarmReceiver.kt` MUST invoke `AlarmHelper.showNotificationFromPayload(context, triggerResult.displayPayloadJson, attemptDirectLaunch = true)` when `ACTION_ALARM_TRIGGERED` fires in the background (`!MainActivity.isForeground`).

### 2.2 Data Models, Schemas & Contracts

- **Android Build & Toolchain Contracts**:
  - `Dockerfile`: Flutter `3.50.3` (`FLUTTER_ROOT=/sdks/flutter`), JDK `17+`, Android SDK platform `36`.
  - `.github/workflows/release.yml`: `flutter-version: '3.50.3'`.
  - `android/settings.gradle.kts`: `id("com.android.application") version "9.0.1"` (or `>= 9.0.0`).
  - `android/gradle/wrapper/gradle-wrapper.properties`: `gradle-9.1.0-all.zip` (or `>= 9.1.0`).
  - `android/app/proguard-rules.pro`: R8 keep rules for Taricordi native classes / MethodChannel entry points as needed.
- **Native Alarm & Platform Channel Contract (`it.radeox.taricordi/alarms`)**:
  - New optional MethodChannel call: `'setReminderMode'` with argument `{'reminderMode': 'lockscreenPopup' | 'notification'}`.
  - `AlarmPlatformGateway`: adds `Future<void> setReminderMode(ReminderMode mode)` (implemented in `AndroidAlarmPlatformGateway` and `FakeAlarmPlatformGateway`).
  - `AlarmHelper`:
    - `saveReminderMode(context: Context, reminderMode: String)` / `loadReminderMode(context: Context): String?`
    - `resolveEffectiveReminderMode(persistedMode: String?, payloadMode: String?): String` (pure helper testable in JVM/unit tests)
    - `showNotificationFromPayload(context: Context, payloadJson: String, attemptDirectLaunch: Boolean = false)`
    - `showLockscreenAlarmNotification(..., attemptDirectLaunch: Boolean = false)`
- **Riverpod Provider Addition (`lib/providers/app_providers.dart`)**:
  - `lowStockMedicinesProvider`: `Provider<List<(MedicineWithSlots, StockStatus)>>` derived from `medicinesStreamProvider`, `stockServiceProvider`, and `clockProvider`.
- **Database Schema Changes**: None.
- **New Third-Party Dart Dependencies**: None (only existing `pubspec.yaml` packages updated as needed for Flutter `3.50.3` compatibility).

### 2.3 Edge Cases & Error Handling

- **Direct `startActivity` Blocked by OS/OEM BAL Policy**: If `context.startActivity(fullScreenIntent)` throws `SecurityException`, `ActivityNotFoundException`, or any `RuntimeException` (e.g., strict OEM background restriction), `AlarmHelper.showLockscreenAlarmNotification` MUST catch and swallow the exception without crashing the `BroadcastReceiver`; the already-posted high-priority notification with `setFullScreenIntent` and Confirm/Skip/Delay actions remains visible as the fallback.
- **User Switches Mode Between `lockscreenPopup` and `notification` While Alarms Are Queued**: Even if an already-queued background alarm or re-remind payload contains an older `reminderMode`, `AlarmHelper.resolveEffectiveReminderMode` MUST prefer the persisted `KEY_REMINDER_MODE` so switching to `notification` immediately suppresses fullscreen launches and switching to `lockscreenPopup` immediately enables them.
- **Invalid/Blank Persisted or Payload `reminderMode`**: Any value other than `"notification"` or `"lockscreenPopup"` MUST fall back cleanly (`persisted -> payload -> "lockscreenPopup"`) without throwing.
- **Keyboard Open vs Closed on Edge-to-Edge Bottom Sheet**: When the soft keyboard is closed (`viewInsets.bottom == 0`) on a device with a 3-button or gesture navigation bar (`viewPadding.bottom > 0`), the dose-note bottom sheet MUST still apply bottom padding `>= viewPadding.bottom + 20`. When the keyboard opens (`viewInsets.bottom > viewPadding.bottom`), it MUST clear the keyboard cleanly without double-counting excess whitespace.
- **AGP 9 / R8 Transitive Plugin Compatibility**: If `path_provider` or `sqlite3_flutter_libs` still applies legacy KGP under AGP 9, `android/gradle.properties` MAY set `android.builtInKotlin=false` and/or `android.newDsl=false` as documented by Flutter's AGP 9 migration guide, while still upgrading AGP to `>= 9.0.0` and keeping R8 minification/shrinking enabled.
- **Existing Widget Keys & Semantics Preservation**: Refactoring `MedicinesScreen`, `CalendarScreen`, and `GlassSurface` MUST preserve all existing `Key(...)` identifiers (`medicine_card_<id>`, `health_warning_banner`, `calendar_jump_today`, `calendar_date_picker`, `calendar_prev_week`, `week_day_*`, etc.) so all existing widget tests continue to pass without regression.

## 3. Non-Goals & Boundaries (What NOT to do)

- Do NOT add `android.permission.SYSTEM_ALERT_WINDOW` ("Display over other apps") to `AndroidManifest.xml`; Google Play restricts this permission for reminder apps, and this spec relies on `AlarmManager.setAlarmClock` BAL + `USE_FULL_SCREEN_INTENT` + direct `startActivity` fallback.
- Do NOT opt out of Android 15 edge-to-edge via `android:windowOptOutEdgeToEdgeEnforcement="true"`.
- Do NOT introduce `BackdropFilter` or `Opacity` wrappers in `GlassSurface` or screen widgets.
- Do NOT alter the Drift database schema (`AppDatabase` tables or migrations) or change the JSON backup format.
- Do NOT change the existing notification channel IDs (`taricordi_alarm_channel`, `taricordi_notification_channel`), notification action IDs, or `NativeAlarmScheduler` merging/re-remind algorithms.
- Do NOT modify `LockscreenReminderScreen`'s dose action semantics or snooze presets.

## 4. Acceptance Criteria

- **AC-1** (covers REQ-1, REQ-2): Given the repository build configuration files (`Dockerfile`, `.github/workflows/release.yml`, `android/settings.gradle.kts`, `android/gradle/wrapper/gradle-wrapper.properties`, `android/app/build.gradle.kts`, `android/app/proguard-rules.pro`), when inspected by automated contract tests, then `Dockerfile` and `.github/workflows/release.yml` target Flutter `3.50.3`, `android/settings.gradle.kts` declares `com.android.application` version `>= 9.0.0`, `gradle-wrapper.properties` targets Gradle `>= 9.1.0`, `android/app/build.gradle.kts` enables `isMinifyEnabled = true` and `isShrinkResources = true` for `release`, and `android/app/proguard-rules.pro` exists.
- **AC-2** (covers REQ-3): Given `MainActivity.kt`, `lib/main.dart`, and all files under `lib/` and `android/app/src/main/`, when inspected by automated contract tests, then `MainActivity` extends `FlutterFragmentActivity` and calls `enableEdgeToEdge()` before `super.onCreate`, `lib/main.dart` calls `SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge)`, and zero occurrences of `setStatusBarColor`, `setNavigationBarColor`, `setNavigationBarDividerColor`, or `windowOptOutEdgeToEdgeEnforcement` exist in project source code.
- **AC-3** (covers REQ-4): Given a simulated Android 15 edge-to-edge viewport with non-zero bottom system padding (`MediaQueryData(padding: EdgeInsets.only(top: 48, bottom: 34), viewPadding: EdgeInsets.only(top: 48, bottom: 34))`), when `MedicineDetailScreen`, `MedicineEditorScreen`, and `CalendarScreen`'s dose-note bottom sheet are rendered in widget tests, then each applies bottom inset protection so scrollable content and bottom action buttons clear the 34px bottom navigation bar inset (and the bottom sheet also clears `viewInsets.bottom` when a soft keyboard is shown).
- **AC-4** (covers REQ-5, REQ-6): Given `MedicinesScreen` rendered with a list of medicines (including a paused medicine), `CalendarScreen` rendered with resolved and pending doses, `GlassSurface`, and `AmbientCloudBackground`, when verified by widget and static tests, then:
  - `MedicinesScreen` renders medicine items via a lazy `SliverList`/`ListView.builder` (no eager `Column` wrapping `medicines.map`) and renders the paused badge without Material `Chip`.
  - `CalendarScreen` reads low-stock items from `lowStockMedicinesProvider`, isolates resolved-section expand/collapse in a dedicated child `StatefulWidget` without rebuilding parent header/week-strip state unnecessarily, and uses `MediaQuery.viewInsetsOf`/`viewPaddingOf` instead of `MediaQuery.of`.
  - `GlassSurface` renders a single `DecoratedBox`/`Container` decoration (no nested `DecoratedBox` wrapping a decorated `Container`).
  - `_AmbientCloudPainter` reuses instance-level `Paint` fields rather than allocating `Paint()` inside the blob loop.
- **AC-5** (covers REQ-7, REQ-8): Given `AndroidManifest.xml`, `AlarmHelper.kt`, `TaricordiAlarmReceiver.kt`, `MainActivity.kt`, and `ReminderCoordinator` / `AndroidAlarmPlatformGateway`:
  - `AndroidManifest.xml` declares `android:showWhenLocked="true"` and `android:turnScreenOn="true"` on `.MainActivity` and does NOT declare `SYSTEM_ALERT_WINDOW`.
  - `AlarmHelper.kt` persists `reminderMode` in `SharedPreferences`, resolves effective mode preferring persisted `reminderMode`, sets `FLAG_ACTIVITY_CLEAR_TOP | FLAG_ACTIVITY_REORDER_TO_FRONT` and `setOngoing(true)` on lockscreen alarm notifications, and attempts `context.startActivity(fullScreenIntent)` inside a `try/catch` when `attemptDirectLaunch = true` and mode is `"lockscreenPopup"`.
  - `TaricordiAlarmReceiver.kt` passes `attemptDirectLaunch = true` on background `ACTION_ALARM_TRIGGERED`.
  - `ReminderCoordinator.resyncNextAlarm` invokes `AlarmPlatformGateway.setReminderMode(settings.reminderMode)` and `AndroidAlarmPlatformGateway.setReminderMode` sends `'setReminderMode'` over `it.radeox.taricordi/alarms`.
- **AC-6** (covers REQ-7, REQ-8, Section 2.3 — Negative/Fallback Case): Given `ReminderMode.notification` is persisted (even when a queued payload still carries `"reminderMode": "lockscreenPopup"`), when `AlarmHelper.showNotificationFromPayload` / `resolveEffectiveReminderMode` evaluates the trigger, then the effective mode resolves to `"notification"`, `showStandardReminderNotification` is selected (never `showLockscreenAlarmNotification`, never `setFullScreenIntent`, never `startActivity`), and an invalid or blank persisted/payload mode falls back to `"lockscreenPopup"` without throwing.

## 5. Verification & Test Strategy

- **Test Levels**:
  - Contract / Static tests verifying toolchain files (`Dockerfile`, `.github/workflows/release.yml`, `android/settings.gradle.kts`, `gradle-wrapper.properties`, `android/app/build.gradle.kts`, `proguard-rules.pro`), Android native edge-to-edge & alarm contracts (`MainActivity.kt`, `AlarmHelper.kt`, `TaricordiAlarmReceiver.kt`, `AndroidManifest.xml`), and performance anti-pattern guards.
  - Unit tests for `lowStockMedicinesProvider`, `ReminderCoordinator` -> `setReminderMode` sync, and `AndroidAlarmPlatformGateway.setReminderMode` MethodChannel contract.
  - Widget tests for edge-to-edge bottom inset handling (`MedicineDetailScreen`, `MedicineEditorScreen`, `CalendarScreen` bottom sheet), lazy `MedicinesScreen` rendering (no `Chip`), `CalendarScreen` isolated resolved-section toggle, and single-layer `GlassSurface` widget tree structure.
  - Full Android build verification (`flutter analyze`, `flutter test tests/`, and `flutter build apk --release` inside the upgraded Flutter `3.50.3` Docker container) to verify AGP 9 + Gradle 9.1+ + R8 build success.
- **Target Test Files**:
  - `tests/toolchain_and_edge_to_edge_contract_test.dart` (AC-1, AC-2)
  - `tests/edge_to_edge_insets_test.dart` (AC-3)
  - `tests/ui_performance_optimizations_test.dart` (AC-4)
  - `tests/reliable_fullscreen_alarm_test.dart` (AC-5, AC-6)
- **Mocks / Fixtures Needed**:
  - In-memory Drift `AppDatabase(NativeDatabase.memory())`, `FakeAlarmPlatformGateway`, `FakeSystemActionsGateway`, mock `MethodChannel('it.radeox.taricordi/alarms')`, and `MediaQuery` wrapper with simulated Android 15 system bar & keyboard insets.
- **Test Runner Command**:
  - `docker compose run --rm flutter bash -c "flutter pub get && flutter gen-l10n && flutter analyze && flutter test tests/"`
