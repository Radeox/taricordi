---
id: SPEC-009
title: "Medicine Editor Layout Refresh & Recipient Support"
status: completed
depends_on:
  - SPEC-008
supersedes: null
refs:
  - specs/SPEC-001-project-bootstrap-core-domain-models-local-database.md
  - specs/SPEC-004-liquid-glass-ui-navigation-lockscreen-reminder-overlay.md
  - specs/SPEC-005-json-backup-importexport-external-links-lockscreen-snooze-polish.md
  - specs/SPEC-007-notification-dosage-units-settings-app-version.md
created_at: 2026-12-16
completed_at: 2026-12-16
test_files:
  - tests/medicine_editor_layout_and_recipient_test.dart
  - tests/recipient_model_and_migration_test.dart
  - tests/recipient_notifications_and_backup_test.dart
  - tests/recipient_ui_chips_test.dart
---



# SPEC-009: Medicine Editor Layout Refresh & Recipient Support

## 1. Context & Motivation (Why)

Two usability improvements are needed in the medication management flow of Taricordi:

1. **Cleaner, Better-Ordered Medicine Editor (`MedicineEditorScreen`)**: Currently, `MedicineEditorScreen` places section titles (`Frequency`, `Reminder times`) *inside* the glass cards, omits titles on other cards (`Medicine`, `Stock tracking`), puts the `Notes` field at the top inside the first card, and separates **Measurement unit** (Card 1) from **Dose quantity** (Card 3) by putting **Frequency** (Card 2) in between. Moving all section titles *outside* the glass cards with matching accent icons (identical to `SettingsScreen`), swapping Cards 2 and 3 so exact dose quantities sit immediately below the measurement unit, and moving notes to the bottom makes the form visually consistent with Settings and faster to fill out.
2. **Optional Recipient ("For Whom") Support Without Management Overhead**: Caregivers and families often track medications for multiple people (or pets) on one device. Adding an optional `recipient` field right above **Notes** at the bottom of the editor—populated dynamically from the unique recipients already used by saved medicines, plus inline entry for creating a new recipient with no separate management screen—keeps the UI lightweight while surfacing who each medicine belongs to in reminder notifications, the Medicines list, Today/Calendar dose cards, Medicine Detail, and the Lockscreen reminder popup.

## 2. Requirements & Behavior (What)

### 2.1 Functional Requirements

- **REQ-1**: **Database Schema v3, Domain Model, Validation & Dynamic Unique Recipients** —
  - Add a nullable `recipient` text column (`TextColumn get recipient => text().nullable()();`, SQL column name `'recipient'`) to `Medicines` in `lib/data/database/app_database.dart`.
  - Bump `AppDatabase.schemaVersion` from `2` to `3` and implement an idempotent upgrade step in `MigrationStrategy.onUpgrade`: when `from < 3`, execute `await migrator.addColumn(medicines, medicines.recipient);`. Regenerate `lib/data/database/app_database.g.dart`.
  - Add optional `final String? recipient;` (default `null`) to both `Medicine` and `MedicineDraft` in `lib/domain/models.dart`.
  - In `DomainValidators.validateMedicineDraft` (`lib/domain/validators.dart`):
    - If `draft.recipient != null` and `draft.recipient!.trim().length > 50`, throw `DomainValidationException(code: 'invalid_recipient', field: 'recipient', message: 'Recipient must be at most 50 characters.')`.
    - `null` or whitespace-only `recipient` values are valid and represent "no recipient".
  - In `MedicineRepository` (`lib/data/repositories/medicine_repository.dart`):
    - Normalize `draft.recipient` on save (`createMedicine` and `updateMedicine`): trim leading/trailing whitespace and store `null` if the trimmed result is empty.
    - Map `row.recipient` in `_mapMedicine`.
    - Expose `Future<List<String>> getDistinctRecipients()` (and a pure helper `List<String> extractDistinctRecipients(Iterable<MedicineWithSlots> medicines)` used by a Riverpod provider `distinctRecipientsProvider`) that returns all distinct non-null, non-blank recipients across stored medicines, trimmed, deduplicated case-insensitively (retaining the lexicographically first casing when variants differ only by case), and sorted alphabetically case-insensitively (with case-sensitive tiebreaker).
    - Recipients are derived exclusively from the `medicines` table; editing or deleting the last medicine referencing a recipient removes that recipient from the distinct list automatically.

