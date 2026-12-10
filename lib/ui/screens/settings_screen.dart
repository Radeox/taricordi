import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taricordi/domain/alarm_models.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/exceptions.dart';
import 'package:taricordi/domain/models.dart';
import 'package:taricordi/l10n/generated/app_localizations.dart';
import 'package:taricordi/providers/app_providers.dart';
import 'package:taricordi/ui/widgets/glass_surface.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final TextEditingController _delayController = TextEditingController();
  final TextEditingController _reRemindController = TextEditingController();
  bool _initializedControllers = false;
  String? _timingError;

  @override
  void dispose() {
    _delayController.dispose();
    _reRemindController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final settingsAsync = ref.watch(appSettingsStreamProvider);
    final healthAsync = ref.watch(reminderHealthProvider);
    final settings = settingsAsync.valueOrNull ?? const AppSettings();

    if (!_initializedControllers && settingsAsync.hasValue) {
      _delayController.text = settings.defaultDelayMinutes.toString();
      _reRemindController.text = settings.reRemindIntervalMinutes.toString();
      _initializedControllers = true;
    }

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          Text(
            l10n.tabSettings,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          GlassSurface(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.appearanceSection, style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: [
                    ChoiceChip(
                      key: const Key('theme_system'),
                      visualDensity: VisualDensity.compact,
                      label: Text(l10n.themeSystem),
                      selected: settings.themePreference == ThemePreference.system,
                      onSelected: (_) =>
                          _updateSettings(settings.copyWith(themePreference: ThemePreference.system)),
                    ),
                    ChoiceChip(
                      key: const Key('theme_light'),
                      visualDensity: VisualDensity.compact,
                      label: Text(l10n.themeLight),
                      selected: settings.themePreference == ThemePreference.light,
                      onSelected: (_) =>
                          _updateSettings(settings.copyWith(themePreference: ThemePreference.light)),
                    ),
                    ChoiceChip(
                      key: const Key('theme_dark'),
                      visualDensity: VisualDensity.compact,
                      label: Text(l10n.themeDark),
                      selected: settings.themePreference == ThemePreference.dark,
                      onSelected: (_) =>
                          _updateSettings(settings.copyWith(themePreference: ThemePreference.dark)),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(l10n.languageSection, style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: [
                    ChoiceChip(
                      key: const Key('locale_system'),
                      visualDensity: VisualDensity.compact,
                      label: Text(l10n.languageSystem),
                      selected: settings.localePreference == LocalePreference.system,
                      onSelected: (_) => _updateSettings(
                        settings.copyWith(localePreference: LocalePreference.system),
                      ),
                    ),
                    ChoiceChip(
                      key: const Key('locale_en'),
                      visualDensity: VisualDensity.compact,
                      label: Text(l10n.languageEnglish),
                      selected: settings.localePreference == LocalePreference.en,
                      onSelected: (_) =>
                          _updateSettings(settings.copyWith(localePreference: LocalePreference.en)),
                    ),
                    ChoiceChip(
                      key: const Key('locale_it'),
                      visualDensity: VisualDensity.compact,
                      label: Text(l10n.languageItalian),
                      selected: settings.localePreference == LocalePreference.it,
                      onSelected: (_) =>
                          _updateSettings(settings.copyWith(localePreference: LocalePreference.it)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          GlassSurface(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.reminderModeSection, style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      key: const Key('reminder_mode_lockscreen'),
                      visualDensity: VisualDensity.compact,
                      label: Text(l10n.lockscreenPopupMode),
                      selected: settings.reminderMode == ReminderMode.lockscreenPopup,
                      onSelected: (_) => _updateSettings(
                        settings.copyWith(reminderMode: ReminderMode.lockscreenPopup),
                      ),
                    ),
                    ChoiceChip(
                      key: const Key('reminder_mode_notification'),
                      visualDensity: VisualDensity.compact,
                      label: Text(l10n.standardNotificationMode),
                      selected: settings.reminderMode == ReminderMode.notification,
                      onSelected: (_) => _updateSettings(
                        settings.copyWith(reminderMode: ReminderMode.notification),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          GlassSurface(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.timingSection, style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const Key('default_delay_input'),
                        controller: _delayController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          isDense: true,
                          labelText: l10n.defaultDelayLabel,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        key: const Key('re_remind_input'),
                        controller: _reRemindController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          isDense: true,
                          labelText: l10n.reRemindIntervalLabel,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.reRemindHelper,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (_timingError != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _timingError!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ],
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.tonal(
                    key: const Key('save_timing_button'),
                    onPressed: () => _saveTimings(settings),
                    child: Text(l10n.save),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          GlassSurface(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.permissionsSection, style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                healthAsync.when(
                  loading: () => const LinearProgressIndicator(),
                  error: (e, _) => Text('Error: $e'),
                  data: (health) {
                    final requiredPerms = <ReminderPermission>[
                      ReminderPermission.notifications,
                      ReminderPermission.exactAlarms,
                      if (settings.reminderMode == ReminderMode.lockscreenPopup)
                        ReminderPermission.fullScreenIntent,
                      ReminderPermission.batteryOptimization,
                    ];
                    return Column(
                      children: requiredPerms.map((perm) {
                        final isMissing = health.missingRequirements.contains(perm);
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(_permissionLabel(l10n, perm)),
                          trailing: isMissing
                              ? FilledButton.tonal(
                                  key: Key('permission_fix_${perm.name}'),
                                  onPressed: () {
                                    ref.read(reminderHealthServiceProvider).openSettingsFor(perm);
                                  },
                                  child: Text(l10n.permFix),
                                )
                              : Chip(
                                  label: Text(l10n.permGranted),
                                  visualDensity: VisualDensity.compact,
                                ),
                        );
                      }).toList(),
                    );
                  },
                ),
              ],
            ),
          ),
          ],
        ),
      ),
    );
  }

  String _permissionLabel(AppLocalizations l10n, ReminderPermission perm) {
    return switch (perm) {
      ReminderPermission.notifications => l10n.permNotifications,
      ReminderPermission.exactAlarms => l10n.permExactAlarms,
      ReminderPermission.fullScreenIntent => l10n.permFullScreenIntent,
      ReminderPermission.batteryOptimization => l10n.permBatteryOptimization,
    };
  }

  Future<void> _updateSettings(AppSettings updated) async {
    await ref.read(settingsRepositoryProvider).updateSettings(updated);
    final now = ref.read(clockProvider)();
    await ref.read(reminderCoordinatorProvider).resyncNextAlarm(now: now);
    ref.invalidate(reminderHealthProvider);
  }

  Future<void> _saveTimings(AppSettings current) async {
    setState(() => _timingError = null);
    final delayVal = int.tryParse(_delayController.text.trim()) ?? -1;
    final reRemindVal = int.tryParse(_reRemindController.text.trim()) ?? -1;
    try {
      await _updateSettings(
        current.copyWith(
          defaultDelayMinutes: delayVal,
          reRemindIntervalMinutes: reRemindVal,
        ),
      );
    } on DomainValidationException catch (e) {
      setState(() => _timingError = e.message);
    }
  }
}
