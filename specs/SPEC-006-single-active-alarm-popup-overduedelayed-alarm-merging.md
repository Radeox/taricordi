---
id: SPEC-006
title: "Single Active Alarm Popup & Overdue/Delayed Alarm Merging"
status: completed
depends_on:
  - SPEC-005
supersedes: SPEC-005
refs:
  - specs/SPEC-003-android-alarm-lockscreen-popup-notification-engine.md
  - specs/SPEC-004-liquid-glass-ui-navigation-lockscreen-reminder-overlay.md
  - specs/SPEC-005-json-backup-importexport-external-links-lockscreen-snooze-polish.md
created_at: 2026-12-11
completed_at: 2026-12-11
test_files:
  - tests/overdue_alarm_merging_test.dart
  - tests/single_active_popup_test.dart
---



# SPEC-006: Single Active Alarm Popup & Overdue/Delayed Alarm Merging

## 1. Context & Motivation (Why)

Two real-world usability defects were observed while using Taricordi:

1. **Stacking Fullscreen Popups & Notifications**: When an alarm fires and is left unanswered, subsequent re-remind alarms (or later scheduled alarms) produce a new `notificationId` derived from the new `dueAt` minute. `TaricordiApp._onActiveReminder` only deduplicates identical `notificationId` values and calls `Navigator.push(...)` for each new ID, stacking multiple `LockscreenReminderScreen` overlays on top of one another. Similarly, on Android native (`AlarmHelper.kt`), `NotificationManager.notify(notificationId, ...)` posts a new notification without cancelling the previously active one, leaving stale notifications stacked in the shade.
2. **Missing Overdue & Due Delayed Doses in Scheduled Alarms**: When a scheduled alarm for a given hour (e.g., `09:00`) is scheduled or triggered while earlier doses from the same day are still overdue (unconfirmed `pending` or `delayed` doses whose snooze time has passed), those overdue/delayed doses are omitted:
   - In `ReminderCoordinator.resyncNextAlarm`, when `nextGroup.dueAt.isBefore(reRemindAt)`, `overdueToday` is dropped and only `nextGroup.doses` is scheduled (refining `SPEC-005` REQ-7).
   - In `ReminderCoordinator.handleAlarmTriggered`, only `payload.doses` is resolved, never merging same-day overdue or due-now delayed doses from `ScheduleEngine.getOverdueDosesForDay`.

Fixing both ensures the user always sees a single, up-to-date fullscreen reminder containing every medicine currently due or overdue for today.

## 2. Requirements & Behavior (What)

### 2.1 Functional Requirements

- **REQ-1 (Single Active Fullscreen Lockscreen Popup in Flutter)**:
  - `TaricordiApp` MUST ensure that at most **1** `LockscreenReminderScreen` route exists in the `Navigator` stack at any time.
  - When a new `ActiveReminderEvent` arrives on `ReminderCoordinator.activeReminderStream`:
    - If a `LockscreenReminderScreen` route is already active and has the same `notificationId` AND the exact same ordered list of `(medicineId, scheduledAtUtcMs)` dose keys, the event MUST be ignored (no-op).
    - If a `LockscreenReminderScreen` route is already active and either `notificationId` differs OR the dose list differs, the previous `LockscreenReminderScreen` route MUST be dismissed/replaced with the new `LockscreenReminderScreen(event: event)` (using `Navigator.pushReplacement` when the previous route is current, or removing the previous route via `Navigator.removeRoute` before pushing the new one).
    - Whenever an active `LockscreenReminderScreen` is replaced by an event with a different `notificationId`, `TaricordiApp` MUST cancel the previous notification ID via `AlarmPlatformGateway.cancelNotification(previousNotificationId)`.
  - Confirming, skipping, delaying, or dismissing the visible `LockscreenReminderScreen` MUST pop directly to the underlying screen (`HomeShell`), never exposing an older `LockscreenReminderScreen`.

