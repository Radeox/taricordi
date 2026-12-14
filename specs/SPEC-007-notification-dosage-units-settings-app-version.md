---
id: SPEC-007
title: "Notification Dosage Units & Settings App Version"
status: completed
depends_on:
  - SPEC-006
supersedes: null
refs:
  - specs/SPEC-003-android-alarm-lockscreen-popup-notification-engine.md
  - specs/SPEC-005-json-backup-importexport-external-links-lockscreen-snooze-polish.md
  - specs/SPEC-006-single-active-alarm-popup-overduedelayed-alarm-merging.md
created_at: 2026-12-14
completed_at: 2026-12-14
test_files:
  - tests/notification_dosage_units_test.dart
  - tests/settings_app_version_test.dart
---



# SPEC-007: Notification Dosage Units & Settings App Version

## 1. Context & Motivation (Why)

Two small usability gaps remain in Taricordi:

1. **Missing Measurement Units in Reminder Notifications**: Currently, Android reminder notifications (both standard notifications and lockscreen alarm notifications) display only the medicine name and a bare numeric quantity—e.g. `Aspirin (1)` from `ReminderCoordinator.resyncNextAlarm`, or unformatted `Aspirin (1.0)` from `AndroidAlarmPlatformGateway._serializeEvent`. Without the measurement unit (e.g. `ml`, `mg`, `drop(s)`, `pill(s)`, or a custom unit), users glancing at a notification cannot immediately tell whether `"5"` means `5 ml`, `5 drops`, or `5 mg`.
2. **No Visible App Version in Settings**: Users reporting issues or checking whether they have the latest build cannot see the installed app version inside the app. Exposing the version number at the bottom of `SettingsScreen` right after **Source Code** in the same muted footer style keeps the interface clean while making the version immediately accessible.

## 2. Requirements & Behavior (What)

### 2.1 Functional Requirements

- **REQ-1 (Exact Quantity & Localized Measurement Unit Formatting for Notifications)**:
  - The app MUST provide a deterministic formatting utility (`lib/domain/dose_formatting.dart`) that formats a scheduled dose for notification display as:
    ```text
    <medicine.name> (<exactQuantity> <unitLabel>)
    ```
    where:
    - `<exactQuantity>` formats whole numbers without a decimal suffix (e.g. `1.0` -> `1`, `5.0` -> `5`) and preserves exact fractional values without rounding/truncating significant digits (e.g. `0.5` -> `0.5`, `1.25` -> `1.25`, `0.125` -> `0.125`).
    - `<unitLabel>` resolves the medicine's `MeasurementUnit` via `AppLocalizations` (`unitPills`, `unitTablets`, `unitCapsules`, `unitMl`, `unitDrops`, `unitApplications`, `unitPuffs`, `unitMg`, `unitGrams`, `unitSachets`), or for `MeasurementUnit.custom`, uses `medicine.customUnitLabel!.trim()` when non-null and non-blank, falling back to `l10n.unitCustom` otherwise.
  - Multiple doses in a single notification body MUST be joined with `', '` in the group's deterministic order (e.g. `Aspirin (1 pill(s)), Gastrotaxil (5 ml)`).
  - Locale resolution for notification text MUST respect `AppSettings.localePreference`:
    - `LocalePreference.en` -> English (`AppLocalizationsEn`).
    - `LocalePreference.it` -> Italian (`AppLocalizationsIt`).
    - `LocalePreference.system` -> Italian if the system locale language code is `'it'`, otherwise English.

- **REQ-2 (Consistent Dosage + Unit Display Across Scheduled, Background-Merged & Foreground Notifications)**:
  - `ReminderCoordinator.resyncNextAlarm({DateTime? now})` MUST use the REQ-1 formatter (with `settings.localePreference`) to populate both `AlarmPayload.body` and every `DoseRef.label` for the primary alarm and all `upcomingAlarms`. Because Android native `NativeAlarmScheduler.kt` constructs merged/re-remind background notification bodies from `DoseEntry.label`, background-merged and overdue notifications MUST also display the exact quantity and measurement unit.
  - `ReminderCoordinator.handleAlarmTriggered(AlarmPayload payload, ...)` MUST populate `ActiveReminderEvent.notificationBody` (and each `DoseRef.label` when serialized) using the REQ-1 formatter with `settings.localePreference`.
  - `AndroidAlarmPlatformGateway._serializeEvent(ActiveReminderEvent event)` MUST use `event.notificationBody` when non-null/non-blank, or otherwise format `event.items` with the REQ-1 formatter (never raw `double.toString()` like `1.0` without units), and MUST populate `DoseRef.label` for every serialized dose.

