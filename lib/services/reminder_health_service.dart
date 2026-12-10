import 'package:taricordi/data/repositories/settings_repository.dart';
import 'package:taricordi/domain/alarm_models.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/services/alarm_platform_gateway.dart';

class ReminderHealthService {
  ReminderHealthService(this._gateway, this._settingsRepo);

  final AlarmPlatformGateway _gateway;
  final SettingsRepository _settingsRepo;

  Future<ReminderHealthStatus> checkHealth() async {
    final settings = await _settingsRepo.getSettings();
    final snapshot = await _gateway.checkPermissions();

    final requireFullScreen = settings.reminderMode == ReminderMode.lockscreenPopup;
    final missing = <ReminderPermission>{};
    var resolved = 0;
    final total = requireFullScreen ? 4 : 3;

    if (snapshot.notificationsGranted) {
      resolved++;
    } else {
      missing.add(ReminderPermission.notifications);
    }

    if (snapshot.exactAlarmsGranted) {
      resolved++;
    } else {
      missing.add(ReminderPermission.exactAlarms);
    }

    if (requireFullScreen) {
      if (snapshot.fullScreenIntentGranted) {
        resolved++;
      } else {
        missing.add(ReminderPermission.fullScreenIntent);
      }
    }

    if (snapshot.batteryOptimizationIgnored) {
      resolved++;
    } else {
      missing.add(ReminderPermission.batteryOptimization);
    }

    return ReminderHealthStatus(
      resolvedCount: resolved,
      totalChecks: total,
      missingRequirements: Set<ReminderPermission>.unmodifiable(missing),
    );
  }

  Future<void> openSettingsFor(ReminderPermission permission) {
    return _gateway.openPermissionSettings(permission);
  }
}
