import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:taricordi/domain/models.dart';
import 'package:taricordi/domain/schedule_models.dart';
import 'package:taricordi/l10n/generated/app_localizations.dart';
import 'package:taricordi/providers/app_providers.dart';
import 'package:taricordi/services/reminder_coordinator.dart';
import 'package:taricordi/ui/theme/liquid_glass_theme.dart';
import 'package:taricordi/ui/widgets/glass_surface.dart';
import 'package:taricordi/ui/widgets/ui_helpers.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final selectedDate = ref.watch(selectedDateProvider);
    final now = ref.read(clockProvider)();
    final today = DateTime(now.year, now.month, now.day);
    final lowStockItems = ref.watch(lowStockMedicinesProvider);
    final dosesAsync = ref.watch(dosesForSelectedDateProvider);
    final scheduleEngine = ref.watch(scheduleEngineProvider);

    final monday = selectedDate.subtract(Duration(days: selectedDate.weekday - 1));
    final weekDays = List.generate(7, (i) => DateTime(monday.year, monday.month, monday.day + i));
    final localeStr = Localizations.localeOf(context).languageCode;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
        children: [
          Row(
            children: [
              Text(
                selectedDate == today
                    ? l10n.tabToday
                    : DateFormat.yMMMd(localeStr).format(selectedDate),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const Spacer(),
              if (selectedDate != today)
                TextButton(
                  key: const Key('calendar_jump_today'),
                  onPressed: () {
                    ref.read(selectedDateProvider.notifier).state = today;
                  },
                  child: Text(l10n.today),
                ),
              IconButton(
                key: const Key('calendar_date_picker'),
                icon: const Icon(Icons.calendar_month_rounded),
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: selectedDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) {
                    ref.read(selectedDateProvider.notifier).state =
                        DateTime(picked.year, picked.month, picked.day);
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
          GlassSurface(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            child: Row(
              children: [
                IconButton(
                  key: const Key('calendar_prev_week'),
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: () {
                    ref.read(selectedDateProvider.notifier).state =
                        DateTime(selectedDate.year, selectedDate.month, selectedDate.day - 7);
                  },
                ),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: weekDays.map((day) {
                      final isSelected = day == selectedDate;
                      final isToday = day == today;
                      return GestureDetector(
                        key: Key('week_day_${day.year}_${day.month}_${day.day}'),
                        onTap: () {
                          ref.read(selectedDateProvider.notifier).state = day;
                        },
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              DateFormat.E(localeStr).format(day).substring(0, 3),
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                            const SizedBox(height: 4),
                            Container(
                              width: 34,
                              height: 34,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isSelected
                                    ? Theme.of(context).colorScheme.primary
                                    : Colors.transparent,
                                border: isToday && !isSelected
                                    ? Border.all(
                                        color: LiquidGlassTheme.readableAccent(context),
                                        width: 1.5,
                                      )
                                    : null,
                              ),
                              child: Text(
                                '${day.day}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: isSelected
                                      ? Theme.of(context).colorScheme.onPrimary
                                      : null,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
                IconButton(
                  key: const Key('calendar_next_week'),
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: () {
                    ref.read(selectedDateProvider.notifier).state =
                        DateTime(selectedDate.year, selectedDate.month, selectedDate.day + 7);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          for (final (medWithSlots, status) in lowStockItems) ...[
            _LowStockBanner(
              medWithSlots: medWithSlots,
              status: status,
              onRefill: () => _showRefillDialog(context, medWithSlots),
            ),
            const SizedBox(height: 12),
          ],
          dosesAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (e, _) => Text('Error: $e'),
            data: (doses) {
              if (doses.isEmpty) {
                return GlassSurface(
                  padding: const EdgeInsets.all(24),
                  child: Center(child: Text(l10n.noDosesForDay)),
                );
              }

              final activeDoses = doses
                  .where(
                    (d) =>
                        d.status == ScheduledDoseStatus.pending ||
                        d.status == ScheduledDoseStatus.delayed,
                  )
                  .toList();
              final resolvedDoses = doses
                  .where(
                    (d) =>
                        d.status == ScheduledDoseStatus.taken ||
                        d.status == ScheduledDoseStatus.skipped,
                  )
                  .toList();

              final activeGroups = scheduleEngine.groupByEffectiveTime(activeDoses);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final group in activeGroups) ...[
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 6, top: 4),
                      child: Text(
                        formatTimeHm(group.dueAt.hour, group.dueAt.minute),
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: group.doses.any((d) => d.isOverdue)
                                  ? Theme.of(context).colorScheme.error
                                  : null,
                            ),
                      ),
                    ),
                    for (final dose in group.doses) ...[
                      _DoseCard(
                        dose: dose,
                        onQuickConfirm: () => _quickConfirm(dose),
                        onTap: () => _showDoseActionSheet(context, dose),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                  if (resolvedDoses.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _ResolvedDosesSection(
                      resolvedDoses: resolvedDoses,
                      onUndo: _undoDose,
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _quickConfirm(ScheduledDose dose) async {
    final now = ref.read(clockProvider)();
    await ref.read(doseActionServiceProvider).confirmDose(
          dose.medicine.id,
          dose.scheduledAt,
          now: now,
        );
    await ref.read(reminderCoordinatorProvider).resyncNextAlarm(now: now);
    ref.read(calendarRefreshTickProvider.notifier).state++;
  }

  Future<void> _undoDose(ScheduledDose dose) async {
    final now = ref.read(clockProvider)();
    await ref.read(doseActionServiceProvider).undoDoseAction(
          dose.medicine.id,
          dose.scheduledAt,
        );
    await ref.read(reminderCoordinatorProvider).resyncNextAlarm(now: now);
    ref.read(calendarRefreshTickProvider.notifier).state++;
  }

  Future<void> _showDoseActionSheet(BuildContext context, ScheduledDose dose) async {
    final l10n = AppLocalizations.of(context)!;
    final noteController = TextEditingController();
    final now = ref.read(clockProvider)();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        final bottomInset = math.max(
          MediaQuery.viewInsetsOf(ctx).bottom,
          MediaQuery.viewPaddingOf(ctx).bottom,
        );
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            20 + bottomInset,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Theme.of(ctx).colorScheme.onSurface.withValues(alpha: 0.18),
                    borderRadius: GlassTokens.pillBorderRadius,
                  ),
                ),
              ),
              Text(
                dose.medicine.name,
                style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              if (dose.medicine.recipient != null &&
                  dose.medicine.recipient!.trim().isNotEmpty) ...[
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: RecipientChip(
                    key: const Key('sheet_recipient_chip'),
                    recipient: dose.medicine.recipient,
                  ),
                ),
              ],
              const SizedBox(height: 6),
              Text(
                '${formatQuantity(dose.expectedQuantity)} ${localizedUnitLabel(l10n, dose.medicine.unit, dose.medicine.customUnitLabel)}',
                style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: noteController,
                decoration: InputDecoration(
                  hintText: l10n.noteHint,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        await ref.read(doseActionServiceProvider).skipDose(
                              dose.medicine.id,
                              dose.scheduledAt,
                              note: noteController.text.trim().isEmpty
                                  ? null
                                  : noteController.text.trim(),
                              now: now,
                            );
                        await ref.read(reminderCoordinatorProvider).resyncNextAlarm(now: now);
                        ref.read(calendarRefreshTickProvider.notifier).state++;
                        if (ctx.mounted) Navigator.of(ctx).pop();
                      },
                      child: Text(l10n.skip),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () async {
                        await ref.read(doseActionServiceProvider).confirmDose(
                              dose.medicine.id,
                              dose.scheduledAt,
                              note: noteController.text.trim().isEmpty
                                  ? null
                                  : noteController.text.trim(),
                              now: now,
                            );
                        await ref.read(reminderCoordinatorProvider).resyncNextAlarm(now: now);
                        ref.read(calendarRefreshTickProvider.notifier).state++;
                        if (ctx.mounted) Navigator.of(ctx).pop();
                      },
                      child: Text(l10n.confirm),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: ReminderCoordinator.delayPresets.map((preset) {
                  return ActionChip(
                    label: Text(l10n.delayMinutesLabel(preset.inMinutes)),
                    onPressed: () async {
                      await ref.read(doseActionServiceProvider).delayDose(
                            dose.medicine.id,
                            dose.scheduledAt,
                            delay: preset,
                            note: noteController.text.trim().isEmpty
                                ? null
                                : noteController.text.trim(),
                            now: now,
                          );
                      await ref.read(reminderCoordinatorProvider).resyncNextAlarm(now: now);
                      ref.read(calendarRefreshTickProvider.notifier).state++;
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
    );
    noteController.dispose();
  }

  Future<void> _showRefillDialog(BuildContext context, MedicineWithSlots medWithSlots) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _RefillDialog(
        medicineName: medWithSlots.medicine.name,
        onConfirm: (parsed) async {
          await ref.read(stockServiceProvider).refillStock(
                medWithSlots.medicine.id,
                addedQuantity: parsed,
              );
          ref.read(calendarRefreshTickProvider.notifier).state++;
        },
      ),
    );
  }
}

class _RefillDialog extends StatefulWidget {
  const _RefillDialog({
    required this.medicineName,
    required this.onConfirm,
  });

  final String medicineName;
  final Future<void> Function(double amount) onConfirm;

  @override
  State<_RefillDialog> createState() => _RefillDialogState();
}

class _RefillDialogState extends State<_RefillDialog> {
  final TextEditingController _controller = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text('${l10n.refill}: ${widget.medicineName}'),
      content: TextField(
        key: const Key('refill_quantity_input'),
        controller: _controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: l10n.refillAmountLabel,
          errorText: _errorText,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('refill_confirm_button'),
          onPressed: () async {
            final parsed = double.tryParse(_controller.text.trim());
            if (parsed == null || parsed <= 0) {
              setState(() => _errorText = '> 0');
              return;
            }
            await widget.onConfirm(parsed);
            if (context.mounted) Navigator.of(context).pop();
          },
          child: Text(l10n.refill),
        ),
      ],
    );
  }
}

class _LowStockBanner extends StatelessWidget {
  const _LowStockBanner({
    required this.medWithSlots,
    required this.status,
    required this.onRefill,
  });

  final MedicineWithSlots medWithSlots;
  final StockStatus status;
  final VoidCallback onRefill;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final med = medWithSlots.medicine;
    final unitText = localizedUnitLabel(l10n, med.unit, med.customUnitLabel);
    final qtyText = '${formatQuantity(status.currentQuantity ?? 0)} $unitText';
    final subtitle = status.estimatedDaysRemaining == 0
        ? l10n.outOfStock
        : (status.estimatedDaysRemaining != null
            ? l10n.runsOutInDays(status.estimatedDaysRemaining!)
            : l10n.lowStockBannerTitle);

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GlassSurface(
      key: Key('low_stock_banner_${med.id}'),
      padding: const EdgeInsets.all(14),
      tintColor: Theme.of(context).colorScheme.error.withValues(alpha: isDark ? 0.16 : 0.09),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline_rounded, color: Theme.of(context).colorScheme.error, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  subtitle,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              GlassIconBadge(
                icon: iconForMedicine(med.icon),
                color: Theme.of(context).colorScheme.error,
                size: 38,
                iconSize: 19,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(med.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(l10n.remainingStock(qtyText), style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              FilledButton.tonal(
                key: Key('refill_button_${med.id}'),
                onPressed: onRefill,
                child: Text(l10n.refill),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DoseCard extends StatelessWidget {
  const _DoseCard({
    required this.dose,
    required this.onQuickConfirm,
    required this.onTap,
  });

  final ScheduledDose dose;
  final VoidCallback onQuickConfirm;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final unitText = localizedUnitLabel(l10n, dose.medicine.unit, dose.medicine.customUnitLabel);

    return GlassSurface(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: GlassTokens.cardBorderRadius,
          onTap: onTap,
          child: Row(
            children: [
              GlassIconBadge(icon: iconForMedicine(dose.medicine.icon)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dose.medicine.name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    Text(
                      '${formatQuantity(dose.expectedQuantity)} $unitText',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (dose.medicine.recipient != null &&
                        dose.medicine.recipient!.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      RecipientChip(
                        key: Key('dose_recipient_chip_${dose.medicine.id}'),
                        recipient: dose.medicine.recipient,
                      ),
                    ],
                    if (dose.isOverdue)
                      Text(
                        l10n.overdue,
                        style: TextStyle(
                          fontSize: 11,
                          color: Theme.of(context).colorScheme.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    _DoseNoteRow(note: dose.log?.note),
                  ],
                ),
              ),
              IconButton(
                key: Key('quick_confirm_${dose.medicine.id}'),
                icon: const Icon(Icons.check_circle_outline_rounded, size: 28),
                color: Theme.of(context).colorScheme.secondary,
                onPressed: onQuickConfirm,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResolvedDoseCard extends StatelessWidget {
  const _ResolvedDoseCard({
    required this.dose,
    required this.onUndo,
  });

  final ScheduledDose dose;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isTaken = dose.status == ScheduledDoseStatus.taken;

    return GlassSurface(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Icon(
            isTaken ? Icons.check_circle_rounded : Icons.cancel_outlined,
            color: isTaken
                ? Theme.of(context).colorScheme.secondary
                : Theme.of(context).colorScheme.outline,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(dose.medicine.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(
                  '${formatTimeHm(dose.scheduledAt.hour, dose.scheduledAt.minute)} • ${isTaken ? l10n.taken : l10n.skipped}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (dose.medicine.recipient != null &&
                    dose.medicine.recipient!.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  RecipientChip(
                    key: Key('resolved_recipient_chip_${dose.medicine.id}'),
                    recipient: dose.medicine.recipient,
                  ),
                ],
                _DoseNoteRow(note: dose.log?.note),
              ],
            ),
          ),
          TextButton(
            key: Key('undo_dose_${dose.medicine.id}'),
            onPressed: onUndo,
            child: Text(l10n.undo),
          ),
        ],
      ),
    );
  }
}

class _DoseNoteRow extends StatelessWidget {
  const _DoseNoteRow({required this.note});

  final String? note;

  @override
  Widget build(BuildContext context) {
    final trimmed = note?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return const SizedBox.shrink();
    }
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(Icons.sticky_note_2_outlined, size: 13, color: color),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              trimmed,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: color,
                    fontStyle: FontStyle.italic,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}


class _ResolvedDosesSection extends StatefulWidget {
  const _ResolvedDosesSection({
    required this.resolvedDoses,
    required this.onUndo,
  });

  final List<ScheduledDose> resolvedDoses;
  final Future<void> Function(ScheduledDose dose) onUndo;

  @override
  State<_ResolvedDosesSection> createState() => _ResolvedDosesSectionState();
}

class _ResolvedDosesSectionState extends State<_ResolvedDosesSection> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          key: const Key('resolved_section_toggle'),
          onTap: () => setState(() => _expanded = !_expanded),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            child: Row(
              children: [
                Text(
                  '${l10n.resolvedTasks} (${widget.resolvedDoses.length})',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const Spacer(),
                Icon(
                  _expanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                ),
              ],
            ),
          ),
        ),
        if (_expanded)
          for (final dose in widget.resolvedDoses) ...[
            _ResolvedDoseCard(
              dose: dose,
              onUndo: () => widget.onUndo(dose),
            ),
            const SizedBox(height: 8),
          ],
      ],
    );
  }
}
