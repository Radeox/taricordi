import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

@DataClassName('MedicineRow')
class Medicines extends Table {
  @override
  String get tableName => 'medicines';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get icon => text().withDefault(const Constant('pill'))();
  TextColumn get unit => text()();
  TextColumn get customUnitLabel => text().nullable().named('custom_unit_label')();
  TextColumn get notes => text().nullable()();
  TextColumn get recipient => text().nullable()();
  TextColumn get recurrenceType => text().named('recurrence_type')();
  IntColumn get intervalDays => integer().nullable().named('interval_days')();
  IntColumn get weekdaysMask => integer().nullable().named('weekdays_mask')();
  IntColumn get dayOfMonth => integer().nullable().named('day_of_month')();
  IntColumn get startAt => integer().named('start_at')();
  IntColumn get endAt => integer().nullable().named('end_at')();
  BoolColumn get isPaused => boolean().withDefault(const Constant(false)).named('is_paused')();
  BoolColumn get trackStock => boolean().withDefault(const Constant(false)).named('track_stock')();
  RealColumn get stockQuantity => real().nullable().named('stock_quantity')();
  RealColumn get lowStockThreshold => real().nullable().named('low_stock_threshold')();
  IntColumn get createdAt => integer().named('created_at')();
  IntColumn get updatedAt => integer().named('updated_at')();
}

@DataClassName('DoseScheduleSlotRow')
class DoseScheduleSlots extends Table {
  @override
  String get tableName => 'dose_schedule_slots';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get medicineId =>
      integer().named('medicine_id').references(Medicines, #id, onDelete: KeyAction.cascade)();
  IntColumn get hour => integer()();
  IntColumn get minute => integer()();
  RealColumn get quantity => real()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {medicineId, hour, minute},
      ];
}

@DataClassName('DoseLogRow')
class DoseLogs extends Table {
  @override
  String get tableName => 'dose_logs';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get medicineId =>
      integer().named('medicine_id').references(Medicines, #id, onDelete: KeyAction.cascade)();
  IntColumn get slotId =>
      integer().nullable().named('slot_id').references(DoseScheduleSlots, #id, onDelete: KeyAction.setNull)();
  IntColumn get scheduledAt => integer().named('scheduled_at')();
  TextColumn get status => text()();
  RealColumn get quantityTaken => real().named('quantity_taken')();
  IntColumn get actedAt => integer().named('acted_at')();
  IntColumn get delayedUntil => integer().nullable().named('delayed_until')();
  TextColumn get note => text().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [
        {medicineId, scheduledAt},
      ];
}

@DataClassName('AppSettingsRow')
class AppSettingsTable extends Table {
  @override
  String get tableName => 'app_settings';

  IntColumn get id => integer()();
  TextColumn get reminderMode =>
      text().withDefault(const Constant('lockscreenPopup')).named('reminder_mode')();
  IntColumn get defaultDelayMinutes =>
      integer().withDefault(const Constant(30)).named('default_delay_minutes')();
  IntColumn get reRemindIntervalMinutes =>
      integer().withDefault(const Constant(15)).named('re_remind_interval_minutes')();
  TextColumn get themePreference =>
      text().withDefault(const Constant('system')).named('theme_preference')();
  TextColumn get localePreference =>
      text().withDefault(const Constant('system')).named('locale_preference')();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(
  tables: [
    Medicines,
    DoseScheduleSlots,
    DoseLogs,
    AppSettingsTable,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  factory AppDatabase.openDefault() {
    return AppDatabase(
      LazyDatabase(() async {
        final dir = await getApplicationDocumentsDirectory();
        final file = File(p.join(dir.path, 'taricordi.sqlite'));
        return NativeDatabase.createInBackground(file);
      }),
    );
  }

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (migrator, from, to) async {
          if (from < 2) {
            await migrator.addColumn(appSettingsTable, appSettingsTable.reRemindIntervalMinutes);
          }
          if (from < 3) {
            await migrator.addColumn(medicines, medicines.recipient);
          }
        },
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}
