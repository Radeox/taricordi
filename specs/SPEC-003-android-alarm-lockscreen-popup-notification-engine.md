---
id: SPEC-003
title: "Android Alarm, Lockscreen Popup & Notification Engine"
status: completed
depends_on:
  - SPEC-002
supersedes: null
refs:
  - specs/SPEC-001-project-bootstrap-core-domain-models-local-database.md
  - specs/SPEC-002-recurrence-schedule-engine-stock-tracking.md
created_at: 2026-12-10
completed_at: 2026-12-10
test_files:
  - tests/alarm_payload_and_manifest_test.dart
  - tests/reminder_coordinator_test.dart
  - tests/reminder_health_service_test.dart
---



# SPEC-003: Android Alarm, Lockscreen Popup & Notification Engine

## 1. Context & Motivation (Why)

Medication reminders fail if they are silently swallowed by Android Doze mode, missed while the screen is locked, or lost after a reboot. `SPEC-001` and `SPEC-002` provide the persistence layer and schedule engine (`ScheduleEngine.getNextPendingDoseGroup`, `DoseActionService`, `StockService`), but Taricordi still needs the Android-native alarm and notification engine that actually wakes the device at the right minute and lets the user act on due doses.

This specification defines:
1. Single-chain exact alarm scheduling via Android `AlarmManager` (using `setAlarmClock` / exact wake-up alarms) that automatically re-chains after every dose action, medicine edit, settings change, or device reboot.
2. Dual reminder delivery controlled by `AppSettings.reminderMode`:
   - **Lockscreen Popup** (`lockscreenPopup`, default): high-priority full-screen intent waking the lockscreen to show grouped due medicines with **Confirm**, **Skip**, **Delay** (default + quick presets `10m / 30m / 1h`), and optional note.
   - **Standard Notification** (`notification`): standard notification with inline **Confirm**, **Skip**, and **Delay** action buttons.
3. Android permission & battery-optimization readiness diagnostics (`ReminderHealthService`) so the UI (`SPEC-004`) can guide the user to fix any missing system permissions.

## 2. Requirements & Behavior (What)

### 2.1 Functional Requirements

- **REQ-1 (Android Manifest, Channels & Native Bridge Setup)**:
  - `android/app/src/main/AndroidManifest.xml` MUST declare `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM`, `USE_FULL_SCREEN_INTENT`, `RECEIVE_BOOT_COMPLETED`, `WAKE_LOCK`, and `VIBRATE`.
  - Native Android Kotlin code MUST register:
    - Two notification channels on API 26+: `taricordi_alarm_channel` (Importance MAX, alarm audio attributes, vibration, lockscreen visibility PUBLIC) and `taricordi_notification_channel` (Importance HIGH, default notification sound, vibration, lockscreen visibility PUBLIC).
    - A `BroadcastReceiver` handling scheduled alarm triggers, inline notification actions (`CONFIRM`, `SKIP`, `DELAY`), notification swipe/dismiss (`DISMISS` via `deleteIntent`), and boot/clock events (`BOOT_COMPLETED`, `TIME_SET`, `TIMEZONE_CHANGED`, `MY_PACKAGE_REPLACED`).
    - Lockscreen window flags (`setShowWhenLocked(true)` and `setTurnScreenOn(true)` on API 27+, with legacy flags fallback on API 26) when launched from a full-screen reminder intent.
  - A Dart `AlarmPlatformGateway` interface MUST abstract all native platform calls (`scheduleExactAlarm`, `cancelScheduledAlarm`, `showLockscreenAlarm`, `showStandardNotification`, `cancelNotification`, `checkPermissions`, and permission-request/settings-open triggers), backed by a concrete `AndroidAlarmPlatformGateway` over a `MethodChannel` (`it.radeox.taricordi/alarms`).