- **REQ-2 (Single Active Reminder Notification Replacement on Android Native)**:
  - `AlarmHelper` (`android/app/src/main/kotlin/it/radeox/taricordi/AlarmHelper.kt`) MUST persist the currently active reminder notification ID in `taricordi_alarm_prefs` under `KEY_ACTIVE_NOTIFICATION_ID`.
  - Before calling `NotificationManager.notify(notificationId, notification)` in `showLockscreenAlarmNotification` or `showStandardReminderNotification`, if a previously stored `activeNotificationId > 0` differs from `notificationId`, `AlarmHelper` MUST call `nm.cancel(activeNotificationId)` first, and then store `notificationId` as the new `KEY_ACTIVE_NOTIFICATION_ID`.
  - `AlarmHelper` MUST provide `clearActiveNotificationIdIfMatches(context, notificationId)` (or `cancelActiveNotification(context, notificationId)`) called from `MainActivity`'s `cancelNotification` handler and `TaricordiAlarmReceiver`'s notification action handler so cancelled notifications clear the stored ID when it matches.

- **REQ-3 (Merge Same-Day Overdue & Due Delayed Doses in `resyncNextAlarm`)**:
  - This requirement refines and supersedes `SPEC-005` REQ-7's upcoming-vs-overdue payload rule when `nextGroup.dueAt.isBefore(reRemindAt)`.
  - In `ReminderCoordinator.resyncNextAlarm({DateTime? now})`:
    - Query `overdueToday = await _scheduleEngine.getOverdueDosesForDay(now: referenceNow)` and `nextGroup = await _scheduleEngine.getNextPendingDoseGroup(after: referenceNow)`.
    - When `overdueToday` is non-empty and `nextGroup` is non-null:
      - If `reRemindAt.isBefore(nextGroup.dueAt)`: schedule at `reRemindAt` with `overdueToday`.
      - If `!reRemindAt.isBefore(nextGroup.dueAt)` (i.e., `nextGroup.dueAt <= reRemindAt`): schedule at `nextGroup.dueAt`. If `nextGroup.dueAt.toLocal()` falls on the **same local calendar day** as `referenceNow`, merge `overdueToday` and `nextGroup.doses` into `targetDoses`. If `nextGroup.dueAt.toLocal()` is on a future calendar day (past local midnight), schedule only `nextGroup.doses`.
    - Merged `targetDoses` MUST be deduplicated by `(medicine.id, scheduledAt.toUtc().millisecondsSinceEpoch)` and sorted deterministically by `effectiveDueAt` ascending, then `medicine.name.toLowerCase()`, then `medicine.id`.

- **REQ-4 (Merge Same-Day Overdue & Due Delayed Doses in `handleAlarmTriggered`)**:
  - In `ReminderCoordinator.handleAlarmTriggered(AlarmPayload payload, {DateTime? now, bool alreadyNotified = false})`:
    - Let `referenceNow = (now ?? DateTime.now()).toLocal()`, and `cutoff = payload.dueAt.toLocal().isAfter(referenceNow) ? payload.dueAt.toLocal() : referenceNow`.
    - Resolve all doses referenced by `payload.doses` that belong to active (non-paused) medicines and have actionable status (`pending` or `delayed`), excluding any `delayed` dose whose `effectiveDueAt.toLocal().isAfter(cutoff)`.
    - ALSO query `overdueToday = await _scheduleEngine.getOverdueDosesForDay(now: referenceNow)` to include all actionable (`pending` or `delayed`) doses of non-paused medicines for the **same local calendar day** (`[localMidnight(referenceNow), referenceNow]`) whose `effectiveDueAt <= referenceNow`.
    - Merge both sets into a single deduplicated map keyed by `(medicine.id, scheduledAt.toUtc().millisecondsSinceEpoch)`, compute `StockStatus` for each dose, and sort deterministically by `dose.effectiveDueAt` ascending, then `dose.medicine.name.toLowerCase()`, then `dose.medicine.id`.
    - Emit the resulting merged `ActiveReminderEvent` (and invoke `showLockscreenAlarm` / `showStandardNotification` when `!alreadyNotified`).
    - Doses explicitly delayed to a future time (`effectiveDueAt > cutoff`) and overdue doses from previous calendar days (`effectiveDueAt < localMidnight(referenceNow)`) MUST NOT be included.

