---
id: SPEC-002
title: "Recurrence, Schedule Engine & Stock Tracking"
status: completed
depends_on:
  - SPEC-001
supersedes: null
refs:
  - specs/SPEC-001-project-bootstrap-core-domain-models-local-database.md
created_at: 2026-12-10
completed_at: 2026-12-10
test_files:
  - tests/dose_action_service_test.dart
  - tests/schedule_engine_test.dart
  - tests/stock_service_test.dart
---



# SPEC-002: Recurrence, Schedule Engine & Stock Tracking

## 1. Context & Motivation (Why)

`SPEC-001` established the local SQLite database, core domain models (`Medicine`, `DoseScheduleSlot`, `DoseLog`, `AppSettings`), and repositories. However, medicines store recurrence rules (`daily`, `everyXDays`, `specificWeekdays`, `monthly`) and time slots rather than materialized occurrences.

To power both the Android alarm/lockscreen scheduler (`SPEC-003`) and the Calendar (`Oggi`) & Medicine (`Terapia`) screens (`SPEC-004`), Taricordi needs a deterministic, pure-Dart domain engine that:
1. Expands recurrence rules into concrete `ScheduledDose` occurrences for any past, current, or future date range and groups simultaneous doses.
2. Processes user actions (**Confirm**, **Skip**, **Delay/Snooze**, and **Undo**) atomically alongside stock decrement/restoration.
3. Computes low-stock status, refill operations, and estimated days remaining (e.g., *"Runs out in 2 days"*).
4. Computes the exact next upcoming `ScheduledDoseGroup` so `SPEC-003` can reliably schedule Android exact alarms.

## 2. Requirements & Behavior (What)

### 2.1 Functional Requirements

- **REQ-1 (Recurrence Occurrence Expansion)**:
  - `ScheduleEngine` MUST expand any `MedicineWithSlots` into `ScheduledDose` occurrences within a requested local date/time range `[rangeStart, rangeEnd)` according to the medicine's `recurrenceType`:
    - `daily`: every calendar day on or after `startAt`'s local date.
    - `everyXDays`: calendar days where `(candidateLocalDate - startLocalDate).inDays >= 0` and `daysDelta % intervalDays == 0` (computed using calendar date arithmetic so DST transitions never drift the interval).
    - `specificWeekdays`: calendar days whose ISO weekday (`1 = Mon .. 7 = Sun`) is present in `weekdays`.
    - `monthly`: calendar days matching `min(dayOfMonth, daysInMonth(year, month))` (e.g., `dayOfMonth = 31` fires on Feb 28 in non-leap years, Feb 29 in leap years, and Apr 30 in April).
  - For each matching calendar day, each `DoseScheduleSlot(hour, minute, quantity)` produces a `scheduledAt` local `DateTime(year, month, day, hour, minute)`.
  - Any generated slot strictly before `medicine.startAt` or strictly after `medicine.endAt` (when `endAt != null`) MUST be excluded.
  - When `medicine.isPaused == true`, no new unlogged occurrences are generated; however, previously recorded `DoseLog` entries for that medicine within `[rangeStart, rangeEnd)` MUST still be returned so historical adherence records remain visible.

- **REQ-2 (Log Merging, Overdue Detection & Simultaneous Dose Grouping)**:
  - `ScheduleEngine.getDosesForRange(rangeStart, rangeEnd, {DateTime? now})` MUST merge generated occurrences with persisted `DoseLog`s keyed by `(medicineId, scheduledAt)`.
  - Each `ScheduledDose` MUST expose:
    - `status`: `ScheduledDoseStatus` (`pending`, `taken`, `skipped`, `delayed`).
    - `effectiveDueAt`: `log.delayedUntil` when `status == delayed`, otherwise `scheduledAt`.
    - `isOverdue`: `true` iff `(status == pending || status == delayed)` and `effectiveDueAt.isBefore(now)`.
  - If a dose's `scheduledAt` is outside `[rangeStart, rangeEnd)` (e.g., `23:45` yesterday) but its `status == delayed` and `delayedUntil` falls inside `[rangeStart, rangeEnd)` (e.g., `00:15` today), it MUST be included in `[rangeStart, rangeEnd)` results.
  - `ScheduleEngine.groupByEffectiveTime(List<ScheduledDose>)` MUST group doses sharing the same `effectiveDueAt` (truncated to minute precision) into ordered `ScheduledDoseGroup` objects sorted by `dueAt` ascending, with doses inside each group sorted by `(medicine.name.toLowerCase(), medicine.id)`.