- **REQ-2 (Exact Alarm Chaining via `ReminderCoordinator`)**:
  - `ReminderCoordinator.resyncNextAlarm({DateTime? now})` MUST query `ScheduleEngine.getNextPendingDoseGroup(after: now)`:
    - If a `ScheduledDoseGroup` is returned, serialize an `AlarmPayload` containing `dueAt` and all `(medicineId, scheduledAt)` pairs in the group and call `gateway.scheduleExactAlarm(payload)`.
    - If `null` is returned (no active/pending future doses), call `gateway.cancelScheduledAlarm()`.
  - `resyncNextAlarm` MUST be idempotent: calling it repeatedly with unchanged schedule state schedules the exact same next `AlarmPayload`.

- **REQ-3 (Dual-Mode Alarm Trigger Dispatch)**:
  - When an alarm triggers (`ReminderCoordinator.handleAlarmTriggered(AlarmPayload payload, {DateTime? now})`):
    - Reload live dose data for each `(medicineId, scheduledAt)` in `payload` and filter out any dose that was already `taken`, `skipped`, deleted, or whose medicine was paused since the alarm was scheduled.
    - If no actionable doses remain, do NOT display a popup or notification; proceed directly to `resyncNextAlarm(now: now)`.
    - Otherwise, read `AppSettings.reminderMode` from `SettingsRepository`:
      - If `ReminderMode.lockscreenPopup`: call `gateway.showLockscreenAlarm(activePayload)` and emit the active `ActiveReminderEvent` on `ReminderCoordinator.activeReminderStream` so the Flutter lockscreen popup route opens with the grouped medicines.
      - If `ReminderMode.notification`: call `gateway.showStandardNotification(activePayload)` with inline **Confirm**, **Skip**, and **Delay** actions (no full-screen intent).
    - Immediately call `resyncNextAlarm(now: payload.dueAt)` so the *next* upcoming dose group is already armed even if the user ignores the current reminder.

- **REQ-4 (Grouped & Per-Dose Reminder Action Handling)**:
  - `ReminderCoordinator` MUST handle actions originating from either the lockscreen popup UI or inline Android notification buttons:
    - `handleActionConfirm(List<DoseRef> targets, {String? note, DateTime? now})`: calls `DoseActionService.confirmDose` for each target, cancels the notification if all targets in the active group are resolved, and calls `resyncNextAlarm(now: now)`.
    - `handleActionSkip(List<DoseRef> targets, {String? note, DateTime? now})`: calls `DoseActionService.skipDose` for each target, cancels the notification if all targets are resolved, and calls `resyncNextAlarm(now: now)`.
    - `handleActionDelay(List<DoseRef> targets, {Duration? delay, String? note, DateTime? now})`: calls `DoseActionService.delayDose` for each target (using explicit `delay` — e.g. `10m`, `30m`, `1h` — or `AppSettings.defaultDelayMinutes` when `delay == null`), cancels the notification if all targets are resolved, and calls `resyncNextAlarm(now: now)` so the delayed timestamp becomes the newly armed alarm if it is the earliest pending dose.
    - `handleActionDismiss(List<DoseRef> targets, {DateTime? now})`: triggered when the user cancels/closes (`X`) the lockscreen popup OR swipes away the standard notification (`deleteIntent`). Reads `AppSettings.reRemindIntervalMinutes` (default `15`, configurable in Settings, valid range `1..1440`), reschedules each still-unresolved target via `DoseActionService.delayDose(..., delay: Duration(minutes: settings.reRemindIntervalMinutes))`, cancels the current notification, and calls `resyncNextAlarm(now: now)`. This repeats every time the reminder is dismissed/swiped until the user explicitly confirms, skips, or delays the dose.
  - Inline notification actions from `ReminderMode.notification` MUST apply to all doses in that notification's `AlarmPayload` and resolve without requiring the user to unlock the device or open the full app UI.

- **REQ-7 (Configurable Re-Remind Interval Setting)**:
  - `AppDatabase` MUST migrate from schema version `1` to `2`, adding `re_remind_interval_minutes INTEGER NOT NULL DEFAULT 15` to `app_settings`.
  - `AppSettings` MUST expose `reRemindIntervalMinutes` (default `15`), and `SettingsRepository.updateSettings` MUST validate `reRemindIntervalMinutes` is in `1..1440`, throwing `DomainValidationException(field: 'reRemindIntervalMinutes')` otherwise.

