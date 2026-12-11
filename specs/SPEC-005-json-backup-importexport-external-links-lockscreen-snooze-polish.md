---
id: SPEC-005
title: "JSON Backup Import/Export, External Links & Lockscreen Snooze Polish"
status: completed
depends_on:
  - SPEC-004
supersedes: null
refs:
  - specs/SPEC-001-project-bootstrap-core-domain-models-local-database.md
  - specs/SPEC-004-liquid-glass-ui-navigation-lockscreen-reminder-overlay.md
created_at: 2026-12-11
completed_at: 2026-12-11
test_files:
  - tests/calendar_dose_notes_test.dart
  - tests/lockscreen_snooze_polish_test.dart
  - tests/medicine_backup_service_test.dart
  - tests/overdue_re_remind_test.dart
  - tests/settings_backup_and_links_test.dart
---



# SPEC-005: JSON Backup Import/Export, External Links & Lockscreen Snooze Polish

## 1. Context & Motivation (Why)

Taricordi v1.0.0 is fully offline with no cloud account, which maximizes privacy but leaves users without a way to back up or migrate their medication schedules when switching devices or reinstalling the app. Adding a simple, open, human-readable `.json` export/import flow in Settings gives users full data portability with zero format lock-in.

Additionally, for v1.1 we want to expose transparent, low-emphasis links to the **Privacy Policy** and **Source Code** (`https://github.com/Radeox/taricordi`) at the bottom of Settings, fix a UX duplication on `LockscreenReminderScreen` where a top `"Delay 30 min"` button duplicates the `30m` snooze chip directly beneath it, and fix **automatic overdue re-reminding**: currently `reRemindIntervalMinutes` only fires if the user explicitly taps Dismiss (`X`) or swipes away a notification, whereas an ignored/unanswered alarm or an already-overdue dose from earlier today never re-fires.

## 2. Requirements & Behavior (What)

### 2.1 Functional Requirements

- **REQ-1 (Portable JSON Export Service)**:
  - The app MUST provide a `MedicineBackupService` that serializes all persisted `MedicineWithSlots` entries (excluding `DoseLog` history and `AppSettings`) into a pretty-printed (2-space indented) UTF-8 JSON document (`schemaVersion: 1`, `exportedAt` UTC ISO-8601 timestamp, and `medicines` array).
  - Each medicine object in `medicines` MUST include all medicine definition fields: `name`, `icon`, `unit`, `customUnitLabel`, `notes`, `recurrenceType`, `intervalDays`, `weekdays`, `dayOfMonth`, `startAt`, `endAt`, `isPaused`, `trackStock`, `stockQuantity`, `lowStockThreshold`, and `slots` (`hour`, `minute`, `quantity`).
  - Exporting when zero medicines exist MUST still produce valid JSON with `"medicines": []`.

- **REQ-2 (Portable JSON Import with Merge, Deduplication & Atomic Validation)**:
  - `MedicineBackupService.importFromJson(String rawJson, {DateTime? now})` MUST parse both:
    - The canonical object format `{ "schemaVersion": 1, "medicines": [ ... ] }`, AND
    - A bare top-level JSON array `[ ... ]` of medicine objects (no format lock-in for hand-crafted or externally converted files).
  - Optional fields on imported medicine objects (`icon`, `customUnitLabel`, `notes`, `intervalDays`, `weekdays`, `dayOfMonth`, `startAt`, `endAt`, `isPaused`, `trackStock`, `stockQuantity`, `lowStockThreshold`) MUST fall back to safe defaults when omitted (`icon: MedicineIcon.pill`, `isPaused: false`, `trackStock: false`, `startAt`: local midnight of `now ?? DateTime.now()`).
  - Every imported medicine and its slots MUST be validated through `DomainValidators` before any database writes occur.
  - Import MUST operate in **merge mode** (existing medicines are preserved):
    - An imported medicine is considered a **duplicate** and skipped if an existing medicine (or an earlier entry in the same import file) has the same normalized name (`name.trim().toLowerCase()`) AND identical sorted `(hour, minute, quantity)` slots.
    - Non-duplicate medicines MUST be inserted atomically inside a single database transaction.
  - On success, `importFromJson` MUST return `MedicineImportResult(importedCount, skippedDuplicates)` and—whenever `importedCount > 0`—trigger `ReminderCoordinator.resyncNextAlarm()`.