### 2.2 Data Models, Schemas & Contracts

- **Dart**:
  - No database schema changes or new model classes.
  - `TaricordiApp` (`lib/ui/app.dart`): tracks `_activeLockscreenRoute`, `_activeLockscreenNotificationId`, and `_activeLockscreenDoseKeys` to enforce single-popup replacement and previous notification cancellation.
  - `ReminderCoordinator` (`lib/services/reminder_coordinator.dart`): updates `resyncNextAlarm` and `handleAlarmTriggered` per REQ-3 and REQ-4.
- **Android Native (`AlarmHelper.kt`, `MainActivity.kt`, `TaricordiAlarmReceiver.kt`)**:
  - `AlarmHelper`: adds `KEY_ACTIVE_NOTIFICATION_ID = "active_notification_id"` in `taricordi_alarm_prefs`, cancels previous differing notification ID before `nm.notify(...)`, and clears `KEY_ACTIVE_NOTIFICATION_ID` on explicit cancellation.

### 2.3 Edge Cases & Error Handling

- **Duplicate Event for Same Active Popup**: If `activeReminderStream` emits an event with the same `notificationId` and identical `(medicineId, scheduledAt)` keys while that popup is already open, no new route is pushed and no flicker/replacement occurs.
- **Same `notificationId` with Updated Dose List**: If `activeReminderStream` emits an event with the same `notificationId` but a different set of doses (e.g., an overdue dose was added), the active popup MUST be replaced with the updated list without cancelling `notificationId`.
- **Dose Delayed to Future Time**: If Med A (scheduled `08:00`) was snoozed until `09:30`, and Med B's `09:00` alarm triggers at `09:00`, Med A has `effectiveDueAt = 09:30 > 09:00` and MUST NOT be included in the `09:00` alarm.
- **Dose Delayed to Past / Current Time**: If Med A (scheduled `08:00`) was snoozed until `08:30` (or `09:00`) and not yet taken, when Med B's `09:00` alarm triggers at `09:00`, Med A has `effectiveDueAt <= 09:00` and MUST be included in the `09:00` alarm.
- **Previous-Day Overdue Dose (Midnight Boundary)**: If Med A was missed yesterday (`2026-06-01 22:00`) and Med B's alarm fires today (`2026-06-02 08:00`), Med A MUST NOT be included. Likewise, if `resyncNextAlarm` runs at `2026-06-01 23:55` with an overdue dose from `2026-06-01` and `nextGroup` at `2026-06-02 00:10` (earlier than `reRemindAt = 00:25`), `2026-06-02 00:10` MUST NOT merge `2026-06-01`'s overdue dose.
- **Paused or Already Resolved Doses**: Paused medicines and `taken`/`skipped` doses MUST NEVER be merged into an alarm.
- **Clock Jitter on Trigger**: If an alarm scheduled for `09:00:00` fires at `08:59:59`, `payload.doses` still resolves the `09:00` dose because `cutoff = max(referenceNow, payload.dueAt.toLocal())`.

## 3. Non-Goals & Boundaries (What NOT to do)

- Do NOT include overdue doses from previous calendar days (`effectiveDueAt < localMidnight(now)`).
- Do NOT pull in doses that the user explicitly delayed/snoozed to a future time (`effectiveDueAt > alarm time`).
- Do NOT alter the database schema (`AppDatabase` tables or columns).
- Do NOT redesign the visual layout of `LockscreenReminderScreen` (actions, snooze chips, and note field remain as defined in `SPEC-004` and `SPEC-005`).
- Do NOT modify `MedicineBackupService` or `SettingsScreen`.

## 4. Acceptance Criteria

