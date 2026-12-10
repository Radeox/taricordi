---
id: SPEC-001
title: "Project Bootstrap, Core Domain Models & Local Database"
status: completed
depends_on: []
supersedes: null
refs: []
created_at: 2026-12-10
completed_at: 2026-12-10
test_files:
  - tests/bootstrap_and_l10n_test.dart
  - tests/dose_log_repository_test.dart
  - tests/medicine_repository_test.dart
  - tests/settings_repository_test.dart
---



# SPEC-001: Project Bootstrap, Core Domain Models & Local Database

## 1. Context & Motivation (Why)

**Taricordi** is an Android-first Flutter medication reminder application (single-user) that tracks recurring medicines, multiple daily dose times with per-slot quantities and units, optional stock/refill quantities, dose history (taken/skipped/delayed), and user preferences (lockscreen popup vs. notification, snooze duration, light/dark liquid glass theme, and EN/IT localization).

Because the repository starts completely empty and runs on a NixOS host without a global Flutter SDK, the first specification must establish:
1. A reproducible Dockerized Flutter + Android development and test environment.
2. A properly configured Flutter project targeting Android (`it.radeox.taricordi`) with localization (`en`, `it`) and Riverpod + Drift dependencies.
3. Strongly typed, validated core domain models and an embedded SQLite database layer (`drift`) with repositories that all subsequent specifications (`SPEC-002` Recurrence Engine, `SPEC-003` Android Alarm & Notification Engine, `SPEC-004` Liquid Glass UI) will build upon.

## 2. Requirements & Behavior (What)

### 2.1 Functional Requirements

- **REQ-1 (Reproducible Docker Environment & Project Bootstrap)**:
  - The repository MUST contain a `Dockerfile` (based on a pinned `ghcr.io/cirruslabs/flutter` stable image with `libsqlite3-dev` / `sqlite3` available for Drift unit tests) and a `docker-compose.yml` defining a `flutter` service that mounts the repository at `/app` and caches pub and Gradle artifacts in named volumes.
  - The repository MUST contain a valid Flutter project named `taricordi` with Android `applicationId` set to `it.radeox.taricordi`, `minSdk` >= 26, and `targetSdk` >= 34.
  - `.gitignore` MUST ignore build artifacts, `.dart_tool/`, and `.sdd_test_checkpoint.json`.
  - Dependencies MUST include `flutter_riverpod`, `drift`, `sqlite3_flutter_libs`, `path_provider`, `path`, `flutter_localizations`, and `intl` (with `drift_dev`, `build_runner`, `sqlite3`, `flutter_lints`, and `flutter_test` in `dev_dependencies`).

- **REQ-2 (Localization Bootstrap)**:
  - Flutter `gen-l10n` MUST be configured (`l10n.yaml`) with `lib/l10n/app_en.arb` (template locale `en`) and `lib/l10n/app_it.arb` (locale `it`).
  - Generated `AppLocalizations` MUST support both `Locale('en')` and `Locale('it')` and include at least the application title (`Taricordi`) and standard unit labels.

- **REQ-3 (Medicine & Dose Schedule Slot Persistence)**:
  - The local database MUST store medicines and their associated daily dose schedule slots (`1..N` slots per medicine, each with `hour`, `minute`, and `quantity`).
  - `MedicineRepository` MUST support atomic creation (`createMedicine`), retrieval by ID (`getMedicineById`), listing/watching all medicines sorted alphabetically by `name` case-insensitively (`getAllMedicines`, `watchAllMedicines`), atomic full update (`updateMedicine`), pause/resume toggling (`setPaused`), stock updates (`updateStock`), and deletion (`deleteMedicine`).
  - Deleting a medicine MUST cascade-delete its `dose_schedule_slots` and `dose_logs` rows via SQLite foreign key constraints (`PRAGMA foreign_keys = ON`).

- **REQ-4 (Domain Validation Rules)**:
  - Before persisting any medicine, slot, dose log, or settings update, domain validation MUST enforce all invariants defined in Section 2.2 and throw a `DomainValidationException` containing a machine-readable `code`, `field`, and human-readable `message` on violation.
  - No partial database writes may occur when validation fails (transactional atomicity).

- **REQ-5 (Dose Log Persistence)**:
  - `DoseLogRepository` MUST support upserting a dose log keyed by `(medicineId, scheduledAt)` (`upsertDoseLog`) so a scheduled dose can transition states (e.g., `delayed` -> `taken` or `skipped`) without creating duplicate rows.
  - `DoseLogRepository` MUST support querying logs by half-open date range `[start, end)` (`getLogsForDateRange`) and by `medicineId` (`getLogsForMedicine`), ordered by `scheduledAt` ascending.