- **REQ-3 (Native App Version Retrieval via `SystemActionsGateway`)**:
  - `SystemActionsGateway` (`lib/services/system_actions_gateway.dart`) MUST add `Future<String?> getAppVersion()`.
  - `AndroidSystemActionsGateway.getAppVersion()` MUST invoke `MethodChannel('it.radeox.taricordi/system').invokeMethod<String>('getAppVersion')`, catching `MissingPluginException` and `PlatformException` and returning `null` on failure.
  - `MainActivity.kt` (`android/app/src/main/kotlin/it/radeox/taricordi/MainActivity.kt`) MUST handle `"getAppVersion"` on `SYSTEM_CHANNEL_NAME` by reading `packageManager.getPackageInfo(packageName, ...).versionName` (using `PackageManager.PackageInfoFlags.of(0)` on API 33+ and the legacy overload on API < 33) and returning the `versionName` string (or `null` if unavailable).
  - `FakeSystemActionsGateway` MUST implement `getAppVersion()` returning a configurable `String? appVersion` (default `'1.1.2'`).
  - `lib/providers/app_providers.dart` MUST expose `appVersionProvider` (`FutureProvider<String?>`) backed by `systemActionsGatewayProvider.getAppVersion()`.

- **REQ-4 (Settings Footer Version Display)**:
  - In `SettingsScreen` (`lib/ui/screens/settings_screen.dart`), inside the bottom footer links row directly after the **Source Code** link (`Key('settings_source_code_link')`):
    - When `appVersionProvider` resolves to a non-null, non-blank string (e.g. `'1.1.2'`), render a `'·'` separator followed by a non-interactive version label with `Key('settings_app_version')` displaying `'v<trimmedVersion>'` (without duplicating a leading `'v'`/`'V'` if already present).
    - The version label MUST match the muted style of **Privacy Policy** and **Source Code** (`Theme.of(context).colorScheme.onSurfaceVariant` and `Theme.of(context).textTheme.bodySmall`) and sit inline on the same horizontal row (using `Wrap` with `alignment: WrapAlignment.center` and `crossAxisAlignment: WrapCrossAlignment.center` so narrow screens wrap gracefully without overflow).
    - When `appVersionProvider` is loading, errors, or resolves to `null` or whitespace-only, neither the trailing `'·'` separator nor `Key('settings_app_version')` MUST be rendered.

### 2.2 Data Models, Schemas & Contracts

- **New Dart Utility (`lib/domain/dose_formatting.dart`)**:
  - `String formatExactQuantity(double value)`
  - `AppLocalizations resolveNotificationLocalizations(LocalePreference preference, {Locale? systemLocale})`
  - `String formatDoseNotificationLabel(ScheduledDose dose, AppLocalizations l10n)`
  - `String formatDosesNotificationBody(Iterable<ScheduledDose> doses, AppLocalizations l10n)`
- **Updated Domain Model (`lib/domain/alarm_models.dart`)**:
  - `ActiveReminderEvent`: adds optional `final String? notificationBody;` parameter (default `null`, preserving full backwards compatibility).
- **Updated Gateway & Provider**:
  - `SystemActionsGateway`: adds `Future<String?> getAppVersion();`
  - `MethodChannel('it.radeox.taricordi/system')`: adds `'getAppVersion'` -> `String?` (`versionName` from Android `PackageManager`).
  - `appVersionProvider` in `lib/providers/app_providers.dart`: `FutureProvider<String?>`.
- **Database Schema Changes**: None.
- **New Third-Party Dependencies**: None (uses existing `it.radeox.taricordi/system` MethodChannel).

### 2.3 Edge Cases & Error Handling

- **Fractional Quantities**: Quantities such as `0.5`, `1.25`, or `0.125` MUST appear verbatim (e.g. `Drops (0.125 ml)`), while whole-number doubles such as `1.0` or `2.0` MUST NOT show `.0` (e.g. `Aspirin (1 pill(s))`, `Ibuprofen (2 tablet(s))`).
- **Custom Unit Blank or Null**: If `medicine.unit == MeasurementUnit.custom` and `customUnitLabel` is `null` or whitespace-only, the formatter MUST fall back to `l10n.unitCustom` (`"Custom"` in English, `"Personalizzato"` in Italian) rather than producing a trailing space like `Med (1 )`.
- **Custom Unit With Surrounding Whitespace**: `customUnitLabel: '  vials  '` MUST be trimmed to `'vials'`.
- **Locale Switching**: When the user switches `AppSettings.localePreference` (e.g. `en` -> `it`), `SettingsScreen._updateSettings` triggers `resyncNextAlarm`, immediately updating the scheduled alarm's `body` and `DoseRef.label` values to Italian units (e.g. `Aspirin (1 pillola/e)`).
- **Unavailable / Blank App Version or Channel Failure**: If `getAppVersion()` returns `null`, `''`, `'   '`, or throws `MissingPluginException` / `PlatformException`, `SettingsScreen` MUST still render **Privacy Policy** and **Source Code** normally with zero errors and no dangling `'·'` separator.
- **Version String Already Prefixed With `v`**: If `getAppVersion()` returns `'v1.1.2'`, `SettingsScreen` MUST display `'v1.1.2'` (not `'vv1.1.2'`).

## 3. Non-Goals & Boundaries (What NOT to do)

- Do NOT add third-party packages such as `package_info_plus` to `pubspec.yaml`; version lookup MUST use the existing `it.radeox.taricordi/system` MethodChannel.
- Do NOT include the Android `versionCode` / build number (e.g. `+6`) in the Settings footer; display `v<versionName>` only.
- Do NOT alter the database schema (`AppDatabase` tables or migrations).
- Do NOT change the notification title (`"Taricordi"`), notification channel IDs, alarm scheduling logic, or `LockscreenReminderScreen` UI layout.
- Do NOT make the version label interactive (no tap handler, easter egg, or external link).

