import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite3;
import 'package:taricordi/data/database/app_database.dart';
import 'package:taricordi/data/repositories/medicine_repository.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/exceptions.dart';
import 'package:taricordi/domain/models.dart';
import 'package:taricordi/domain/validators.dart';
import 'package:taricordi/providers/app_providers.dart';

void main() {
  MedicineDraft makeDraft({
    String name = 'Aspirin',
    String? recipient,
  }) {
    return MedicineDraft(
      name: name,
      icon: MedicineIcon.pill,
      unit: MeasurementUnit.pills,
      recipient: recipient,
      recurrenceType: RecurrenceType.daily,
      startAt: DateTime.utc(2026, 6, 1, 0, 0),
    );
  }

  group('SPEC-009 Database v3 Migration, Recipient Model & Version', () {
    // Covers: SPEC-009 AC-1
    test('migrates schema v2 SQLite database to v3 preserving existing medicine with null recipient',
        () async {
      final tempDir = Directory.systemTemp.createTempSync('taricordi_v2_migration_');
      addTearDown(() => tempDir.deleteSync(recursive: true));
      final dbFile = File('${tempDir.path}/legacy_v2.sqlite');

      final raw = sqlite3.sqlite3.open(dbFile.path);
      raw.execute('''
        CREATE TABLE medicines (
          id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          icon TEXT NOT NULL DEFAULT 'pill',
          unit TEXT NOT NULL,
          custom_unit_label TEXT NULL,
          notes TEXT NULL,
          recurrence_type TEXT NOT NULL,
          interval_days INTEGER NULL,
          weekdays_mask INTEGER NULL,
          day_of_month INTEGER NULL,
          start_at INTEGER NOT NULL,
          end_at INTEGER NULL,
          is_paused INTEGER NOT NULL DEFAULT 0,
          track_stock INTEGER NOT NULL DEFAULT 0,
          stock_quantity REAL NULL,
          low_stock_threshold REAL NULL,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL
        );
      ''');
      raw.execute('''
        CREATE TABLE dose_schedule_slots (
          id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
          medicine_id INTEGER NOT NULL REFERENCES medicines(id) ON DELETE CASCADE,
          hour INTEGER NOT NULL,
          minute INTEGER NOT NULL,
          quantity REAL NOT NULL,
          UNIQUE(medicine_id, hour, minute)
        );
      ''');
      raw.execute('''
        CREATE TABLE dose_logs (
          id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
          medicine_id INTEGER NOT NULL REFERENCES medicines(id) ON DELETE CASCADE,
          slot_id INTEGER NULL REFERENCES dose_schedule_slots(id) ON DELETE SET NULL,
          scheduled_at INTEGER NOT NULL,
          status TEXT NOT NULL,
          quantity_taken REAL NOT NULL,
          acted_at INTEGER NOT NULL,
          delayed_until INTEGER NULL,
          note TEXT NULL,
          UNIQUE(medicine_id, scheduled_at)
        );
      ''');
      raw.execute('''
        CREATE TABLE app_settings (
          id INTEGER NOT NULL PRIMARY KEY,
          reminder_mode TEXT NOT NULL DEFAULT 'lockscreenPopup',
          default_delay_minutes INTEGER NOT NULL DEFAULT 30,
          re_remind_interval_minutes INTEGER NOT NULL DEFAULT 15,
          theme_preference TEXT NOT NULL DEFAULT 'system',
          locale_preference TEXT NOT NULL DEFAULT 'system'
        );
      ''');
      final ts = DateTime.utc(2026, 6, 1, 0, 0).millisecondsSinceEpoch;
      raw.execute(
        '''
        INSERT INTO medicines (
          name, icon, unit, recurrence_type, start_at, is_paused, track_stock, created_at, updated_at
        ) VALUES ('LegacyMed', 'pill', 'pills', 'daily', ?, 0, 0, ?, ?);
        ''',
        [ts, ts, ts],
      );
      raw.execute(
        'INSERT INTO dose_schedule_slots (medicine_id, hour, minute, quantity) VALUES (1, 8, 0, 1.0);',
      );
      raw.execute('PRAGMA user_version = 2;');
      raw.dispose();

      final db = AppDatabase(NativeDatabase(dbFile));
      addTearDown(db.close);
      expect(db.schemaVersion, equals(3));

      final repo = MedicineRepository(db);
      final all = await repo.getAllMedicines();
      expect(all.length, equals(1));
      expect(all.single.medicine.name, equals('LegacyMed'));
      expect(all.single.medicine.recipient, isNull);
    });

    // Covers: SPEC-009 AC-1
    test('persists trimmed recipients, normalizes blank to null, and derives sorted unique list',
        () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = MedicineRepository(db);

      final idMario1 = await repo.createMedicine(
        makeDraft(name: 'Med1', recipient: '  Mario  '),
        const [DoseSlotDraft(hour: 8, minute: 0, quantity: 1.0)],
      );
      final idMario2 = await repo.createMedicine(
        makeDraft(name: 'Med2', recipient: 'mario'),
        const [DoseSlotDraft(hour: 9, minute: 0, quantity: 1.0)],
      );
      final idAnna = await repo.createMedicine(
        makeDraft(name: 'Med3', recipient: 'Anna'),
        const [DoseSlotDraft(hour: 10, minute: 0, quantity: 1.0)],
      );
      final idBlank = await repo.createMedicine(
        makeDraft(name: 'Med4', recipient: '   '),
        const [DoseSlotDraft(hour: 11, minute: 0, quantity: 1.0)],
      );

      expect((await repo.getMedicineById(idMario1))!.medicine.recipient, equals('Mario'));
      expect((await repo.getMedicineById(idMario2))!.medicine.recipient, equals('mario'));
      expect((await repo.getMedicineById(idAnna))!.medicine.recipient, equals('Anna'));
      expect((await repo.getMedicineById(idBlank))!.medicine.recipient, isNull);

      final distinct = await repo.getDistinctRecipients();
      expect(distinct, equals(['Anna', 'Mario']));

      final allMeds = await repo.getAllMedicines();
      expect(extractDistinctRecipients(allMeds), equals(['Anna', 'Mario']));

      // Also verify distinctRecipientsProvider emits ['Anna', 'Mario']
      final container = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(container.dispose);
      await container.read(medicinesStreamProvider.future);
      expect(container.read(distinctRecipientsProvider), equals(['Anna', 'Mario']));

      // Clearing Anna's recipient removes Anna from distinct recipients
      await repo.updateMedicine(
        idAnna,
        makeDraft(name: 'Med3', recipient: '   '),
        const [DoseSlotDraft(hour: 10, minute: 0, quantity: 1.0)],
      );
      expect((await repo.getMedicineById(idAnna))!.medicine.recipient, isNull);
      expect(await repo.getDistinctRecipients(), equals(['Mario']));

      // Deleting remaining Mario medicines leaves distinct list empty
      await repo.deleteMedicine(idMario1);
      expect(await repo.getDistinctRecipients(), equals(['mario']));
      await repo.deleteMedicine(idMario2);
      expect(await repo.getDistinctRecipients(), isEmpty);
    });

    // Covers: SPEC-009 AC-2
    test('rejects recipient exceeding 50 trimmed characters and accepts exactly 50 characters',
        () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = MedicineRepository(db);

      final exactly50 = 'A' * 50;
      final tooLong51 = 'A' * 51;

      expect(
        () => DomainValidators.validateMedicineDraft(
          makeDraft(recipient: '  $exactly50  '),
          const [DoseSlotDraft(hour: 8, minute: 0, quantity: 1.0)],
        ),
        returnsNormally,
      );

      expect(
        () => DomainValidators.validateMedicineDraft(
          makeDraft(recipient: tooLong51),
          const [DoseSlotDraft(hour: 8, minute: 0, quantity: 1.0)],
        ),
        throwsA(
          isA<DomainValidationException>()
              .having((e) => e.code, 'code', 'invalid_recipient')
              .having((e) => e.field, 'field', 'recipient'),
        ),
      );

      await expectLater(
        repo.createMedicine(
          makeDraft(recipient: tooLong51),
          const [DoseSlotDraft(hour: 8, minute: 0, quantity: 1.0)],
        ),
        throwsA(
          isA<DomainValidationException>()
              .having((e) => e.code, 'code', 'invalid_recipient')
              .having((e) => e.field, 'field', 'recipient'),
        ),
      );
      expect(await repo.getAllMedicines(), isEmpty);
    });

    // Covers: SPEC-009 AC-8
    test('pubspec.yaml bumps version to 1.2.0+9', () {
      final pubspecContent = File('pubspec.yaml').readAsStringSync();
      final match = RegExp(r'^version:\s*(\S+)\s*$', multiLine: true).firstMatch(pubspecContent);
      expect(match, isNotNull);
      expect(match!.group(1), equals('1.2.0+9'));
    });
  });
}