- **REQ-3 (Native Android File Picker & External URL Gateway)**:
  - The app MUST define an abstract `SystemActionsGateway` (with `AndroidSystemActionsGateway` backed by `MethodChannel('it.radeox.taricordi/system')` in `MainActivity.kt` and `FakeSystemActionsGateway` for tests) supporting:
    - `Future<bool> exportJsonFile({required String suggestedFileName, required String jsonContent})`: opens Android Storage Access Framework (`Intent.ACTION_CREATE_DOCUMENT`, MIME `application/json`), writes UTF-8 content to the chosen `Uri`, and returns `true` if saved or `false` if cancelled by the user.
    - `Future<String?> pickJsonFileContent()`: opens Android Storage Access Framework (`Intent.ACTION_OPEN_DOCUMENT` accepting JSON/text files), reads the selected file as UTF-8, and returns its contents or `null` if cancelled.
    - `Future<bool> openExternalUrl(String url)`: launches `Intent(Intent.ACTION_VIEW, Uri.parse(url))` in the system browser and returns `true` if launched or `false` if no handler is available.

- **REQ-4 (Settings Backup Card — Side-by-Side Import & Export Buttons)**:
  - `SettingsScreen` MUST render a **Backup / Data** section near the bottom (below Timing and below Permissions when visible) with an external section header (icon + localized title) and a `GlassSurface` card containing **two side-by-side equal-width buttons**:
    - Left: **Import** (`Key('backup_import_button')`) with upload/file-open icon.
    - Right: **Export** (`Key('backup_export_button')`) with download/file-save icon.
  - Tapping **Export** MUST generate the JSON via `MedicineBackupService.exportToJson()`, invoke `SystemActionsGateway.exportJsonFile(suggestedFileName: 'taricordi-backup-YYYY-MM-DD.json', jsonContent: ...)`, and display a localized floating `SnackBar` confirmation when `true` is returned (silent if user cancels).
  - Tapping **Import** MUST invoke `SystemActionsGateway.pickJsonFileContent()`. If non-null, it MUST call `MedicineBackupService.importFromJson(...)`, refresh the calendar/medicines state, and display a localized floating `SnackBar` reporting imported and skipped counts (or a localized error `SnackBar` if validation/parsing fails).

- **REQ-5 (Settings Footer — Lightweight Privacy Policy & Source Code Links)**:
  - At the very bottom of `SettingsScreen` (below the Backup card), the UI MUST render **two side-by-side lightweight text buttons** (`TextButton` with muted secondary text style and no card background):
    - **Privacy Policy** (`Key('settings_privacy_policy_link')`) -> calls `SystemActionsGateway.openExternalUrl('https://github.com/Radeox/taricordi/blob/main/PRIVACY_POLICY.md')`.
    - **Source Code** (`Key('settings_source_code_link')`) -> calls `SystemActionsGateway.openExternalUrl('https://github.com/Radeox/taricordi')`.
  - Both labels MUST be localized in `app_en.arb` and `app_it.arb`.

- **REQ-6 (Lockscreen Popup Snooze Deduplication & Title)**:
  - `LockscreenReminderScreen` MUST remove the standalone top `"Delay X min"` `TextButton` (`Key('lockscreen_delay_default')`).
  - Directly above the snooze chip row, `LockscreenReminderScreen` MUST display a centered localized label/title (`Key('lockscreen_snooze_title')`: `"Snooze"` in English, `"Posticipa"` in Italian).
  - `ReminderCoordinator.snoozePresetsFor(int defaultDelayMinutes)` MUST compute the snooze buttons as follows:
    - Base presets: `[10m, 30m, 60m]`.
    - If `defaultDelayMinutes` is already one of `10`, `30`, or `60`, return exactly `[10m, 30m, 60m]` (3 buttons, zero duplicates).
    - If `defaultDelayMinutes` is a custom value (e.g., `15`, `20`, `45`), include `Duration(minutes: defaultDelayMinutes)`, deduplicate, and sort ascending (e.g., `[10m, 15m, 30m, 60m]`).
  - Each snooze chip MUST use `Key('lockscreen_delay_${preset.inMinutes}m')` and invoke `ReminderCoordinator.handleActionDelay(_targets, delay: preset, ...)`.