- **REQ-2**: **Medicine Editor External Section Headers With Icons & Card Reordering** —
  - Extract a reusable `GlassSectionHeader` widget in `lib/ui/widgets/glass_surface.dart` matching `SettingsScreen`'s `_SectionHeader` styling (`Padding(left: 4, bottom: 8)`, `Row` with `Icon(icon, size: 19, color: LiquidGlassTheme.readableAccent(context))`, `SizedBox(width: 8)`, and `Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.2))`), and replace `_SectionHeader` in `SettingsScreen` with `GlassSectionHeader`.
  - Update `MedicineEditorScreen` (`lib/ui/screens/medicine_editor_screen.dart`) so every card is preceded by an external `GlassSectionHeader` with an icon, and NO section title (`l10n.recurrenceLabel`, `l10n.doseTimesLabel`) is rendered inside a `GlassSurface` box.
  - Render the 5 editor sections in the following exact top-to-bottom order (with `SizedBox(height: 16)` spacing between sections):
    1. **Medicine** (`Key('editor_section_medicine')`, icon `Icons.medication_outlined`, title `l10n.medicineSection`):
       - `TextField` for medicine name (`Key('medicine_name_input')`)
       - Icon selector `ChoiceChip` wrap (`MedicineIcon.values`)
       - Measurement unit `DropdownButtonFormField` (`Key('unit_dropdown')`) and conditional custom unit `TextField` (`Key('custom_unit_input')`)
       - *(Intake notes MUST NOT appear in Card 1)*
    2. **Reminder times** (`Key('editor_section_dose_times')`, icon `Icons.schedule_rounded`, title `l10n.doseTimesLabel`) — *swapped from 3rd to 2nd so dose quantity is directly adjacent to measurement unit*:
       - Dose slot rows (`Key('slot_time_$i')`, `Key('slot_quantity_$i')`, optional delete button)
       - Add time button (`Key('add_slot_button')`)
    3. **Frequency** (`Key('editor_section_recurrence')`, icon `Icons.repeat_rounded`, title `l10n.recurrenceLabel`) — *swapped from 2nd to 3rd*:
       - Recurrence `ChoiceChip`s (`Key('recurrence_daily')`, `Key('recurrence_everyXDays')`, `Key('recurrence_specificWeekdays')`, `Key('recurrence_monthly')`) + conditional interval/weekdays/day-of-month inputs
       - Start date and End date `ListTile`s
    4. **Stock tracking** (`Key('editor_section_stock')`, icon `Icons.inventory_2_outlined`, title `l10n.stockSection`):
       - Track stock `SwitchListTile` (`Key('track_stock_switch')`) + conditional `Key('stock_quantity_input')` and `Key('low_stock_threshold_input')`
    5. **Additional details** (`Key('editor_section_details')`, icon `Icons.person_outline_rounded`, title `l10n.additionalDetailsSection`):
       - Recipient selector (REQ-3) placed **above** the notes field
       - Intake notes `TextField` (`Key('medicine_notes_input')`) placed at the **bottom** of Card 5 (immediately above the Save button)