- **REQ-5 (Boot & Clock-Change Rescheduling)**:
  - `ReminderCoordinator.handleSystemResync({DateTime? now})` MUST recompute and re-arm the next exact alarm via `resyncNextAlarm(now: now)` after device reboot (`BOOT_COMPLETED`), timezone change (`TIMEZONE_CHANGED`), manual clock change (`TIME_SET`), or app update (`MY_PACKAGE_REPLACED`).

- **REQ-6 (Android Permission & Battery-Optimization Health Diagnostics)**:
  - `ReminderHealthService.checkHealth()` MUST read `AppSettings.reminderMode` and query `gateway.checkPermissions()` to return a `ReminderHealthStatus`:
    - Always checks: `notificationsGranted`, `exactAlarmsGranted`, `batteryOptimizationIgnored`.
    - Conditionally requires `fullScreenIntentGranted` iff `reminderMode == ReminderMode.lockscreenPopup` (when `reminderMode == ReminderMode.notification`, `fullScreenIntentGranted` is not counted as missing).
    - Computes `totalChecks` (`4` in `lockscreenPopup` mode, `3` in `notification` mode), `resolvedCount`, `missingRequirements` (`Set<ReminderPermission>`), and `isFullyReady` (`missingRequirements.isEmpty`).

### 2.2 Data Models, Schemas & Contracts

#### Value Objects & Serialization
- `DoseRef`:
  - `final int medicineId;`
  - `final DateTime scheduledAt;` (serialized as UTC epoch milliseconds)
- `AlarmPayload`:
  - `final int notificationId;` (deterministic positive 31-bit integer derived from `dueAt` minute epoch)
  - `final DateTime dueAt;` (UTC epoch milliseconds)
  - `final List<DoseRef> doses;` (non-empty)
  - `Map<String, dynamic> toJson()` / `factory AlarmPayload.fromJson(Map<String, dynamic>)`
- `ActiveReminderItem`:
  - `final ScheduledDose dose;`
  - `final StockStatus stockStatus;` (for displaying low-stock warning on the lockscreen popup)
- `ActiveReminderEvent`:
  - `final int notificationId;`
  - `final DateTime dueAt;`
  - `final List<ActiveReminderItem> items;`
- `ReminderPermission` enum: `notifications`, `exactAlarms`, `fullScreenIntent`, `batteryOptimization`
- `PlatformPermissionSnapshot`:
  - `final bool notificationsGranted;`
  - `final bool exactAlarmsGranted;`
  - `final bool fullScreenIntentGranted;`
  - `final bool batteryOptimizationIgnored;`
- `ReminderHealthStatus`:
  - `final int resolvedCount;`
  - `final int totalChecks;`
  - `final Set<ReminderPermission> missingRequirements;`
  - `bool get isFullyReady => missingRequirements.isEmpty;`

#### Platform Gateway Interface
```dart
abstract class AlarmPlatformGateway {
  Future<void> scheduleExactAlarm(AlarmPayload payload);
  Future<void> cancelScheduledAlarm();
  Future<void> showLockscreenAlarm(ActiveReminderEvent event);
  Future<void> showStandardNotification(ActiveReminderEvent event);
  Future<void> cancelNotification(int notificationId);
  Future<PlatformPermissionSnapshot> checkPermissions();
  Future<void> openPermissionSettings(ReminderPermission permission);
}
```

#### Delay Presets Constant
- `ReminderCoordinator.delayPresets = [Duration(minutes: 10), Duration(minutes: 30), Duration(hours: 1)]`.

### 2.3 Edge Cases & Error Handling