- **REQ-7 (Automatic Overdue & Unanswered Dose Re-Remind)**:
  - `ScheduleEngine` MUST provide `Future<List<ScheduledDose>> getOverdueDosesForDay({required DateTime now})` returning all actionable (`pending` or `delayed`) doses of active (non-paused) medicines whose `effectiveDueAt` falls in `[localMidnight(now), now]` (inclusive of both endpoints). Doses from previous calendar days (`effectiveDueAt < localMidnight(now)`) MUST NOT be included.
  - `ReminderCoordinator.resyncNextAlarm({DateTime? now})` MUST check both `getOverdueDosesForDay(now: referenceNow)` and `getNextPendingDoseGroup(after: referenceNow)`:
    - If `overdueToday` is non-empty, compute `reRemindAt = referenceNow.add(Duration(minutes: settings.reRemindIntervalMinutes))`.
    - If `nextUpcoming == null` or `reRemindAt.isBefore(nextUpcoming.dueAt)`, schedule the exact alarm at `reRemindAt` targeting `overdueToday`.
    - If `nextUpcoming.dueAt.isBefore(reRemindAt)`, schedule `nextUpcoming` first.
    - If both fall at the same minute, merge them into a single alarm payload (deduplicated by `(medicineId, scheduledAt)`).
  - When `TaricordiAlarmReceiver` receives `ACTION_ALARM_TRIGGERED` while the app is not in the foreground, after posting the native notification it MUST also schedule a fallback re-remind alarm via `AlarmHelper.scheduleFallbackReRemindIfNeeded(context, payloadJson)` so that an unanswered alarm continues re-reminding every `reRemindIntervalMinutes` even if the app process is closed.
  - Confirming, skipping, delaying, pausing, or deleting the overdue medicine MUST immediately re-run `resyncNextAlarm()` and replace/cancel the overdue re-remind alarm.

- **REQ-8 (Display Saved Dose Notes on Calendar Cards)**:
  - On `CalendarScreen`, both active/delayed dose cards (`_DoseCard`) and resolved dose cards (`_ResolvedDoseCard`) MUST render `dose.log!.note` when `dose.log?.note` is non-null and non-empty after trimming (e.g., as a subtle secondary line with a small note icon beneath the dosage/status row).
  - When `dose.log?.note` is `null` or whitespace-only, **nothing** MUST be rendered for the note (no placeholder text, no empty icon/spacing).

### 2.2 Data Models, Schemas & Contracts

- **Canonical Export JSON Schema (`schemaVersion: 1`)**:
  ```json
  {
    "schemaVersion": 1,
    "exportedAt": "2026-12-11T14:30:00.000Z",
    "medicines": [
      {
        "name": "Aspirin",
        "icon": "pill",
        "unit": "pills",
        "customUnitLabel": null,
        "notes": "After meals",
        "recurrenceType": "daily",
        "intervalDays": null,
        "weekdays": [],
        "dayOfMonth": null,
        "startAt": "2026-12-11T00:00:00.000",
        "endAt": null,
        "isPaused": false,
        "trackStock": true,
        "stockQuantity": 20.0,
        "lowStockThreshold": 5.0,
        "slots": [
          { "hour": 8, "minute": 0, "quantity": 1.0 }
        ]
      }
    ]
  }
  ```
- **Dart Service & Models**:
  - `lib/services/medicine_backup_service.dart`:
    - `class MedicineImportResult { final int importedCount; final int skippedDuplicates; }`
    - `class MedicineBackupService`:
      - `Future<String> exportToJson({DateTime? now})`
      - `Future<MedicineImportResult> importFromJson(String rawJson, {DateTime? now})`
  - `lib/services/system_actions_gateway.dart`:
    - `abstract class SystemActionsGateway` (`exportJsonFile`, `pickJsonFileContent`, `openExternalUrl`)
    - `class AndroidSystemActionsGateway implements SystemActionsGateway`
    - `class FakeSystemActionsGateway implements SystemActionsGateway`
  - `lib/providers/app_providers.dart`:
    - `systemActionsGatewayProvider`
    - `medicineBackupServiceProvider`
- **MethodChannel Contract (`it.radeox.taricordi/system`)**:
  - `exportJsonFile({required String fileName, required String content})` -> `bool`
  - `pickJsonFileContent()` -> `String?`
  - `openExternalUrl({required String url})` -> `bool`
- **Database Schema Changes**: None.