- **REQ-3**: **Recipient Picker in Medicine Editor — Existing Chips + New Entry Input** —
  - Inside Card 5 of `MedicineEditorScreen`, above `Key('medicine_notes_input')`:
    - Watch `distinctRecipientsProvider` (derived from `medicinesStreamProvider`).
    - When `distinctRecipients` is non-empty, render a `Wrap(spacing: 8, runSpacing: 6)` of selectable `ChoiceChip`s (`Key('recipient_chip_${name.toLowerCase()}')`, label `Text(name)`):
      - A chip is marked `selected: true` when the current trimmed recipient text matches that chip's label case-insensitively.
      - Tapping an unselected chip sets the recipient controller text to that chip's label.
      - Tapping an already-selected chip clears the recipient controller text (deselecting it and reverting to no recipient).
    - Always render an optional free-text `TextField` (`Key('medicine_recipient_input')`) with `labelText: l10n.recipientLabel`, `hintText: l10n.recipientHint`, and a suffix clear `IconButton` (`Key('recipient_clear_button')`) shown whenever the field is non-empty:
      - Typing a new name creates a new recipient entry on save (trimmed).
      - Typing a name matching an existing chip (case-insensitively after trim) highlights that chip as selected.
      - Leaving the field blank or clearing it saves `recipient: null`.
    - When editing an existing medicine (`widget.existing != null`), pre-populate `Key('medicine_recipient_input')` with `med.recipient ?? ''`.
    - No separate recipient management screen, settings option, or standalone CRUD dialog MUST exist anywhere in the app.

- **REQ-4**: **Recipient Display in Reminder Notifications** —
  - Update `formatDoseNotificationLabel(ScheduledDose dose, AppLocalizations l10n)` in `lib/domain/dose_formatting.dart`:
    - When `dose.medicine.recipient` is non-null and non-blank after trimming (`trimmed`), return:
      ```text
      <medicine.name> (<exactQuantity> <unitLabel>) — <trimmed>
      ```
      using the exact separator `' — '` (space, U+2014 em-dash, space).
    - When `dose.medicine.recipient` is `null` or whitespace-only, return the exact SPEC-007 format without any trailing separator:
      ```text
      <medicine.name> (<exactQuantity> <unitLabel>)
      ```
  - Multi-dose notification bodies (`formatDosesNotificationBody`) MUST continue joining per-dose labels with `', '` (e.g. `Aspirin (1 pill(s)) — Mario, Syrup (5 ml) — Anna, Vitamin D (2 drop(s))`).
  - Because `ReminderCoordinator.resyncNextAlarm`, `ReminderCoordinator.handleAlarmTriggered`, and `AndroidAlarmPlatformGateway._serializeEvent` all format `AlarmPayload.body`, `DoseRef.label`, and `ActiveReminderEvent.notificationBody` via `lib/domain/dose_formatting.dart`, the recipient MUST appear consistently in scheduled alarms, upcoming alarm queues, background-merged overdue/re-remind notifications, standard notifications, and lockscreen alarm notifications.

- **REQ-5**: **Recipient Chip Across App UI Surfaces** —
  - Add a reusable compact `RecipientChip` widget in `lib/ui/widgets/glass_surface.dart` that accepts `String? recipient`:
    - When `recipient == null` or `recipient.trim().isEmpty`, return `const SizedBox.shrink()`.
    - Otherwise render a pill-shaped `DecoratedBox` (`GlassTokens.pillBorderRadius`, subtle tinted surface with border using `LiquidGlassTheme.readableAccent(context)`) containing `Icon(Icons.person_outline_rounded, size: 13)` and `Text(recipient.trim())`.
  - Display `RecipientChip` on all four UI surfaces when `medicine.recipient` is non-empty (and omit it when null/blank):
    1. **Medicines list (`lib/ui/screens/medicines_screen.dart`)**: Inside `_MedicineListCard` with `Key('medicine_recipient_chip_${med.id}')`, placed in a `Wrap(spacing: 8, runSpacing: 6)` below the title/schedule row alongside the remaining-stock pill (when tracked).
    2. **Medicine detail screen (`lib/ui/screens/medicine_detail_screen.dart`)**: Inside the top header card with `Key('detail_recipient_chip')`, positioned directly below the medicine name (above notes).
    3. **Today / Calendar screen (`lib/ui/screens/calendar_screen.dart`)**:
       - Inside `_DoseCard` with `Key('dose_recipient_chip_${dose.medicine.id}')`.
       - Inside `_ResolvedDoseCard` with `Key('resolved_recipient_chip_${dose.medicine.id}')`.
       - Inside `_showDoseActionSheet` header with `Key('sheet_recipient_chip')`.
    4. **Lockscreen reminder popup (`lib/ui/screens/lockscreen_reminder_screen.dart`)**: Inside each reminder item card with `Key('lockscreen_recipient_chip_${item.dose.medicine.id}')`.