- **REQ-3 (Dose Actions: Confirm, Skip, Delay, Undo)**:
  - `DoseActionService` MUST execute each action atomically inside a single database transaction:
    - `confirmDose(medicineId, scheduledAt, {double? quantityOverride, String? note, DateTime? now})`: upserts a `DoseLog` with `status: taken`, `quantityTaken: quantityOverride ?? slotQuantity`, `actedAt: now`, `delayedUntil: null`, `note: note`.
    - `skipDose(medicineId, scheduledAt, {String? note, DateTime? now})`: upserts a `DoseLog` with `status: skipped`, `quantityTaken: 0`, `actedAt: now`, `delayedUntil: null`, `note: note`.
    - `delayDose(medicineId, scheduledAt, {Duration? delay, DateTime? delayUntil, String? note, DateTime? now})`: resolves `targetTime` as `delayUntil`, or `now.add(delay)`, or `now.add(Duration(minutes: settings.defaultDelayMinutes))`; upserts a `DoseLog` with `status: delayed`, `quantityTaken: 0`, `actedAt: now`, `delayedUntil: targetTime`, `note: note`.
    - `undoDoseAction(medicineId, scheduledAt)`: deletes the `DoseLog` for `(medicineId, scheduledAt)` (returning the occurrence to `pending`).

- **REQ-4 (Atomic Stock Decrement, Restoration & Refill)**:
  - When `medicine.trackStock == true`:
    - `confirmDose`: if the previous log state was NOT `taken`, decrements `stockQuantity` by `quantityTaken`, clamped at `>= 0.0`. If the previous log state WAS already `taken`, adjusts `stockQuantity` by `(previousQuantityTaken - newQuantityTaken)`, clamped at `>= 0.0` (preventing double-decrement).
    - `skipDose`, `delayDose`, or `undoDoseAction`: if the previous log state WAS `taken`, restores `previousLog.quantityTaken` back to `stockQuantity`.
  - When `medicine.trackStock == false`, dose actions MUST NOT modify `stockQuantity` (remains `null`).
  - `StockService.refillStock(medicineId, {required double addedQuantity})` MUST validate `addedQuantity > 0`, verify `trackStock == true`, and atomically increment `stockQuantity` by `addedQuantity`.

- **REQ-5 (Low-Stock Detection & Days-Remaining Projection)**:
  - `StockService.computeStockStatus(MedicineWithSlots medicine, {DateTime? now})` MUST return a `StockStatus` containing:
    - `isTracked`: equals `medicine.trackStock`.
    - `currentQuantity`: `medicine.stockQuantity`.
    - `lowStockThreshold`: `medicine.lowStockThreshold`.
    - `isLowStock`: `true` iff `trackStock == true` and (`stockQuantity == 0` OR (`lowStockThreshold != null && stockQuantity <= lowStockThreshold`)).
    - `estimatedDaysRemaining`: when `trackStock == true` and `medicine.isPaused == false`, simulates upcoming scheduled doses starting at `now` up to `365` days ahead:
      - Returns `0` if `stockQuantity <= 0`.
      - Returns the integer number of calendar days from `now`'s local date until the simulated dose that brings remaining stock to `<= 0`.
      - Returns `null` if `trackStock == false`, `medicine.isPaused == true`, or stock does not run out within `365` days (e.g., no remaining doses before `endAt`).

- **REQ-6 (Next Upcoming Reminder Query for Alarm Scheduling)**:
  - `ScheduleEngine.getNextPendingDoseGroup({required DateTime after, Duration lookahead = const Duration(days: 366)})` MUST return the earliest `ScheduledDoseGroup` across all non-paused medicines whose `effectiveDueAt` is strictly after `after` and within `after.add(lookahead)`, considering both unlogged `pending` occurrences and `delayed` occurrences (using their `delayedUntil`), and excluding `taken` and `skipped` occurrences.
  - Returns `null` if no pending or delayed occurrence exists within `lookahead`.

### 2.2 Data Models, Schemas & Contracts