### 2.3 Edge Cases & Error Handling

- **Malformed JSON / Wrong Root Type**:
  - Invalid JSON syntax, non-object/non-array root, missing/non-list `medicines` field, or non-object medicine entries MUST throw `DomainValidationException(code: 'invalid_backup_format', field: 'backup', ...)` and write **zero** rows to the database.
- **Invalid Medicine Entry in Multi-Item File (Atomic Rollback)**:
  - If item #1 is valid and item #2 has an invalid field (e.g., blank `name`, unknown `unit` or `recurrenceType`, missing `slots`, `quantity <= 0`, `hour > 23`, or `endAt < startAt`), `importFromJson` MUST reject the entire import with `DomainValidationException` and insert **0** medicines.
- **Duplicate Detection Across Existing DB & Within Same File**:
  - Importing the same `.json` file twice MUST result in `importedCount == 0` and `skippedDuplicates == N` on the second import, leaving database row counts unchanged.
  - Importing a file containing two identical entries for the same medicine MUST import it once and count the second as `skippedDuplicates == 1`.
- **User Cancels File Picker / Save Dialog**:
  - When `exportJsonFile` returns `false` or `pickJsonFileContent` returns `null`, Settings MUST NOT show an error banner/toast and MUST NOT alter database state.
- **Unsupported `schemaVersion`**:
  - If `schemaVersion` is present and not `1` (e.g. `99`), `importFromJson` MUST throw `DomainValidationException(code: 'unsupported_schema_version', field: 'schemaVersion', ...)`.
- **External URL Failure**:
  - If `openExternalUrl` returns `false` (no browser installed), the UI MUST handle it gracefully without crashing.

## 3. Non-Goals & Boundaries (What NOT to do)