- **REQ-6**: **Backwards-Compatible JSON Backup Export & Import** —
  - Update `MedicineBackupService` (`lib/services/medicine_backup_service.dart`) while keeping `currentSchemaVersion = 1`:
    - `_encodeMedicine` MUST emit `'recipient': m.recipient` (nullable string) in each medicine JSON object.
    - `_parseMedicineEntry` MUST read `map['recipient']`:
      - If absent or `null`, parse as `null` (100% backwards-compatible with pre-SPEC-009 backup files).
      - If present and not a `String`, throw `DomainValidationException(code: 'invalid_backup_format', field: 'medicines[$index].recipient', message: 'Recipient must be a string.')`.
      - If present as a `String`, trim and convert blank strings to `null`; length validation (`<= 50`) is enforced by `DomainValidators.validateMedicineDraft`.
    - Update `_signature(...)` to include the normalized recipient (`(recipient ?? '').trim().toLowerCase()`) alongside normalized name and sorted slots, so two medicines with the same name and schedule slots assigned to *different* recipients (e.g. `Aspirin` at 08:00 for `Mario` vs `Anna`, or `Mario` vs unassigned) are imported as distinct medicines rather than skipped as duplicates, while identical `(name, recipient, slots)` entries remain deduplicated.

- **REQ-7**: **English & Italian Localization** —
  - Add the following localization keys to both `lib/l10n/app_en.arb` and `lib/l10n/app_it.arb`, and regenerate `lib/l10n/generated/app_localizations*.dart`:
    - `medicineSection`: `"Medicine"` (EN) / `"Farmaco"` (IT)
    - `additionalDetailsSection`: `"Additional details"` (EN) / `"Dettagli aggiuntivi"` (IT)
    - `recipientLabel`: `"For whom (optional)"` (EN) / `"Per chi (opzionale)"` (IT)
    - `recipientHint`: `"e.g. Mom, Dad, or enter a new name"` (EN) / `"es. Mamma, Papà, o inserisci un nuovo nome"` (IT)

- **REQ-8**: **App Version Bump (`pubspec.yaml`)** —
  - Bump `version` in `pubspec.yaml` by a minor `.1` increment (and increment the build number) from `1.1.5+8` to `1.2.0+9`.

### 2.2 Data Models, Schemas & Contracts

- **SQLite / Drift Schema (`lib/data/database/app_database.dart`)**:
  - `AppDatabase.schemaVersion`: `2` -> `3`.
  - Table `medicines`: adds column `recipient TEXT NULL`.
  - Migration `from < 3`: `await migrator.addColumn(medicines, medicines.recipient);`.
- **Domain Models (`lib/domain/models.dart`)**:
  - `Medicine`: adds `final String? recipient;` (optional constructor parameter, default `null`).
  - `MedicineDraft`: adds `final String? recipient;` (optional constructor parameter, default `null`).
- **Repository & Providers**:
  - `MedicineRepository.getDistinctRecipients()` -> `Future<List<String>>`
  - `extractDistinctRecipients(Iterable<MedicineWithSlots> medicines)` -> `List<String>`
  - `distinctRecipientsProvider` in `lib/providers/app_providers.dart` -> `Provider<List<String>>`
- **Reusable UI Widgets (`lib/ui/widgets/glass_surface.dart`)**:
  - `GlassSectionHeader({Key? key, required IconData icon, required String title})`
  - `RecipientChip({Key? key, required String? recipient})`