- **REQ-6 (App Settings Persistence)**:
  - `SettingsRepository` MUST persist and retrieve a singleton `AppSettings` record (`id = 1`).
  - On first read when no row exists, `getSettings()` and `watchSettings()` MUST return default values (`reminderMode: lockscreenPopup`, `defaultDelayMinutes: 30`, `themePreference: system`, `localePreference: system`).
  - `updateSettings(AppSettings)` MUST validate and persist changes so subsequent reads and reactive streams emit the updated settings.

### 2.2 Data Models, Schemas & Contracts

#### Enums
- `MeasurementUnit`: `pills`, `tablets`, `capsules`, `ml`, `drops`, `applications`, `puffs`, `mg`, `grams`, `sachets`, `custom`
- `MedicineIcon`: `pill`, `bottle`, `dropper`, `cream`, `inhaler`, `syringe`, `sachet`, `other`
- `RecurrenceType`: `daily`, `everyXDays`, `specificWeekdays`, `monthly`
- `DoseStatus`: `taken`, `skipped`, `delayed`
- `ReminderMode`: `lockscreenPopup`, `notification`
- `ThemePreference`: `system`, `light`, `dark`
- `LocalePreference`: `system`, `en`, `it`

#### SQLite Tables (via Drift `AppDatabase`)
1. **`medicines`**:
   - `id`: `INTEGER PRIMARY KEY AUTOINCREMENT`
   - `name`: `TEXT NOT NULL` (trimmed length `1..100`)
   - `icon`: `TEXT NOT NULL` (`MedicineIcon.name`, default `'pill'`)
   - `unit`: `TEXT NOT NULL` (`MeasurementUnit.name`)
   - `custom_unit_label`: `TEXT NULL` (trimmed length `1..30` iff `unit == custom`, else `NULL`)
   - `notes`: `TEXT NULL` (max 500 chars)
   - `recurrence_type`: `TEXT NOT NULL` (`RecurrenceType.name`)
   - `interval_days`: `INTEGER NULL` (`>= 1` iff `recurrence_type == everyXDays`, else `NULL`)
   - `weekdays_mask`: `INTEGER NULL` (bitmask of ISO weekdays `1..7`, bits `0..6`, non-zero iff `recurrence_type == specificWeekdays`, else `NULL`)
   - `day_of_month`: `INTEGER NULL` (`1..31` iff `recurrence_type == monthly`, else `NULL`)
   - `start_at`: `INTEGER NOT NULL` (UTC epoch milliseconds)
   - `end_at`: `INTEGER NULL` (UTC epoch milliseconds; if non-null, MUST be `>= start_at`)
   - `is_paused`: `INTEGER NOT NULL DEFAULT 0` (boolean)
   - `track_stock`: `INTEGER NOT NULL DEFAULT 0` (boolean)
   - `stock_quantity`: `REAL NULL` (`>= 0` when `track_stock == true`, else `NULL`)
   - `low_stock_threshold`: `REAL NULL` (`>= 0` when `track_stock == true` and non-null, else `NULL`)
   - `created_at`: `INTEGER NOT NULL` (UTC epoch milliseconds)
   - `updated_at`: `INTEGER NOT NULL` (UTC epoch milliseconds)

2. **`dose_schedule_slots`**:
   - `id`: `INTEGER PRIMARY KEY AUTOINCREMENT`
   - `medicine_id`: `INTEGER NOT NULL REFERENCES medicines(id) ON DELETE CASCADE`
   - `hour`: `INTEGER NOT NULL` (`0..23`)
   - `minute`: `INTEGER NOT NULL` (`0..59`)
   - `quantity`: `REAL NOT NULL` (`> 0`)
   - `UNIQUE(medicine_id, hour, minute)`

3. **`dose_logs`**:
   - `id`: `INTEGER PRIMARY KEY AUTOINCREMENT`
   - `medicine_id`: `INTEGER NOT NULL REFERENCES medicines(id) ON DELETE CASCADE`
   - `slot_id`: `INTEGER NULL REFERENCES dose_schedule_slots(id) ON DELETE SET NULL`
   - `scheduled_at`: `INTEGER NOT NULL` (UTC epoch milliseconds)
   - `status`: `TEXT NOT NULL` (`DoseStatus.name`)
   - `quantity_taken`: `REAL NOT NULL` (`>= 0`)
   - `acted_at`: `INTEGER NOT NULL` (UTC epoch milliseconds)
   - `delayed_until`: `INTEGER NULL` (UTC epoch milliseconds; required and `> acted_at` iff `status == delayed`, else `NULL`)
   - `note`: `TEXT NULL` (max 500 chars)
   - `UNIQUE(medicine_id, scheduled_at)`

