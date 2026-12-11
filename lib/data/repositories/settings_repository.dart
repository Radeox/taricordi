import 'dart:async';

import 'package:drift/drift.dart';
import 'package:taricordi/data/database/app_database.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/models.dart';
import 'package:taricordi/domain/validators.dart';

class SettingsRepository {
  SettingsRepository(this._db);

  static const int _singletonId = 1;
  static final Expando<StreamController<AppSettings>> _changesByDb =
      Expando<StreamController<AppSettings>>('settings_changes');

  final AppDatabase _db;

  StreamController<AppSettings> get _changes =>
      _changesByDb[_db] ??= StreamController<AppSettings>.broadcast();

  Future<AppSettings> getSettings() async {
    final row = await (_db.select(_db.appSettingsTable)
          ..where((s) => s.id.equals(_singletonId)))
        .getSingleOrNull();
    if (row == null) {
      const defaults = AppSettings();
      await _db.into(_db.appSettingsTable).insertOnConflictUpdate(
            _toCompanion(defaults),
          );
      return defaults;
    }
    return _mapRow(row);
  }

  Stream<AppSettings> watchSettings() {
    late final StreamController<AppSettings> controller;
    StreamSubscription<AppSettings>? sub;

    Future<void> emitInitial() async {
      if (controller.isClosed) return;
      final row = await (_db.select(_db.appSettingsTable)
            ..where((s) => s.id.equals(_singletonId)))
          .getSingleOrNull();
      if (!controller.isClosed) {
        controller.add(row == null ? const AppSettings() : _mapRow(row));
      }
    }

    controller = StreamController<AppSettings>(
      onListen: () {
        emitInitial();
        sub = _changes.stream.listen((value) {
          if (!controller.isClosed) controller.add(value);
        });
      },
      onCancel: () async {
        await sub?.cancel();
      },
    );

    return controller.stream;
  }

  Future<void> updateSettings(AppSettings settings) async {
    DomainValidators.validateAppSettings(settings);
    await _db.into(_db.appSettingsTable).insertOnConflictUpdate(
          _toCompanion(settings),
        );
    if (!_changes.isClosed) {
      _changes.add(settings);
    }
  }

  AppSettingsTableCompanion _toCompanion(AppSettings settings) {
    return AppSettingsTableCompanion(
      id: const Value(_singletonId),
      reminderMode: Value(settings.reminderMode.name),
      defaultDelayMinutes: Value(settings.defaultDelayMinutes),
      reRemindIntervalMinutes: Value(settings.reRemindIntervalMinutes),
      themePreference: Value(settings.themePreference.name),
      localePreference: Value(settings.localePreference.name),
    );
  }

  AppSettings _mapRow(AppSettingsRow row) {
    return AppSettings(
      reminderMode: ReminderMode.fromName(row.reminderMode),
      defaultDelayMinutes: row.defaultDelayMinutes,
      reRemindIntervalMinutes: row.reRemindIntervalMinutes,
      themePreference: ThemePreference.fromName(row.themePreference),
      localePreference: LocalePreference.fromName(row.localePreference),
    );
  }
}