- **Notification Formatting (`lib/domain/dose_formatting.dart`)**:
  - `formatDoseNotificationLabel(ScheduledDose dose, AppLocalizations l10n)`:
    - Without recipient: `'<name> (<exactQty> <unit>)'`
    - With recipient: `'<name> (<exactQty> <unit>) — <trimmedRecipient>'`
- **JSON Backup Format (`lib/services/medicine_backup_service.dart`)**:
  - `schemaVersion`: remains `1`.
  - Each medicine object adds optional nullable key `'recipient': String?`.
- **Package Metadata (`pubspec.yaml`)**:
  - `version`: bumped from `1.1.5+8` to `1.2.0+9`.
- **New Third-Party Dependencies**: None.

### 2.3 Edge Cases & Error Handling

- **Blank / Whitespace-Only Recipient**: Entering `'   '` in `Key('medicine_recipient_input')` or importing `'recipient': '   '` in JSON MUST normalize to `null` (no chip rendered, no `' — '` in notifications, not listed in `distinctRecipientsProvider`).
- **Leading / Trailing Whitespace**: `'  Mario  '` MUST be trimmed to `'Mario'` on persistence, backup import, and display.
- **Recipient Exceeding Max Length (> 50 chars)**: Submitting a recipient longer than 50 trimmed characters in `MedicineEditorScreen` MUST NOT persist the medicine and MUST display the inline `Key('editor_validation_error')` banner; `MedicineRepository` and `MedicineBackupService` MUST reject it with `DomainValidationException(code: 'invalid_recipient', field: 'recipient', ...)`.
- **Case-Insensitive Deduplication of Existing Recipients**: If existing medicines store `'Mario'` and `'mario'`, `distinctRecipientsProvider` / `getDistinctRecipients()` MUST list only one unique chip (e.g., `'Mario'`, lexicographically first) and MUST NOT show duplicate chips.
- **Last Medicine With a Recipient Edited or Deleted**: If the only medicine assigned to `'Grandma'` has its recipient cleared or is deleted, `'Grandma'` immediately disappears from `distinctRecipientsProvider` and the editor chips.
- **Legacy v1 Database Upgrade (`schemaVersion` 2 -> 3)**: Existing rows in `medicines` created under schema v1 or v2 MUST migrate cleanly with `recipient = NULL` and zero data loss.
- **Legacy v1 JSON Backup Import**: Backup JSON files exported before SPEC-009 (without a `'recipient'` key) MUST import cleanly with `recipient = null`.
- **Invalid Backup Recipient Type**: A backup JSON entry containing `'recipient': 123` or `'recipient': []` MUST abort the entire import transaction (all-or-nothing) with `DomainValidationException(code: 'invalid_backup_format', field: 'medicines[i].recipient', ...)`.
- **Same Medicine Name & Slots for Different Recipients**: Creating or importing `'Aspirin'` at `08:00` for `'Mario'` and `'Aspirin'` at `08:00` for `'Anna'` MUST succeed and MUST NOT be rejected or skipped as duplicates.

## 3. Non-Goals & Boundaries (What NOT to do)

- Do NOT create a separate `recipients` database table, a recipient management screen, a rename/delete recipient manager, or a recipient filter bar on the Medicines or Calendar screens.
- Do NOT change the notification title (`'Taricordi'`), Android notification channels, native Kotlin alarm scheduling logic (`AlarmHelper.kt`, `NativeAlarmScheduler.kt`, `TaricordiAlarmReceiver.kt`), or `MainActivity.kt`.
- Do NOT make `recipient` required; medicines without a recipient MUST continue working identically to SPEC-007/SPEC-008.
- Do NOT bump `MedicineBackupService.currentSchemaVersion` above `1` (keep full backwards compatibility with v1 backups).
- Do NOT rename or remove existing widget `Key`s on `MedicineEditorScreen`, `MedicinesScreen`, `MedicineDetailScreen`, `CalendarScreen`, `LockscreenReminderScreen`, or `SettingsScreen`.

