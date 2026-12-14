import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taricordi/domain/alarm_models.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/exceptions.dart';
import 'package:taricordi/domain/models.dart';
import 'package:taricordi/l10n/generated/app_localizations.dart';
import 'package:taricordi/providers/app_providers.dart';
import 'package:taricordi/ui/theme/liquid_glass_theme.dart';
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
    final rawVersion = ref.watch(appVersionProvider).valueOrNull?.trim();
    final formattedVersion = (rawVersion != null && rawVersion.isNotEmpty)
        ? (rawVersion.startsWith('v') || rawVersion.startsWith('V')
            ? rawVersion
            : 'v$rawVersion')
        : null;
    final settings = settingsAsync.valueOrNull ?? const AppSettings();

    if (!_initializedControllers && settingsAsync.hasValue) {
      _delayController.text = settings.defaultDelayMinutes.toString();
      _reRemindController.text = settings.reRemindIntervalMinutes.toString();
      _initializedControllers = true;
    }

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.tabSettings,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 20),
            _SectionHeader(
              icon: Icons.palette_outlined,
              title: l10n.appearanceSection,
            ),
            GlassSurface(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    key: const Key('theme_system'),
                    label: Text(l10n.themeSystem),
                    selected: settings.themePreference == ThemePreference.system,
                    onSelected: (_) =>
                        _updateSettings(settings.copyWith(themePreference: ThemePreference.system)),
                  ),
                  ChoiceChip(
                    key: const Key('theme_light'),
                    label: Text(l10n.themeLight),
                    selected: settings.themePreference == ThemePreference.light,
                    onSelected: (_) =>
                        _updateSettings(settings.copyWith(themePreference: ThemePreference.light)),
                  ),
                  ChoiceChip(
                    key: const Key('theme_dark'),
                    label: Text(l10n.themeDark),
                    selected: settings.themePreference == ThemePreference.dark,
                    onSelected: (_) =>
                        _updateSettings(settings.copyWith(themePreference: ThemePreference.dark)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _SectionHeader(
              icon: Icons.language_rounded,
              title: l10n.languageSection,
            ),
            GlassSurface(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    key: const Key('locale_system'),
                    label: Text(l10n.languageSystem),
                    selected: settings.localePreference == LocalePreference.system,
                    onSelected: (_) => _updateSettings(
                      settings.copyWith(localePreference: LocalePreference.system),
                    ),
                  ),
                  ChoiceChip(
                    key: const Key('locale_en'),
                    label: Text(l10n.languageEnglish),
                    selected: settings.localePreference == LocalePreference.en,
                    onSelected: (_) =>
                        _updateSettings(settings.copyWith(localePreference: LocalePreference.en)),
                  ),
                  ChoiceChip(
                    key: const Key('locale_it'),
                    label: Text(l10n.languageItalian),
                    selected: settings.localePreference == LocalePreference.it,
                    onSelected: (_) =>
                        _updateSettings(settings.copyWith(localePreference: LocalePreference.it)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _SectionHeader(
              icon: Icons.notifications_active_outlined,
              title: l10n.reminderModeSection,
            ),
            GlassSurface(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    key: const Key('reminder_mode_lockscreen'),
                    label: Text(l10n.lockscreenPopupMode),
                    selected: settings.reminderMode == ReminderMode.lockscreenPopup,
                    onSelected: (_) => _updateSettings(
                      settings.copyWith(reminderMode: ReminderMode.lockscreenPopup),
                    ),
                  ),
                  ChoiceChip(
                    key: const Key('reminder_mode_notification'),
                    label: Text(l10n.standardNotificationMode),
                    selected: settings.reminderMode == ReminderMode.notification,
                    onSelected: (_) => _updateSettings(
                      settings.copyWith(reminderMode: ReminderMode.notification),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _SectionHeader(
              icon: Icons.timer_outlined,
              title: l10n.timingSection,
            ),
            GlassSurface(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    key: const Key('default_delay_input'),
                    controller: _delayController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: l10n.defaultDelayLabel,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('re_remind_input'),
                    controller: _reRemindController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: l10n.reRemindIntervalLabel,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.reRemindHelper,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (_timingError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _timingError!,
                      style: TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.icon(
                      key: const Key('save_timing_button'),
                      onPressed: () => _saveTimings(settings),
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: Text(l10n.save),
                    ),
                  ),
                ],
              ),
            ),
            healthAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (e, _) => Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text('Error: $e'),
              ),
              data: (health) {
                if (health.isFullyReady) {
                  return const SizedBox.shrink();
                }
                final requiredPerms = <ReminderPermission>[
                  ReminderPermission.notifications,
                  ReminderPermission.exactAlarms,
                  if (settings.reminderMode == ReminderMode.lockscreenPopup)
                    ReminderPermission.fullScreenIntent,
                  ReminderPermission.batteryOptimization,
                ];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 20),
                    _SectionHeader(
                      icon: Icons.verified_user_outlined,
                      title: l10n.permissionsSection,
                    ),
                    GlassSurface(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Column(
                        children: requiredPerms.map((perm) {
                          final isMissing = health.missingRequirements.contains(perm);
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(_permissionLabel(l10n, perm)),
                            trailing: isMissing
                                ? FilledButton.tonal(
                                    key: Key('permission_fix_${perm.name}'),
                                    onPressed: () async {
                                      await ref
                                          .read(reminderHealthServiceProvider)
                                          .openSettingsFor(perm);
                                      ref.invalidate(reminderHealthProvider);
                                    },
                                    child: Text(l10n.permFix),
                                  )
                                : Chip(
                                    label: Text(l10n.permGranted),
                                    visualDensity: VisualDensity.compact,
                                  ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 20),
            _SectionHeader(
              icon: Icons.swap_vert_rounded,
              title: l10n.backupSection,
            ),
            GlassSurface(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('backup_import_button'),
                      onPressed: _handleImport,
                      icon: const Icon(Icons.file_upload_outlined, size: 18),
                      label: Text(l10n.importJson),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      key: const Key('backup_export_button'),
                      onPressed: _handleExport,
                      icon: const Icon(Icons.file_download_outlined, size: 18),
                      label: Text(l10n.exportJson),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                TextButton(
                  key: const Key('settings_privacy_policy_link'),
                  onPressed: () => ref.read(systemActionsGatewayProvider).openExternalUrl(
                        'https://github.com/Radeox/taricordi/blob/main/PRIVACY_POLICY.md',
                      ),
                  style: TextButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.onSurfaceVariant,
                    textStyle: Theme.of(context).textTheme.bodySmall,
                  ),
                  child: Text(l10n.privacyPolicy),
                ),
                Text(
                  '·',
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
                TextButton(
                  key: const Key('settings_source_code_link'),
                  onPressed: () => ref
                      .read(systemActionsGatewayProvider)
                      .openExternalUrl('https://github.com/Radeox/taricordi'),
                  style: TextButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.onSurfaceVariant,
                    textStyle: Theme.of(context).textTheme.bodySmall,
                  ),
                  child: Text(l10n.sourceCode),
                ),
                if (formattedVersion != null) ...[
                  Text(
                    '·',
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Text(
                      formattedVersion,
                      key: const Key('settings_app_version'),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ),
                ],
              ],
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
      if (!mounted) return;
      final l10n = AppLocalizations.of(context)!;
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 96),
          duration: const Duration(seconds: 2),
          shape: RoundedRectangleBorder(
            borderRadius: GlassTokens.inputBorderRadius,
          ),
          backgroundColor: LiquidGlassTheme.onAccent,
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: LiquidGlassTheme.accent, size: 20),
              const SizedBox(width: 10),
              Text(
                l10n.settingsSaved,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    } on DomainValidationException catch (e) {
      setState(() => _timingError = e.message);
    }
  }

  Future<void> _handleExport() async {
    final now = ref.read(clockProvider)();
    final dateStamp =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final jsonContent = await ref.read(medicineBackupServiceProvider).exportToJson(now: now);
    final saved = await ref.read(systemActionsGatewayProvider).exportJsonFile(
          suggestedFileName: 'taricordi-backup-$dateStamp.json',
          jsonContent: jsonContent,
        );
    if (!mounted || !saved) return;
    final l10n = AppLocalizations.of(context)!;
    _showToast(l10n.backupExportSuccess);
  }

  Future<void> _handleImport() async {
    final content = await ref.read(systemActionsGatewayProvider).pickJsonFileContent();
    if (!mounted || content == null) return;
    final l10n = AppLocalizations.of(context)!;
    try {
      final now = ref.read(clockProvider)();
      final result = await ref.read(medicineBackupServiceProvider).importFromJson(
            content,
            now: now,
          );
      if (!mounted) return;
      ref.read(calendarRefreshTickProvider.notifier).state++;
      _showToast(l10n.backupImportSuccess(result.importedCount, result.skippedDuplicates));
    } on DomainValidationException catch (e) {
      if (!mounted) return;
      _showToast(l10n.backupImportError(e.message), isError: true);
    }
  }

  void _showToast(String message, {bool isError = false}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 96),
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(
          borderRadius: GlassTokens.inputBorderRadius,
        ),
        backgroundColor: isError ? Theme.of(context).colorScheme.error : LiquidGlassTheme.onAccent,
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline_rounded : Icons.check_circle_rounded,
              color: isError ? Colors.white : LiquidGlassTheme.accent,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.title,
  });

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final accent = LiquidGlassTheme.readableAccent(context);
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 19, color: accent),
          const SizedBox(width: 8),
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                ),
          ),
        ],
      ),
    );
  }
}