4. **`app_settings`**:
   - `id`: `INTEGER PRIMARY KEY` (fixed to `1`)
   - `reminder_mode`: `TEXT NOT NULL` (default `'lockscreenPopup'`)
   - `default_delay_minutes`: `INTEGER NOT NULL` (default `30`, valid range `1..1440`)
   - `theme_preference`: `TEXT NOT NULL` (default `'system'`)
   - `locale_preference`: `TEXT NOT NULL` (default `'system'`)

#### Key Contracts
- `AppDatabase(QueryExecutor executor)` constructor MUST be exposed so tests can inject `NativeDatabase.memory()`.
- `DomainValidationException implements Exception`:
  - `final String code;`
  - `final String field;`
  - `final String message;`
- `MedicineWithSlots`: immutable value object pairing a `Medicine` with its `List<DoseScheduleSlot>` ordered by `(hour, minute)` ascending.

### 2.3 Edge Cases & Error Handling

- **Empty/Whitespace Medicine Name**: Creating or updating a medicine with `""` or `"   "` throws `DomainValidationException(field: 'name')`.
- **Custom Unit Invariant**: `unit == MeasurementUnit.custom` with `null` or blank `customUnitLabel` throws `DomainValidationException(field: 'customUnitLabel')`. Non-custom unit with a non-null `customUnitLabel` is normalized to `null` or rejected consistently (spec rule: MUST throw `DomainValidationException(field: 'customUnitLabel')`).
- **Recurrence Parameter Invariants**:
  - `everyXDays` with `intervalDays == null || intervalDays < 1` throws `DomainValidationException(field: 'intervalDays')`.
  - `specificWeekdays` with empty weekdays set or any weekday outside `1..7` throws `DomainValidationException(field: 'weekdays')`.
  - `monthly` with `dayOfMonth == null || dayOfMonth < 1 || dayOfMonth > 31` throws `DomainValidationException(field: 'dayOfMonth')`.
- **Date Range Invariant**: `endAt != null && endAt.isBefore(startAt)` throws `DomainValidationException(field: 'endAt')`.
- **Slot Invariants**:
  - Creating/updating a medicine with an empty `slots` list throws `DomainValidationException(field: 'slots')`.
  - Any slot with `hour < 0 || hour > 23`, `minute < 0 || minute > 59`, or `quantity <= 0` throws `DomainValidationException`.
  - Duplicate `(hour, minute)` slots for the same medicine throw `DomainValidationException(field: 'slots')` and leave the database unmodified (atomic rollback).
- **Stock Invariants**:
  - `trackStock == true` with `stockQuantity == null || stockQuantity < 0` throws `DomainValidationException(field: 'stockQuantity')`.
  - `lowStockThreshold != null && lowStockThreshold < 0` throws `DomainValidationException(field: 'lowStockThreshold')`.
  - `updateStock` with `quantity < 0` or non-existent `medicineId` throws `DomainValidationException` / `StateError` respectively without corrupting state.
- **Dose Log Invariants**:
  - `status == DoseStatus.delayed` with `delayedUntil == null || !delayedUntil.isAfter(actedAt)` throws `DomainValidationException(field: 'delayedUntil')`.
  - `quantityTaken < 0` throws `DomainValidationException(field: 'quantityTaken')`.
  - Upserting a log for an already-logged `(medicineId, scheduledAt)` updates the existing row in place rather than failing with a unique constraint error.
- **Settings Invariants**:
  - `defaultDelayMinutes < 1 || defaultDelayMinutes > 1440` throws `DomainValidationException(field: 'defaultDelayMinutes')`.

## 3. Non-Goals & Boundaries (What NOT to do)

- **No Recurrence Occurrence Expansion**: Calculating which doses fall on a given date, auto-decrementing stock on confirmation, or handling overdue/upcoming schedule projection belongs to `SPEC-002`.
- **No Android Alarms, WakeLocks, Lockscreen Popups, or Notifications**: Native Android alarm scheduling, full-screen intents, and notification channels belong to `SPEC-003`.
- **No Production UI Screens**: Liquid Glass styling, floating bottom navigation bar, Calendar (`Oggi`), Medicines (`Terapia`), and Settings screens belong to `SPEC-004` (only a minimal placeholder `MaterialApp` entry point is included in `SPEC-001`).
- **No Multi-User / Multi-Profile Support**: Taricordi is strictly single-user in v1; do NOT add profile/patient tables or foreign keys.
- **No Weekend-Specific Schedule Overrides**: Different times on weekends are explicitly out of scope.
- **No Cloud Sync or Authentication**: All data is strictly local on-device SQLite.

