import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taricordi/data/database/app_database.dart';
import 'package:taricordi/data/repositories/settings_repository.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/exceptions.dart';
import 'package:taricordi/domain/models.dart';

void main() {
  late AppDatabase db;
  late SettingsRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = SettingsRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('SPEC-001 SettingsRepository', () {
    // Covers: SPEC-001 AC-9
    test('returns defaults on first read and persists/watches updates', () async {
      final defaults = await repo.getSettings();
      expect(defaults.reminderMode, equals(ReminderMode.lockscreenPopup));
      expect(defaults.defaultDelayMinutes, equals(30));
      expect(defaults.themePreference, equals(ThemePreference.system));
      expect(defaults.localePreference, equals(LocalePreference.system));

      final emitted = <AppSettings>[];
      final sub = repo.watchSettings().listen(emitted.add);

      const updated = AppSettings(
        reminderMode: ReminderMode.notification,
        defaultDelayMinutes: 15,
        themePreference: ThemePreference.dark,
        localePreference: LocalePreference.it,
      );
      await repo.updateSettings(updated);

      final reloaded = await repo.getSettings();
      expect(reloaded, equals(updated));

      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(emitted.last, equals(updated));
      await sub.cancel();
    });

    // Covers: SPEC-001 AC-10
    test('rejects defaultDelayMinutes outside 1..1440 without modifying stored settings', () async {
      final before = await repo.getSettings();

      await expectLater(
        repo.updateSettings(before.copyWith(defaultDelayMinutes: 0)),
        throwsA(isA<DomainValidationException>().having((e) => e.field, 'field', 'defaultDelayMinutes')),
      );

      await expectLater(
        repo.updateSettings(before.copyWith(defaultDelayMinutes: 1441)),
        throwsA(isA<DomainValidationException>().having((e) => e.field, 'field', 'defaultDelayMinutes')),
      );

      final after = await repo.getSettings();
      expect(after, equals(before));
    });
  });
}