- **Stale / Already-Resolved Alarm Payload**: If a user already confirmed or skipped all doses in a group inside the app before the OS alarm fires, `handleAlarmTriggered` MUST suppress the popup/notification and quietly schedule the next pending group.
- **Partial Group Resolution**: If 1 of 2 medicines in a simultaneous group was already taken before the alarm fires, `handleAlarmTriggered` MUST display ONLY the remaining pending medicine.
- **Malformed Payload**: `AlarmPayload.fromJson` with missing/invalid fields or empty `doses` list throws `FormatException`; `handleAlarmTriggered` MUST catch/reject invalid payloads cleanly without crashing the app.
- **Exact Alarm Permission Denied on Android 12+**: If `gateway.scheduleExactAlarm` throws `ExactAlarmPermissionException`, `ReminderCoordinator` MUST NOT crash; it surfaces a typed failure state (or allows `ReminderHealthService` to report `ReminderPermission.exactAlarms` as missing).
- **Delayed Dose Earlier Than Next Regular Dose**: If a `19:30` dose is delayed by `30m` to `20:00` while the next regular dose is tomorrow `08:00`, `resyncNextAlarm` MUST arm the alarm for `20:00` today.
- **No Active Medicines / All Paused**: `resyncNextAlarm` cancels any armed OS alarm and does not schedule a dummy alarm.

## 3. Non-Goals & Boundaries (What NOT to do)

- **No Final Liquid Glass Visual Styling**: The styled lockscreen popup UI and Settings permission banners are built in `SPEC-004` (this spec provides the `ActiveReminderEvent` stream, coordinator actions, and native Android lockscreen launch plumbing).
- **No iOS Support**: `SPEC-003` targets Android only (`android/`). Do not add iOS `UNUserNotificationCenter` or `Info.plist` plumbing.
- **No Custom Ringtone File Picker**: Uses Android's system alarm/notification sound on the configured notification channels.
- **Minimal Schema Migration Only**: Only the `v1 -> v2` addition of `re_remind_interval_minutes` to `app_settings` is permitted; do NOT alter `medicines`, `dose_schedule_slots`, or `dose_logs` tables.

## 4. Acceptance Criteria