#### Enums & Value Objects
- `ScheduledDoseStatus`: `pending`, `taken`, `skipped`, `delayed`
- `ScheduledDose`:
  - `final Medicine medicine;`
  - `final DoseScheduleSlot? slot;` (`null` only if a historical log's slot was later removed)
  - `final DateTime scheduledAt;`
  - `final DateTime effectiveDueAt;`
  - `final double expectedQuantity;`
  - `final ScheduledDoseStatus status;`
  - `final DoseLog? log;`
  - `final bool isOverdue;`
- `ScheduledDoseGroup`:
  - `final DateTime dueAt;` (minute-precision `DateTime(y, m, d, h, min)`)
  - `final List<ScheduledDose> doses;` (non-empty, deterministically sorted)
- `StockStatus`:
  - `final bool isTracked;`
  - `final double? currentQuantity;`
  - `final double? lowStockThreshold;`
  - `final bool isLowStock;`
  - `final int? estimatedDaysRemaining;`

#### Services
- `ScheduleEngine(MedicineRepository, DoseLogRepository)`
  - `List<ScheduledDose> expandMedicineForRange(MedicineWithSlots, List<DoseLog>, DateTime rangeStart, DateTime rangeEnd, {DateTime? now})`
  - `Future<List<ScheduledDose>> getDosesForRange(DateTime rangeStart, DateTime rangeEnd, {DateTime? now})`
  - `List<ScheduledDoseGroup> groupByEffectiveTime(List<ScheduledDose> doses)`
  - `Future<ScheduledDoseGroup?> getNextPendingDoseGroup({required DateTime after, Duration lookahead = const Duration(days: 366)})`
- `DoseActionService(AppDatabase, MedicineRepository, DoseLogRepository, SettingsRepository)`
  - `Future<DoseLog> confirmDose(int medicineId, DateTime scheduledAt, {double? quantityOverride, String? note, DateTime? now})`
  - `Future<DoseLog> skipDose(int medicineId, DateTime scheduledAt, {String? note, DateTime? now})`
  - `Future<DoseLog> delayDose(int medicineId, DateTime scheduledAt, {Duration? delay, DateTime? delayUntil, String? note, DateTime? now})`
  - `Future<void> undoDoseAction(int medicineId, DateTime scheduledAt)`
- `StockService(AppDatabase, MedicineRepository, ScheduleEngine)`
  - `Future<double> refillStock(int medicineId, {required double addedQuantity})`
  - `StockStatus computeStockStatus(MedicineWithSlots medicine, {DateTime? now})`

#### Schema Changes
- None (uses the tables defined in `SPEC-001`). `DoseLogRepository` may add `deleteDoseLog(int medicineId, DateTime scheduledAt)` and `getLogForOccurrence(int medicineId, DateTime scheduledAt)` helper methods.

### 2.3 Edge Cases & Error Handling

- **Monthly Clamping (Short Months & Leap Years)**: `dayOfMonth: 31` in Feb 2026 resolves to Feb 28; in Feb 2028 (leap year) resolves to Feb 29; in Apr 2026 resolves to Apr 30.
- **Invalid Range**: `getDosesForRange` with `!rangeEnd.isAfter(rangeStart)` throws `DomainValidationException(field: 'rangeEnd')`.
- **Unknown Medicine**: Calling `confirmDose`, `skipDose`, `delayDose`, `undoDoseAction`, or `refillStock` with a non-existent `medicineId` throws `StateError`.
- **Invalid Action Parameters**:
  - `confirmDose` with `quantityOverride != null && quantityOverride <= 0` throws `DomainValidationException(field: 'quantityOverride')`.
  - `delayDose` with both `delay` and `delayUntil` specified, or `delay <= Duration.zero`, or `delayUntil <= now`, throws `DomainValidationException(field: 'delayedUntil')`.
  - `refillStock` with `addedQuantity <= 0` throws `DomainValidationException(field: 'addedQuantity')`.
  - `refillStock` on a medicine with `trackStock == false` throws `DomainValidationException(field: 'trackStock')`.
- **Stock Floor Clamping**: Confirming a dose of `2.0` pills when `stockQuantity` is `1.0` sets `stockQuantity` to `0.0` (never negative).
- **Undo on Unlogged Occurrence**: Calling `undoDoseAction` when no log exists for `(medicineId, scheduledAt)` is a safe no-op (does not throw or alter stock).
- **Delayed Dose Crossing Midnight**: A dose scheduled at `23:45` on Day 1 and delayed by `30` minutes to `00:15` on Day 2 appears in Day 2's `[00:00, 24:00)` query with `effectiveDueAt = Day 2 00:15`, and `getNextPendingDoseGroup(after: Day 1 23:50)` returns it at `Day 2 00:15`.

## 3. Non-Goals & Boundaries (What NOT to do)

- **No Android Alarm / Notification Scheduling**: `SPEC-002` only computes schedules and next due groups; wiring `AlarmManager` or Android notifications belongs to `SPEC-003`.
- **No UI Widgets or Screens**: All Flutter UI components belong to `SPEC-004`.
- **No Database Schema Migrations**: Do NOT alter the SQLite table structure established in `SPEC-001`.
- **No Background Isolates**: All services in `SPEC-002` are synchronous/async Dart services runnable in unit tests without Android platform channels.

## 4. Acceptance Criteria

- **AC-1** (covers REQ-1): Given a `daily` medicine starting `2026-06-01 10:00` ending `2026-06-03 18:00` with slots `08:00` and `19:00`, when expanding `[2026-06-01 00:00, 2026-06-04 00:00)`, then exactly 4 occurrences are returned: Jun 1 `19:00`, Jun 2 `08:00`, Jun 2 `19:00`, Jun 3 `08:00` (Jun 1 `08:00` and Jun 3 `19:00` are excluded by `startAt`/`endAt`).
- **AC-2** (covers REQ-1): Given an `everyXDays` (`intervalDays: 3`) medicine starting `2026-06-01 08:00`, a `specificWeekdays` (`{1, 3, 5}` Mon/Wed/Fri) medicine, and a `monthly` (`dayOfMonth: 31`) medicine, when expanding across their respective ranges (including Feb 2026 non-leap, Feb 2028 leap, and Apr 2026), then occurrences match the exact calendar dates (Feb 28 2026, Feb 29 2028, Apr 30 2026 for monthly-31).
- **AC-3** (covers REQ-1): Given a paused medicine (`isPaused: true`) that has 1 historical `taken` log on `2026-06-01 08:00`, when calling `getDosesForRange(2026-06-01 00:00, 2026-06-03 00:00)`, then the historical `taken` dose on Jun 1 is returned and no unlogged occurrences are generated for Jun 2.
- **AC-4** (covers REQ-2): Given 3 medicines where two are due at `19:30` (`Piroxicam`, `Atenololo`) and one at `08:00` (`Gastrotaxil`), when calling `groupByEffectiveTime`, then 2 groups are returned (`08:00` then `19:30`), with the `19:30` group ordered alphabetically (`Atenololo`, `Piroxicam`), and doses with `effectiveDueAt < now` in `pending`/`delayed` status have `isOverdue == true`.
- **AC-5** (covers REQ-2): Given a dose scheduled at `2026-06-01 23:45` and delayed to `2026-06-02 00:15`, when calling `getDosesForRange(2026-06-02 00:00, 2026-06-03 00:00)`, then the delayed dose is included with `status == delayed` and `effectiveDueAt == 2026-06-02 00:15`.
- **AC-6** (covers REQ-3, REQ-4): Given a medicine with `trackStock: true`, `stockQuantity: 10.0`, and slot quantity `2.0`, when calling `confirmDose` once, then `stockQuantity` becomes `8.0`; when calling `confirmDose` again for the same occurrence with `quantityOverride: 3.0`, then `stockQuantity` becomes `7.0` (delta `-1.0`, no double-decrement); when calling `skipDose` or `undoDoseAction` on that occurrence, then `stockQuantity` is restored to `10.0`.
- **AC-7** (covers REQ-4): Given a medicine with `trackStock: true` and `stockQuantity: 1.0`, when confirming a `2.0` pill dose, then `stockQuantity` is clamped to `0.0` (never negative); when calling `refillStock(id, addedQuantity: 20.0)`, then `stockQuantity` becomes `20.0`.
- **AC-8** (covers REQ-3): Given `AppSettings.defaultDelayMinutes == 30`, when calling `delayDose(id, scheduledAt, now: 19:45)` with no explicit `delay`/`delayUntil`, then a `delayed` log is persisted with `delayedUntil == 20:15`.
- **AC-9** (covers REQ-5): Given a daily medicine (`1 pill/day` at `19:30`) with `trackStock: true`, `stockQuantity: 3.0`, and `lowStockThreshold: 5.0`, when calling `computeStockStatus(medicine, now: 2026-06-01 10:00)`, then `isLowStock == true` and `estimatedDaysRemaining == 2` (runs out on the 3rd dose at Jun 3 `19:30`, 2 days after Jun 1).
- **AC-10** (covers REQ-6): Given two active medicines with `08:00` and `19:30` slots (where `08:00` is already `taken`), plus a third medicine delayed until `12:00`, when calling `getNextPendingDoseGroup(after: 09:00)`, then the group at `12:00` is returned; when no non-paused medicines have future doses, `null` is returned.
- **AC-11** (covers REQ-1, REQ-3, REQ-4): Given invalid inputs (`rangeEnd <= rangeStart`, `confirmDose` with `quantityOverride: 0`, `delayDose` with `delayUntil <= now`, `refillStock` with `addedQuantity <= 0`, or `refillStock` on a medicine with `trackStock: false`), when invoking the respective service method, then `DomainValidationException` is thrown and database state remains unchanged.

## 5. Verification & Test Strategy

- **Test Levels**:
  - Unit tests for pure recurrence expansion, monthly clamping, simultaneous grouping, and stock days-remaining calculation.
  - Integration tests for `ScheduleEngine`, `DoseActionService`, and `StockService` backed by real in-memory SQLite (`AppDatabase(NativeDatabase.memory())`).
- **Target Test Files**:
  - `tests/schedule_engine_test.dart` (AC-1, AC-2, AC-3, AC-4, AC-5, AC-10, AC-11)
  - `tests/dose_action_service_test.dart` (AC-6, AC-7, AC-8, AC-11)
  - `tests/stock_service_test.dart` (AC-7, AC-9, AC-11)
- **Mocks / Fixtures Needed**:
  - Real in-memory SQLite via Drift `NativeDatabase.memory()` (no repository mocks).
- **Test Runner Command**:
  - `docker compose run --rm flutter flutter test tests/`