## 4. Acceptance Criteria

- **AC-1** (covers REQ-1, REQ-2): Given medicines with whole (`1.0`, `MeasurementUnit.pills`), fractional (`0.25`, `MeasurementUnit.mg`; `2.5`, `MeasurementUnit.ml`), and custom (`3.0`, `MeasurementUnit.custom`, `customUnitLabel: '  vials  '`) doses scheduled together with `LocalePreference.en`, when `ReminderCoordinator.resyncNextAlarm` schedules the alarm, then `AlarmPayload.body` and every `DoseRef.label` contain the exact formatted quantity and unit (e.g. `Aspirin (1 pill(s))`, `MedB (0.25 mg)`, `Syrup (2.5 ml)`, `Ampoule (3 vials)`) with no `.0` on whole numbers.
- **AC-2** (covers REQ-1, REQ-2): Given `AppSettings.localePreference == LocalePreference.it` and a medicine with `MeasurementUnit.pills` and `MeasurementUnit.drops`, when `ReminderCoordinator.resyncNextAlarm` and `ReminderCoordinator.handleAlarmTriggered` run, then `AlarmPayload.body`, `DoseRef.label`, and `ActiveReminderEvent.notificationBody` use Italian unit labels (`pillola/e`, `goccia/e`); and when `AndroidAlarmPlatformGateway.showStandardNotification` / `showLockscreenAlarm` serializes an `ActiveReminderEvent` over the MethodChannel, the outgoing `body` and `payloadJson` dose labels include the exact formatted quantity and measurement unit (never raw `1.0`).
- **AC-3** (covers REQ-1, Section 2.3 — Edge/Negative Case): Given a medicine with `MeasurementUnit.custom` and `customUnitLabel` set to `null` or whitespace (`'   '`), when formatted for English or Italian notifications, then it falls back to `"Custom"` / `"Personalizzato"` with no trailing whitespace before `)`.
- **AC-4** (covers REQ-3, REQ-4): Given `SettingsScreen` rendered with `FakeSystemActionsGateway` returning `appVersion = '1.1.2'`, then `Key('settings_app_version')` is rendered inline to the right of `Key('settings_source_code_link')` on the same horizontal row, displays `'v1.1.2'`, uses `bodySmall` with `onSurfaceVariant` color matching the footer links, and `MainActivity.kt` registers the `'getAppVersion'` handler on `it.radeox.taricordi/system`.
- **AC-5** (covers REQ-3, REQ-4, Section 2.3 — Negative/Fallback Case): Given `FakeSystemActionsGateway` returning `appVersion = null` or `'   '`, when `SettingsScreen` is rendered, then `Key('settings_app_version')` is NOT rendered, only a single `'·'` separator appears (between Privacy Policy and Source Code), and no error is thrown; and given `appVersion = 'v2.0.0'`, it renders `'v2.0.0'` without a duplicate `'v'`.

## 5. Verification & Test Strategy

- **Test Levels**:
  - Unit tests for `formatExactQuantity`, `resolveNotificationLocalizations`, `formatDoseNotificationLabel`, `formatDosesNotificationBody`, `ReminderCoordinator` notification payload/event formatting (English, Italian, fractional, custom units), and `AndroidAlarmPlatformGateway` MethodChannel serialization (`showStandardNotification` / `showLockscreenAlarm`).
  - Widget tests for `SettingsScreen` footer version display (present, inline after Source Code, styled with `bodySmall` + `onSurfaceVariant`, already-prefixed `'v'`, and omitted when `null`/blank).
  - Static/Contract test verifying `MainActivity.kt` registers `"getAppVersion"` on `it.radeox.taricordi/system` and reads `PackageManager` `versionName`.
- **Target Test Files**:
  - `tests/notification_dosage_units_test.dart` (AC-1, AC-2, AC-3)
  - `tests/settings_app_version_test.dart` (AC-4, AC-5)
  - *Existing test assertions superseded by SPEC-007 REQ-1/REQ-2* (asserted old unitless format):
    - `tests/reminder_coordinator_test.dart` line 414 (`'Aspirin (1)'` -> `'Aspirin (1 pill(s))'`)
    - `tests/overdue_re_remind_test.dart` lines 184 & 188 (`'EveningEarly (1)'` / `'EveningMain (2)'` -> with unit)
    - `tests/alarm_platform_bridge_test.dart` line 266 (`'Magnesium (1)'` -> `'Magnesium (1 pill(s))'`)
- **Mocks / Fixtures Needed**:
  - In-memory Drift `AppDatabase(NativeDatabase.memory())`, `FakeAlarmPlatformGateway`, `FakeSystemActionsGateway`, mock `MethodChannel` handler for `AndroidAlarmPlatformGateway` & `AndroidSystemActionsGateway`.
- **Test Runner Command**:
  - `flutter analyze && flutter test tests/`