## 4. Acceptance Criteria

- **AC-1** (covers REQ-1): Given a SQLite database at schema version 2 containing an existing medicine row, when `AppDatabase` opens and runs its v2 -> v3 migration, then the existing medicine is preserved with `recipient == null`; and given `MedicineRepository.createMedicine` / `updateMedicine` with `recipient: '  Mario  '`, `'mario'`, `'Anna'`, and `'   '`, then trimmed non-empty recipients are persisted, whitespace-only normalizes to `null`, `getDistinctRecipients()` returns `['Anna', 'Mario']` (deduplicated case-insensitively and sorted), and deleting/clearing `'Anna'` removes `'Anna'` from `getDistinctRecipients()`.
- **AC-2** (covers REQ-1, Section 2.3 — Negative/Validation Case): Given a `MedicineDraft` whose trimmed `recipient` exceeds 50 characters, when `DomainValidators.validateMedicineDraft` or `MedicineRepository.createMedicine` is called, then a `DomainValidationException` with `code == 'invalid_recipient'` and `field == 'recipient'` is thrown and zero rows are inserted; and when submitted via `MedicineEditorScreen`, `Key('editor_validation_error')` is shown.
- **AC-3** (covers REQ-2, REQ-7): Given `MedicineEditorScreen` rendered in English or Italian, then all 5 sections render external `GlassSectionHeader` widgets (with icons) outside their `GlassSurface` boxes in the exact vertical order: `editor_section_medicine` < `editor_section_dose_times` < `editor_section_recurrence` < `editor_section_stock` < `editor_section_details`, NO section title text appears inside the `GlassSurface` boxes for frequency or reminder times, `Key('medicine_recipient_input')` appears above `Key('medicine_notes_input')` inside Card 5, and `SettingsScreen` renders all its section headers (`Appearance`, `Language`, `Reminder delivery`, `Reminder timing`, `Backup & Data`) using `GlassSectionHeader`.
- **AC-4** (covers REQ-3): Given existing medicines with recipients `'Mario'` and `'Anna'` (and one medicine with `recipient: null`), when opening `MedicineEditorScreen`:
  - Existing unique recipient chips (`recipient_chip_anna`, `recipient_chip_mario`) are rendered above `medicine_notes_input`.
  - Tapping `recipient_chip_mario` populates `medicine_recipient_input` with `'Mario'` and marks the chip selected; tapping `recipient_chip_mario` again clears `medicine_recipient_input` and deselects it.
  - Typing a new recipient `'Nonna'` into `medicine_recipient_input` and saving persists `recipient == 'Nonna'` and makes `recipient_chip_nonna` appear on subsequent opens of `MedicineEditorScreen`.
  - Opening `MedicineEditorScreen(existing: ...)` pre-populates `medicine_recipient_input` and selects the matching chip.
- **AC-5** (covers REQ-4): Given scheduled doses where Medicine A (`Aspirin`, `1.0` `pills`) has `recipient: 'Mario'`, Medicine B (`Syrup`, `5.0` `ml`) has `recipient: 'Anna'`, and Medicine C (`Vitamin D`, `2.0` `drops`) has `recipient: null`, when `ReminderCoordinator.resyncNextAlarm` and `ReminderCoordinator.handleAlarmTriggered` run (in English and Italian) and `AndroidAlarmPlatformGateway` serializes the event, then `AlarmPayload.body`, `DoseRef.label`, and `ActiveReminderEvent.notificationBody` format doses with recipients as `Aspirin (1 pill(s)) — Mario` / `Aspirin (1 pillola/e) — Mario` and `Syrup (5 ml) — Anna`, while Medicine C renders `Vitamin D (2 drop(s))` with NO trailing `' — '`.
- **AC-6** (covers REQ-5): Given a medicine with `recipient: 'Mario'` and a second medicine with `recipient: null`, when rendering:
  - `MedicinesScreen`, `Key('medicine_recipient_chip_<idWithRecipient>')` displays `'Mario'` while no recipient chip is rendered for the recipient-less medicine;
  - `MedicineDetailScreen`, `Key('detail_recipient_chip')` displays `'Mario'` when present and is omitted when `null`;
  - `CalendarScreen` (pending `_DoseCard`, resolved `_ResolvedDoseCard`, and dose action bottom sheet), the respective recipient chip keys display `'Mario'` when present and are omitted when `null`;
  - `LockscreenReminderScreen`, `Key('lockscreen_recipient_chip_<id>')` displays `'Mario'` when present and is omitted when `null`.