- **AC-1** (covers REQ-1): Given the Android project configuration, when inspecting `android/app/src/main/AndroidManifest.xml` and native Kotlin sources, then all required permissions (`POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM`, `USE_FULL_SCREEN_INTENT`, `RECEIVE_BOOT_COMPLETED`, `WAKE_LOCK`, `VIBRATE`), boot/alarm receiver declarations, and lockscreen activity flags are present, and `AlarmPayload` round-trips cleanly through `toJson()` / `fromJson()`.
- **AC-2** (covers REQ-2): Given two active medicines with the earliest pending group at `19:30` containing both medicines, when calling `resyncNextAlarm(now: 18:00)`, then `gateway.scheduleExactAlarm` is called once with `dueAt == 19:30` and both `DoseRef` entries; when all medicines are paused or deleted and `resyncNextAlarm` is called, then `gateway.cancelScheduledAlarm()` is called.
- **AC-3** (covers REQ-3): Given `AppSettings.reminderMode == ReminderMode.lockscreenPopup` and a due group of 2 medicines at `19:30` (with 1 medicine low on stock), when `handleAlarmTriggered` fires at `19:30`, then `gateway.showLockscreenAlarm` is called with both items (including `StockStatus.isLowStock == true`), `activeReminderStream` emits the event, `gateway.showStandardNotification` is NOT called, and `gateway.scheduleExactAlarm` is immediately called for the next upcoming dose group.
- **AC-4** (covers REQ-3): Given `AppSettings.reminderMode == ReminderMode.notification`, when `handleAlarmTriggered` fires at `19:30`, then `gateway.showStandardNotification` is called, `gateway.showLockscreenAlarm` is NOT called, and the next upcoming dose group is immediately scheduled.
- **AC-5** (covers REQ-3): Given an alarm payload for 2 medicines where Medicine A was already `taken` and Medicine B is still `pending`, when `handleAlarmTriggered` fires, then ONLY Medicine B is included in the dispatched reminder; if both were already `taken` or paused, neither `showLockscreenAlarm` nor `showStandardNotification` is called.
- **AC-6** (covers REQ-4): Given an active reminder for a 2-medicine group at `19:30` (with stock tracking enabled on Medicine A), when calling `handleActionConfirm` for both targets, then both doses are logged as `taken`, Medicine A's stock is decremented, `gateway.cancelNotification(notificationId)` is called, and `resyncNextAlarm` arms the next upcoming group.
- **AC-7** (covers REQ-4): Given an active reminder at `19:30` and `AppSettings.defaultDelayMinutes == 30`, when calling `handleActionDelay` with `delay: null` at `19:31`, then a `delayed` log is persisted with `delayedUntil == 20:01`, the notification is cancelled, and `resyncNextAlarm` arms the OS alarm for `20:01`; when calling `handleActionDelay` with explicit `delay: Duration(minutes: 10)` at `19:31`, the OS alarm is armed for `19:41`.
- **AC-8** (covers REQ-4): Given an active reminder at `19:30`, when calling `handleActionSkip`, then the dose is logged as `skipped`, the notification is cancelled, and `resyncNextAlarm` arms the next upcoming group.
- **AC-9** (covers REQ-5): Given an unscheduled gateway state (simulating post-reboot) and an active medicine due tomorrow at `08:00`, when calling `handleSystemResync(now: 21:00)`, then `gateway.scheduleExactAlarm` is called for tomorrow `08:00`.
- **AC-10** (covers REQ-6): Given `PlatformPermissionSnapshot(notificationsGranted: true, exactAlarmsGranted: true, fullScreenIntentGranted: false, batteryOptimizationIgnored: false)`, when `reminderMode == lockscreenPopup`, then `checkHealth()` returns `resolvedCount: 2`, `totalChecks: 4`, `isFullyReady: false`, and `missingRequirements == {fullScreenIntent, batteryOptimization}`; when `reminderMode == notification`, then `checkHealth()` returns `resolvedCount: 2`, `totalChecks: 3`, and `missingRequirements == {batteryOptimization}` (`fullScreenIntent` is excluded).
- **AC-11** (covers REQ-1, REQ-3, REQ-7): Given a malformed JSON map (missing `dueAt` or empty `doses`), when calling `AlarmPayload.fromJson`, then a `FormatException` is thrown; given `gateway.scheduleExactAlarm` throwing `ExactAlarmPermissionException`, when calling `resyncNextAlarm`, then it completes without unhandled crash; given `reRemindIntervalMinutes: 0` or `1441`, when calling `SettingsRepository.updateSettings`, then `DomainValidationException(field: 'reRemindIntervalMinutes')` is thrown.
- **AC-12** (covers REQ-4, REQ-7): Given an active reminder at `19:30` and `AppSettings.reRemindIntervalMinutes == 15` (default), when `handleActionDismiss` is called at `19:31` (simulating `X` on lockscreen popup or notification swipe), then the notification is cancelled and `resyncNextAlarm` arms the next alarm for `19:46`; when the reminder refires at `19:46` and `handleActionDismiss` is called again at `19:47`, then it re-arms for `20:02` — repeating until confirmed, skipped, or delayed. When `reRemindIntervalMinutes` is updated to `20`, subsequent dismisses re-arm `20` minutes later.

## 5. Verification & Test Strategy

- **Test Levels**:
  - Unit tests for `AlarmPayload` JSON serialization/validation and Android manifest/configuration verification.
  - Integration tests for `ReminderCoordinator` and `ReminderHealthService` backed by real in-memory SQLite (`AppDatabase(NativeDatabase.memory())`), real `ScheduleEngine`/`DoseActionService`/`StockService`, and a deterministic `FakeAlarmPlatformGateway`.
- **Target Test Files**:
  - `tests/alarm_payload_and_manifest_test.dart` (AC-1, AC-11)
  - `tests/reminder_coordinator_test.dart` (AC-2, AC-3, AC-4, AC-5, AC-6, AC-7, AC-8, AC-9, AC-11, AC-12)
  - `tests/reminder_health_service_test.dart` (AC-10)
- **Mocks / Fixtures Needed**:
  - Real in-memory SQLite (`NativeDatabase.memory()`).
  - `FakeAlarmPlatformGateway` implementing `AlarmPlatformGateway` (records scheduled payloads, shown lockscreen/notification events, cancelled IDs, and configurable permission snapshots).
- **Test Runner Command**:
  - `docker compose run --rm flutter flutter test tests/`