## 4. Acceptance Criteria

- **AC-1** (covers REQ-1): Given the bootstrapped repository, when running `docker compose run --rm flutter flutter analyze` and `docker compose run --rm flutter flutter test tests/`, then both commands exit with code `0`, `android/app/build.gradle*` configures `applicationId` as `it.radeox.taricordi` with `minSdk >= 26`, and `.gitignore` ignores `.sdd_test_checkpoint.json`.
- **AC-2** (covers REQ-2): Given the generated `AppLocalizations`, when loading `Locale('en')` and `Locale('it')`, then both locales resolve non-empty localized strings for `appTitle` (`"Taricordi"`) and standard measurement units without falling back to null or throwing.
- **AC-3** (covers REQ-3): Given an in-memory `AppDatabase` and `MedicineRepository`, when creating a medicine with 2 distinct dose schedule slots (e.g., `08:00` 1.0 pill and `19:30` 2.0 pills), then `getMedicineById` returns the medicine with both slots ordered chronologically (`08:00`, `19:30`), `getAllMedicines` returns medicines sorted alphabetically by name, and `watchAllMedicines` emits updates when a medicine is added, paused, or updated.
- **AC-4** (covers REQ-3): Given a persisted medicine with dose schedule slots and dose logs, when `deleteMedicine(id)` is called, then the medicine, all its `dose_schedule_slots`, and all its `dose_logs` are removed from the database via foreign key cascade.
- **AC-5** (covers REQ-3): Given a medicine with `trackStock: true` and `stockQuantity: 10.0`, when `updateStock(id, quantity: 30.0, lowStockThreshold: 5.0)` is called, then the persisted `stockQuantity` is `30.0` and `lowStockThreshold` is `5.0`.
- **AC-6** (covers REQ-4): Given invalid medicine or slot inputs (blank name, `custom` unit with blank `customUnitLabel`, `everyXDays` with `intervalDays: 0`, `specificWeekdays` with empty set, `monthly` with `dayOfMonth: 32`, `endAt` before `startAt`, empty slots list, duplicate `(hour, minute)` slots, `quantity <= 0`, or negative `stockQuantity`), when calling `createMedicine` or `updateMedicine`, then a `DomainValidationException` is thrown with the expected `field` and zero rows are inserted or modified.
- **AC-7** (covers REQ-5): Given a persisted medicine, when `upsertDoseLog` is called with `status: delayed` and a valid `delayedUntil` for `(medicineId, scheduledAt)`, and then `upsertDoseLog` is called again for the same `(medicineId, scheduledAt)` with `status: taken`, then only 1 row exists for that `(medicineId, scheduledAt)` with `status: taken` and `delayedUntil: null`, and `getLogsForDateRange` returns only logs inside `[start, end)`.
- **AC-8** (covers REQ-4, REQ-5): Given a `DoseLogDraft` with `status: delayed` and `delayedUntil` null or `<= actedAt` (or `quantityTaken < 0`), when calling `upsertDoseLog`, then a `DomainValidationException` is thrown and no row is persisted.
- **AC-9** (covers REQ-6): Given a fresh database with no settings row, when calling `getSettings()`, then defaults (`lockscreenPopup`, `30`, `system`, `system`) are returned; when calling `updateSettings` with `notification`, `15`, `dark`, `it`, then subsequent `getSettings()` and `watchSettings()` reflect the updated values.
- **AC-10** (covers REQ-4, REQ-6): Given an `AppSettings` with `defaultDelayMinutes: 0` or `1441`, when calling `updateSettings`, then a `DomainValidationException(field: 'defaultDelayMinutes')` is thrown and the existing stored settings remain unchanged.

## 5. Verification & Test Strategy

- **Test Levels**:
  - Unit tests for domain models, enum/bitmask conversions, and `DomainValidationException` rules.
  - Integration tests for `AppDatabase`, `MedicineRepository`, `DoseLogRepository`, and `SettingsRepository` running against real SQLite in-memory (`NativeDatabase.memory()`).
  - Widget/localization unit tests for `AppLocalizations` (`en` and `it`).
- **Target Test Files**:
  - `tests/bootstrap_and_l10n_test.dart` (AC-1, AC-2)
  - `tests/medicine_repository_test.dart` (AC-3, AC-4, AC-5, AC-6)
  - `tests/dose_log_repository_test.dart` (AC-7, AC-8)
  - `tests/settings_repository_test.dart` (AC-9, AC-10)
- **Mocks / Fixtures Needed**:
  - Real in-memory SQLite via Drift `NativeDatabase.memory()` (no repository mocks).
- **Test Runner Command**:
  - `docker compose run --rm flutter flutter test tests/`