- **No Dose History or App Settings in Backup**: `DoseLog` entries and `AppSettings` are intentionally excluded from the v1.1 JSON backup.
- **No Replace/Wipe Mode**: Importing NEVER deletes existing medicines.
- **No Cloud Sync / Google Drive API Integration**: Export/import uses Android's built-in Storage Access Framework only; no network permissions or cloud SDKs may be added.
- **No New Third-Party Flutter Plugins Required**: File picker, file save, and URL launch MUST be implemented via native Android intents over `MethodChannel('it.radeox.taricordi/system')` to keep the APK lightweight and dependency-free.
- **No Changes to Core Recurrence Rules (`expandMedicineForRange`)**: Only additive overdue-day querying (`getOverdueDosesForDay`) and `resyncNextAlarm` / native fallback re-remind chaining are updated (evolving `SPEC-003`'s alarm-chaining behavior so unanswered/overdue doses automatically re-remind every `reRemindIntervalMinutes`).

## 4. Acceptance Criteria

- **AC-1** (covers REQ-1): Given 2 persisted medicines (including custom unit, `everyXDays` / `specificWeekdays`, multiple slots, notes, stock tracking, and paused state), when `MedicineBackupService.exportToJson()` is called, then it returns valid pretty-printed JSON with `schemaVersion: 1`, `exportedAt`, and all fields accurately serialized for both medicines.
- **AC-2** (covers REQ-2): Given an exported JSON payload (and separately a minimal bare JSON array `[...]` omitting optional fields), when `MedicineBackupService.importFromJson()` is called on an empty database, then all valid medicines and their slots are persisted accurately, `importedCount` matches, and `ReminderCoordinator.resyncNextAlarm()` is invoked.
- **AC-3** (covers REQ-2): Given a database already containing Medicine A, when `MedicineBackupService.importFromJson()` imports a file containing Medicine A (same normalized name and identical slots) plus new Medicine B, then Medicine A is skipped (`skippedDuplicates == 1`), Medicine B is added (`importedCount == 1`), and both medicines exist in the database without duplicates.
- **AC-4** (covers REQ-2, Section 2.3 — Negative/Error Case): Given malformed JSON, an unsupported `schemaVersion`, or a multi-medicine JSON where the second entry fails validation (e.g., empty name or invalid slot quantity `<= 0`), when `MedicineBackupService.importFromJson()` is called, then it throws `DomainValidationException` and persists **zero** medicines (no partial import).
- **AC-5** (covers REQ-3, REQ-4): Given `SettingsScreen` rendered with `FakeSystemActionsGateway`, when the user taps `backup_export_button`, then `exportJsonFile` is called with a `taricordi-backup-*.json` filename and valid JSON content and a confirmation toast is displayed; when the user taps `backup_import_button` and the fake gateway returns valid JSON, then medicines are imported and a confirmation toast is displayed; when the user cancels (`false` / `null`), no error is shown.
- **AC-6** (covers REQ-3, REQ-5): Given `SettingsScreen` rendered with `FakeSystemActionsGateway`, when the user taps `settings_privacy_policy_link` and `settings_source_code_link`, then `openExternalUrl` is invoked with `https://github.com/Radeox/taricordi/blob/main/PRIVACY_POLICY.md` and `https://github.com/Radeox/taricordi` respectively, and both buttons appear side by side at the bottom of Settings.
- **AC-7** (covers REQ-6): Given `LockscreenReminderScreen` rendered with default delay `30` minutes, then `Key('lockscreen_delay_default')` does NOT exist, `Key('lockscreen_snooze_title')` is visible above the snooze buttons, and exactly 3 unique snooze buttons (`10m`, `30m`, `60m`) are rendered; given a custom default delay of `15` minutes, then 4 unique sorted snooze buttons (`10m`, `15m`, `30m`, `60m`) are rendered and tapping `lockscreen_delay_15m` delays the dose by 15 minutes.
- **AC-8** (covers REQ-7): Given an active medicine with a pending dose due earlier today (e.g. `08:00`) and `reRemindIntervalMinutes = 1`, when `resyncNextAlarm(now: 14:53)` is called (or when an alarm fires at `14:50` and is left unanswered), then the scheduled exact alarm is armed for `now + 1 min` (`14:54` / `14:51`) containing the overdue dose; once the dose is confirmed or skipped, `resyncNextAlarm` replaces it with the next upcoming scheduled dose (e.g. tomorrow `08:00`).
- **AC-9** (covers REQ-7 — Boundary/Negative Case): Given an active medicine with an unlogged dose from **yesterday** (`effectiveDueAt < today 00:00`) and no overdue dose today, when `resyncNextAlarm(now: today 14:53)` is called, then yesterday's dose is NOT re-reminded and only the next future scheduled dose is armed; and given an overdue dose today with `reRemindIntervalMinutes = 30` alongside an upcoming dose in `10` minutes, the earlier upcoming dose (`+10m`) is scheduled first.
- **AC-10** (covers REQ-8): Given a delayed dose with note `"Took after lunch"` and a confirmed (resolved) dose with note `"Half tablet"`, when `CalendarScreen` renders them (with the Resolved section expanded), then both cards display their respective saved note text; and given a dose with `note == null` or empty string, no note widget or placeholder is rendered on its card.

## 5. Verification & Test Strategy

- **Test Levels**:
  - Unit tests for `MedicineBackupService` JSON serialization, forgiving bare-array parsing, merge deduplication, atomic rollback on invalid entries, `ReminderCoordinator.snoozePresetsFor`, and `ScheduleEngine.getOverdueDosesForDay` + `ReminderCoordinator` overdue re-remind scheduling.
  - Widget/Integration tests for `SettingsScreen` (Import/Export buttons, toast feedback, cancellation, error handling, Privacy Policy & Source Code footer links), `LockscreenReminderScreen` (snooze title, deduplicated chips for default `30m` and custom `15m`), and `CalendarScreen` (rendering saved dose notes on delayed & resolved cards and omitting them when absent).
  - Static/Contract test verifying `MainActivity.kt` registers `it.radeox.taricordi/system` handlers (`exportJsonFile`, `pickJsonFileContent`, `openExternalUrl`) and `TaricordiAlarmReceiver.kt` schedules fallback re-remind on unanswered `ACTION_ALARM_TRIGGERED`.
- **Target Test Files**:
  - `tests/medicine_backup_service_test.dart`
  - `tests/settings_backup_and_links_test.dart`
  - `tests/lockscreen_snooze_polish_test.dart`
  - `tests/overdue_re_remind_test.dart`
  - `tests/calendar_dose_notes_test.dart`
- **Mocks / Fixtures Needed**:
  - In-memory Drift SQLite (`NativeDatabase.memory()`), `FakeAlarmPlatformGateway`, and `FakeSystemActionsGateway`.
- **Test Runner Command**:
  - `docker compose run --rm flutter sh -c "flutter analyze && flutter test tests/"`
