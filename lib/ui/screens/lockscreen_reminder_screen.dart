import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taricordi/domain/alarm_models.dart';
import 'package:taricordi/domain/models.dart';
import 'package:taricordi/l10n/generated/app_localizations.dart';
import 'package:taricordi/providers/app_providers.dart';
import 'package:taricordi/services/reminder_coordinator.dart';
import 'package:taricordi/ui/widgets/ambient_cloud_background.dart';
import 'package:taricordi/ui/widgets/glass_surface.dart';
import 'package:taricordi/ui/widgets/ui_helpers.dart';

class LockscreenReminderScreen extends ConsumerStatefulWidget {
  const LockscreenReminderScreen({
    super.key,
    required this.event,
  });

  final ActiveReminderEvent event;

  @override
  ConsumerState<LockscreenReminderScreen> createState() => _LockscreenReminderScreenState();
}

class _LockscreenReminderScreenState extends ConsumerState<LockscreenReminderScreen> {
  final TextEditingController _noteController = TextEditingController();

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  List<DoseRef> get _targets => widget.event.items
      .map(
        (i) => DoseRef(
          medicineId: i.dose.medicine.id,
          scheduledAt: i.dose.scheduledAt,
        ),
      )
      .toList(growable: false);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final settings = ref.watch(appSettingsStreamProvider).valueOrNull ?? const AppSettings();
    final localDue = widget.event.dueAt.toLocal();
    final dueTimeText = formatTimeHm(localDue.hour, localDue.minute);

    return AmbientCloudBackground(
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    IconButton(
                      key: const Key('lockscreen_dismiss_button'),
                      icon: const Icon(Icons.close_rounded, size: 28),
                      onPressed: _handleDismiss,
                    ),
                    const Spacer(),
                    Text(
                      l10n.appTitle,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const Spacer(),
                    const SizedBox(width: 48),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.lockscreenHeader(widget.event.items.length, dueTimeText),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: ListView(
                    children: [
                      for (final item in widget.event.items) ...[
                        GlassSurface(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (item.stockStatus.isLowStock) ...[
                                Row(
                                  children: [
                                    Icon(
                                      Icons.info_outline_rounded,
                                      size: 16,
                                      color: Theme.of(context).colorScheme.error,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      item.stockStatus.estimatedDaysRemaining != null
                                          ? l10n.runsOutInDays(
                                              item.stockStatus.estimatedDaysRemaining!,
                                            )
                                          : l10n.lowStockBannerTitle,
                                      style: TextStyle(
                                        color: Theme.of(context).colorScheme.error,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                              ],
                              Row(
                                children: [
                                  GlassIconBadge(icon: iconForMedicine(item.dose.medicine.icon)),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.dose.medicine.name,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium
                                              ?.copyWith(fontWeight: FontWeight.w700),
                                        ),
                                        Text(
                                          '${formatQuantity(item.dose.expectedQuantity)} ${localizedUnitLabel(l10n, item.dose.medicine.unit, item.dose.medicine.customUnitLabel)}',
                                        ),
                                        if (item.dose.medicine.recipient != null &&
                                            item.dose.medicine.recipient!.trim().isNotEmpty) ...[
                                          const SizedBox(height: 4),
                                          RecipientChip(
                                            key: Key(
                                              'lockscreen_recipient_chip_${item.dose.medicine.id}',
                                            ),
                                            recipient: item.dose.medicine.recipient,
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      TextField(
                        key: const Key('lockscreen_note_input'),
                        controller: _noteController,
                        decoration: InputDecoration(
                          hintText: l10n.noteHint,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        key: const Key('lockscreen_skip_all'),
                        onPressed: _handleSkip,
                        child: Text(l10n.skip),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        key: const Key('lockscreen_confirm_all'),
                        onPressed: _handleConfirm,
                        child: Text(l10n.confirm),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.snoozeTitle,
                  key: const Key('lockscreen_snooze_title'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  children: ReminderCoordinator.snoozePresetsFor(settings.defaultDelayMinutes)
                      .map((preset) {
                    return ActionChip(
                      key: Key('lockscreen_delay_${preset.inMinutes}m'),
                      label: Text('${preset.inMinutes}m'),
                      onPressed: () => _handleDelay(preset),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String? get _trimmedNote =>
      _noteController.text.trim().isEmpty ? null : _noteController.text.trim();

  Future<void> _handleConfirm() async {
    final now = ref.read(clockProvider)();
    await ref.read(reminderCoordinatorProvider).handleActionConfirm(
          _targets,
          notificationId: widget.event.notificationId,
          note: _trimmedNote,
          now: now,
        );
    ref.read(calendarRefreshTickProvider.notifier).state++;
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _handleSkip() async {
    final now = ref.read(clockProvider)();
    await ref.read(reminderCoordinatorProvider).handleActionSkip(
          _targets,
          notificationId: widget.event.notificationId,
          note: _trimmedNote,
          now: now,
        );
    ref.read(calendarRefreshTickProvider.notifier).state++;
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _handleDelay(Duration? delay) async {
    final now = ref.read(clockProvider)();
    await ref.read(reminderCoordinatorProvider).handleActionDelay(
          _targets,
          delay: delay,
          notificationId: widget.event.notificationId,
          note: _trimmedNote,
          now: now,
        );
    ref.read(calendarRefreshTickProvider.notifier).state++;
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _handleDismiss() async {
    final now = ref.read(clockProvider)();
    await ref.read(reminderCoordinatorProvider).handleActionDismiss(
          _targets,
          notificationId: widget.event.notificationId,
          now: now,
        );
    ref.read(calendarRefreshTickProvider.notifier).state++;
    if (mounted) Navigator.of(context).pop();
  }
}