- **AC-7** (covers REQ-6, Section 2.3 — Backwards Compatibility & Negative Case): Given medicines with and without `recipient`, when `MedicineBackupService.exportToJson` exports and `importFromJson` imports:
  - Exported JSON retains `schemaVersion == 1` and includes `'recipient'` on each medicine entry, round-tripping accurately on import.
  - Importing a legacy v1 backup JSON lacking the `'recipient'` key succeeds with `recipient == null`.
  - Importing two medicines with identical name and time slots but different recipients (`'Mario'` vs `'Anna'`) imports both (0 skipped duplicates), while re-importing the same `(name, recipient, slots)` skips it as a duplicate.
  - Importing a JSON entry with non-string `'recipient'` (e.g. `123`) throws `DomainValidationException(code: 'invalid_backup_format', field: 'medicines[0].recipient')` and inserts zero medicines.
- **AC-8** (covers REQ-8): Given `pubspec.yaml` after implementing `SPEC-009`, when reading the `version:` field, then it equals `1.2.0+9`.

## 5. Verification & Test Strategy

- **Test Levels**:
  - **Unit / Repository / Migration Tests**: Drift schema v2 -> v3 migration on raw SQLite database, `MedicineRepository` recipient CRUD + trimming/normalization + case-insensitive distinct list, `DomainValidators` length boundary (50 vs 51 chars).
  - **Unit Tests (Notifications & Backup)**: `dose_formatting.dart` + `ReminderCoordinator` + `AndroidAlarmPlatformGateway` serialization with/without recipients (EN/IT), and `MedicineBackupService` export/import round-trip, legacy v1 import, recipient-aware deduplication, and invalid type rejection.
  - **Widget Tests**: `MedicineEditorScreen` layout order, external `GlassSectionHeader` placement, chip select/deselect/new entry creation, edit pre-population, validation error on >50 chars; `MedicinesScreen`, `MedicineDetailScreen`, `CalendarScreen`, and `LockscreenReminderScreen` recipient chip rendering and omission.
- **Target Test Files**:
  - `tests/recipient_model_and_migration_test.dart` (AC-1, AC-2, AC-8)
  - `tests/medicine_editor_layout_and_recipient_test.dart` (AC-2, AC-3, AC-4)
  - `tests/recipient_notifications_and_backup_test.dart` (AC-5, AC-7)
  - `tests/recipient_ui_chips_test.dart` (AC-6)
  - *Existing test note*: In `tests/medicines_flow_test.dart` line 55, `tester.tap(find.byKey(const Key('recurrence_everyXDays')))` previously assumed Recurrence was Card 2 above the fold; if Card 2/3 swap pushes `recurrence_everyXDays` below the default test viewport, it may require `ensureVisible` before tapping (verify during implementation and escalate per Cardinal Rule 9 if an existing frozen test needs adjustment).
- **Mocks / Fixtures Needed**:
  - In-memory Drift `AppDatabase(NativeDatabase.memory())`, raw `sqlite3` v2 database fixture for migration testing, `FakeAlarmPlatformGateway`, `FakeSystemActionsGateway`, mock `MethodChannel` handler for `AndroidAlarmPlatformGateway`.
- **Test Runner Command**:
  - `flutter analyze && flutter test tests/`
