import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taricordi/data/database/app_database.dart';
import 'package:taricordi/data/repositories/dose_log_repository.dart';
import 'package:taricordi/data/repositories/medicine_repository.dart';
import 'package:taricordi/data/repositories/settings_repository.dart';
import 'package:taricordi/domain/alarm_models.dart';
import 'package:taricordi/domain/models.dart';
import 'package:taricordi/domain/schedule_models.dart';
import 'package:taricordi/services/alarm_platform_gateway.dart';
import 'package:taricordi/services/dose_action_service.dart';
import 'package:taricordi/services/medicine_backup_service.dart';
import 'package:taricordi/services/reminder_coordinator.dart';
import 'package:taricordi/services/reminder_health_service.dart';
import 'package:taricordi/services/schedule_engine.dart';
import 'package:taricordi/services/stock_service.dart';
import 'package:taricordi/services/system_actions_gateway.dart';

final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.openDefault();
  ref.onDispose(db.close);
  return db;
});

final medicineRepositoryProvider = Provider<MedicineRepository>((ref) {
  return MedicineRepository(ref.watch(appDatabaseProvider));
});

final doseLogRepositoryProvider = Provider<DoseLogRepository>((ref) {
  return DoseLogRepository(ref.watch(appDatabaseProvider));
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository(ref.watch(appDatabaseProvider));
});

final scheduleEngineProvider = Provider<ScheduleEngine>((ref) {
  return ScheduleEngine(
    ref.watch(medicineRepositoryProvider),
    ref.watch(doseLogRepositoryProvider),
  );
});

final doseActionServiceProvider = Provider<DoseActionService>((ref) {
  return DoseActionService(
    ref.watch(appDatabaseProvider),
    ref.watch(medicineRepositoryProvider),
    ref.watch(doseLogRepositoryProvider),
    ref.watch(settingsRepositoryProvider),
  );
});

final stockServiceProvider = Provider<StockService>((ref) {
  return StockService(
    ref.watch(appDatabaseProvider),
    ref.watch(medicineRepositoryProvider),
    ref.watch(scheduleEngineProvider),
  );
});

final alarmPlatformGatewayProvider = Provider<AlarmPlatformGateway>((ref) {
  return AndroidAlarmPlatformGateway();
});

final systemActionsGatewayProvider = Provider<SystemActionsGateway>((ref) {
  return AndroidSystemActionsGateway();
});

final appVersionProvider = FutureProvider<String?>((ref) {
  return ref.watch(systemActionsGatewayProvider).getAppVersion();
});

final reminderCoordinatorProvider = Provider<ReminderCoordinator>((ref) {
  final coordinator = ReminderCoordinator(
    gateway: ref.watch(alarmPlatformGatewayProvider),
    scheduleEngine: ref.watch(scheduleEngineProvider),
    doseActionService: ref.watch(doseActionServiceProvider),
    settingsRepository: ref.watch(settingsRepositoryProvider),
    medicineRepository: ref.watch(medicineRepositoryProvider),
    stockService: ref.watch(stockServiceProvider),
  );
  ref.onDispose(coordinator.dispose);
  return coordinator;
});

final medicineBackupServiceProvider = Provider<MedicineBackupService>((ref) {
  return MedicineBackupService(
    database: ref.watch(appDatabaseProvider),
    medicineRepository: ref.watch(medicineRepositoryProvider),
    reminderCoordinator: ref.watch(reminderCoordinatorProvider),
  );
});

final reminderHealthServiceProvider = Provider<ReminderHealthService>((ref) {
  return ReminderHealthService(
    ref.watch(alarmPlatformGatewayProvider),
    ref.watch(settingsRepositoryProvider),
  );
});

final appSettingsStreamProvider = StreamProvider<AppSettings>((ref) {
  return ref.watch(settingsRepositoryProvider).watchSettings();
});

final medicinesStreamProvider = StreamProvider<List<MedicineWithSlots>>((ref) {
  return ref.watch(medicineRepositoryProvider).watchAllMedicines();
});

final distinctRecipientsProvider = Provider<List<String>>((ref) {
  final meds = ref.watch(medicinesStreamProvider).valueOrNull ?? const <MedicineWithSlots>[];
  return extractDistinctRecipients(meds);
});

final lowStockMedicinesProvider = Provider<List<(MedicineWithSlots, StockStatus)>>((ref) {
  final meds = ref.watch(medicinesStreamProvider).valueOrNull ?? const <MedicineWithSlots>[];
  final stockService = ref.watch(stockServiceProvider);
  final now = ref.read(clockProvider)();
  final lowStock = <(MedicineWithSlots, StockStatus)>[];
  for (final item in meds) {
    final st = stockService.computeStockStatus(item, now: now);
    if (st.isLowStock) {
      lowStock.add((item, st));
    }
  }
  return List<(MedicineWithSlots, StockStatus)>.unmodifiable(lowStock);
});

final reminderHealthProvider = FutureProvider<ReminderHealthStatus>((ref) {
  ref.watch(appSettingsStreamProvider);
  return ref.watch(reminderHealthServiceProvider).checkHealth();
});

final activeTabIndexProvider = StateProvider<int>((ref) => 1);

final selectedDateProvider = StateProvider<DateTime>((ref) {
  final now = ref.read(clockProvider)();
  return DateTime(now.year, now.month, now.day);
});

final calendarRefreshTickProvider = StateProvider<int>((ref) => 0);

final dosesForSelectedDateProvider = FutureProvider<List<ScheduledDose>>((ref) async {
  ref.watch(medicinesStreamProvider);
  ref.watch(calendarRefreshTickProvider);
  final selectedDate = ref.watch(selectedDateProvider);
  final now = ref.read(clockProvider)();
  final engine = ref.watch(scheduleEngineProvider);
  final start = DateTime(selectedDate.year, selectedDate.month, selectedDate.day);
  final end = start.add(const Duration(days: 1));
  return engine.getDosesForRange(start, end, now: now);
});