- **AC-1** (covers REQ-1): Given a `LockscreenReminderScreen` is already displayed for `notificationId = 1001`, when a new `ActiveReminderEvent` with `notificationId = 1002` arrives on `activeReminderStream`, then the previous `LockscreenReminderScreen` is replaced (exactly **1** `LockscreenReminderScreen` exists in the widget tree displaying `1002`'s doses), `cancelNotification(1001)` is invoked, and dismissing/confirming the popup returns directly to `HomeShell` with **0** `LockscreenReminderScreen` widgets remaining.
- **AC-2** (covers REQ-1): Given a `LockscreenReminderScreen` is already displayed for `notificationId = 1001` with doses `[A]`, when an identical `ActiveReminderEvent` (`notificationId = 1001`, doses `[A]`) arrives again, then no duplicate route is pushed and `cancelNotification` is NOT called.
- **AC-3** (covers REQ-2): Given `AlarmHelper.kt` posts a reminder notification (lockscreen or standard), when a subsequent notification with a different `notificationId` is posted, then `AlarmHelper.kt` persists `KEY_ACTIVE_NOTIFICATION_ID` and cancels the previous differing `activeNotificationId` via `NotificationManager.cancel(...)` before calling `nm.notify(...)`, and clears the stored ID when explicitly cancelled.
- **AC-4** (covers REQ-3): Given Med A has an overdue dose at `08:00` today (either `pending` or `delayed` with `delayedUntil = 08:30`), Med B has an upcoming dose at `15:03` today, `reRemindIntervalMinutes = 30`, and `now = 14:53` (so `nextGroup.dueAt 15:03 < reRemindAt 15:23`), when `resyncNextAlarm(now: 14:53)` runs, then the scheduled exact alarm is set for `15:03` and its `payload.doses` contains **both** Med A (`08:00`) and Med B (`15:03`) without duplicates.
- **AC-5** (covers REQ-4): Given Med A (`08:00`, overdue `pending`) and Med B (`08:15`, `delayed` until `08:45`) are both unconfirmed today, and an alarm payload containing only Med C (`09:00`) triggers via `handleAlarmTriggered(payload, now: 09:00)`, then the emitted `ActiveReminderEvent` contains all three doses `[Med A, Med B, Med C]` sorted by `effectiveDueAt` ascending, with no duplicates.
- **AC-6** (covers REQ-3, REQ-4 — Negative / Boundary Cases):
  - Given Med A (`08:00`) was explicitly delayed until `09:30` today, when Med B's `09:00` alarm triggers at `09:00`, then Med A is **NOT** included in the `ActiveReminderEvent`.
  - Given Med X was missed yesterday (`2026-06-01 08:00`), when Med B's `09:00` alarm triggers on `2026-06-02 09:00`, then Med X is **NOT** included in the `ActiveReminderEvent`.
  - Given Med A is overdue on `2026-06-01 22:00` and Med B's next dose is on `2026-06-02 00:10`, when `resyncNextAlarm(now: 2026-06-01 23:55)` runs with `reRemindIntervalMinutes = 30`, then the `2026-06-02 00:10` alarm payload contains **only** Med B (not yesterday's overdue Med A).

## 5. Verification & Test Strategy

- **Test Levels**: Unit tests (coordinator & schedule merging), Widget tests (`TaricordiApp` single-popup replacement & Navigator stack verification), and Native source contract tests (`AlarmHelper.kt` notification replacement verification).
- **Target Test Files**:
  - `tests/single_active_popup_test.dart` (AC-1, AC-2, AC-3)
  - `tests/overdue_alarm_merging_test.dart` (AC-4, AC-5, AC-6)
  - *Superseded test update*: `tests/overdue_re_remind_test.dart` line 131 (`SPEC-005` AC-9 asserted `.single` on `doses` when `15:03` won over `15:23` while `08:00` was overdue; superseded by `SPEC-006` REQ-3 / AC-4, so that assertion will be updated to expect both `08:00` and `15:03` doses).
- **Mocks / Fixtures Needed**: In-memory Drift `AppDatabase(NativeDatabase.memory())`, `FakeAlarmPlatformGateway`, `FakeSystemActionsGateway`, deterministic `clockProvider`.
- **Test Runner Command**: `flutter test tests/`
