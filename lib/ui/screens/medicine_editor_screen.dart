import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/exceptions.dart';
import 'package:taricordi/domain/models.dart';
import 'package:taricordi/l10n/generated/app_localizations.dart';
import 'package:taricordi/providers/app_providers.dart';
import 'package:taricordi/ui/widgets/ambient_cloud_background.dart';
import 'package:taricordi/ui/widgets/glass_surface.dart';
import 'package:taricordi/ui/widgets/ui_helpers.dart';

class _EditableSlot {
  _EditableSlot({
    required this.hour,
    required this.minute,
    required String quantityText,
  }) : quantityController = TextEditingController(text: quantityText);

  int hour;
  int minute;
  final TextEditingController quantityController;

  void dispose() => quantityController.dispose();
}

class MedicineEditorScreen extends ConsumerStatefulWidget {
  const MedicineEditorScreen({
    super.key,
    this.existing,
  });

  final MedicineWithSlots? existing;

  @override
  ConsumerState<MedicineEditorScreen> createState() => _MedicineEditorScreenState();
}

class _MedicineEditorScreenState extends ConsumerState<MedicineEditorScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _customUnitController;
  late final TextEditingController _recipientController;
  late final TextEditingController _notesController;
  late final TextEditingController _intervalDaysController;
  late final TextEditingController _dayOfMonthController;
  late final TextEditingController _stockQtyController;
  late final TextEditingController _lowStockController;

  MedicineIcon _icon = MedicineIcon.pill;
  MeasurementUnit _unit = MeasurementUnit.pills;
  RecurrenceType _recurrenceType = RecurrenceType.daily;
  Set<int> _weekdays = {1, 3, 5};
  late DateTime _startAt;
  DateTime? _endAt;
  bool _trackStock = false;
  late List<_EditableSlot> _slots;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final med = existing?.medicine;
    final now = ref.read(clockProvider)();

    _nameController = TextEditingController(text: med?.name ?? '');
    _customUnitController = TextEditingController(text: med?.customUnitLabel ?? '');
    _recipientController = TextEditingController(text: med?.recipient ?? '');
    _notesController = TextEditingController(text: med?.notes ?? '');
    _intervalDaysController = TextEditingController(text: (med?.intervalDays ?? 2).toString());
    _dayOfMonthController = TextEditingController(text: (med?.dayOfMonth ?? 1).toString());
    _stockQtyController =
        TextEditingController(text: med?.stockQuantity != null ? formatQuantity(med!.stockQuantity!) : '30');
    _lowStockController = TextEditingController(
      text: med?.lowStockThreshold != null ? formatQuantity(med!.lowStockThreshold!) : '5',
    );

    if (med != null) {
      _icon = med.icon;
      _unit = med.unit;
      _recurrenceType = med.recurrenceType;
      _weekdays = med.weekdays.isEmpty ? {1, 3, 5} : Set<int>.from(med.weekdays);
      _startAt = med.startAt.toLocal();
      _endAt = med.endAt?.toLocal();
      _trackStock = med.trackStock;
    } else {
      _startAt = DateTime(now.year, now.month, now.day, 0, 0);
    }

    if (existing != null && existing.slots.isNotEmpty) {
      _slots = existing.slots
          .map(
            (s) => _EditableSlot(
              hour: s.hour,
              minute: s.minute,
              quantityText: formatQuantity(s.quantity),
            ),
          )
          .toList();
    } else {
      _slots = [_EditableSlot(hour: 8, minute: 0, quantityText: '1')];
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _customUnitController.dispose();
    _recipientController.dispose();
    _notesController.dispose();
    _intervalDaysController.dispose();
    _dayOfMonthController.dispose();
    _stockQtyController.dispose();
    _lowStockController.dispose();
    for (final s in _slots) {
      s.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final distinctRecipients = ref.watch(distinctRecipientsProvider);
    final currentRecipientTrimmed = _recipientController.text.trim();
    final currentRecipientLower = currentRecipientTrimmed.toLowerCase();

    return AmbientCloudBackground(
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.existing == null ? l10n.addMedicine : l10n.editMedicine),
        ),
        body: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            16 + MediaQuery.paddingOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_validationError != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: GlassSurface(
                    key: const Key('editor_validation_error'),
                    padding: const EdgeInsets.all(12),
                    tintColor: Theme.of(context).colorScheme.error.withValues(alpha: 0.2),
                    child: Text(
                      _validationError!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              // Section 1: Medicine
              GlassSectionHeader(
                key: const Key('editor_section_medicine'),
                icon: Icons.medication_outlined,
                title: l10n.medicineSection,
              ),
              GlassSurface(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      key: const Key('medicine_name_input'),
                      controller: _nameController,
                      decoration: InputDecoration(
                        labelText: l10n.nameLabel,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      children: MedicineIcon.values.map((ic) {
                        return ChoiceChip(
                          selected: _icon == ic,
                          label: Icon(iconForMedicine(ic), size: 18),
                          onSelected: (_) => setState(() => _icon = ic),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<MeasurementUnit>(
                      key: const Key('unit_dropdown'),
                      initialValue: _unit,
                      isDense: true,
                      menuMaxHeight: 360,
                      decoration: InputDecoration(
                        labelText: l10n.unitLabel,
                      ),
                      items: [
                        MeasurementUnit.pills,
                        MeasurementUnit.custom,
                        ...MeasurementUnit.values.where(
                          (u) => u != MeasurementUnit.pills && u != MeasurementUnit.custom,
                        ),
                      ].map((u) {
                        return DropdownMenuItem<MeasurementUnit>(
                          key: Key('unit_option_${u.name}'),
                          value: u,
                          child: Text(localizedUnitLabel(l10n, u)),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _unit = val);
                      },
                    ),
                    if (_unit == MeasurementUnit.custom) ...[
                      const SizedBox(height: 12),
                      TextField(
                        key: const Key('custom_unit_input'),
                        controller: _customUnitController,
                        decoration: InputDecoration(
                          labelText: l10n.customUnitLabel,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Section 2: Reminder times (swapped above Frequency so quantity sits next to unit)
              GlassSectionHeader(
                key: const Key('editor_section_dose_times'),
                icon: Icons.schedule_rounded,
                title: l10n.doseTimesLabel,
              ),
              GlassSurface(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < _slots.length; i++) ...[
                      Row(
                        children: [
                          OutlinedButton(
                            key: Key('slot_time_$i'),
                            onPressed: () async {
                              final picked = await showTimePicker(
                                context: context,
                                initialTime: TimeOfDay(hour: _slots[i].hour, minute: _slots[i].minute),
                              );
                              if (picked != null) {
                                setState(() {
                                  _slots[i].hour = picked.hour;
                                  _slots[i].minute = picked.minute;
                                });
                              }
                            },
                            child: Text(formatTimeHm(_slots[i].hour, _slots[i].minute)),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              key: Key('slot_quantity_$i'),
                              controller: _slots[i].quantityController,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: InputDecoration(
                                labelText: l10n.quantityLabel,
                                isDense: true,
                              ),
                            ),
                          ),
                          if (_slots.length > 1)
                            IconButton(
                              icon: const Icon(Icons.delete_outline_rounded),
                              onPressed: () {
                                setState(() {
                                  final removed = _slots.removeAt(i);
                                  removed.dispose();
                                });
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                    ],
                    TextButton.icon(
                      key: const Key('add_slot_button'),
                      onPressed: () {
                        setState(() {
                          final nextHour = (_slots.isEmpty ? 8 : (_slots.last.hour + 11) % 24);
                          final nextMinute = _slots.isEmpty ? 0 : 30;
                          _slots.add(
                            _EditableSlot(
                              hour: nextHour,
                              minute: nextMinute,
                              quantityText: '1',
                            ),
                          );
                        });
                      },
                      icon: const Icon(Icons.add_rounded),
                      label: Text(l10n.addTimeSlot),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Section 3: Frequency
              GlassSectionHeader(
                key: const Key('editor_section_recurrence'),
                icon: Icons.repeat_rounded,
                title: l10n.recurrenceLabel,
              ),
              GlassSurface(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        ChoiceChip(
                          key: const Key('recurrence_daily'),
                          label: Text(l10n.recurrenceDaily),
                          selected: _recurrenceType == RecurrenceType.daily,
                          onSelected: (_) => setState(() => _recurrenceType = RecurrenceType.daily),
                        ),
                        ChoiceChip(
                          key: const Key('recurrence_everyXDays'),
                          label: Text(l10n.recurrenceEveryXDays),
                          selected: _recurrenceType == RecurrenceType.everyXDays,
                          onSelected: (_) => setState(() => _recurrenceType = RecurrenceType.everyXDays),
                        ),
                        ChoiceChip(
                          key: const Key('recurrence_specificWeekdays'),
                          label: Text(l10n.recurrenceWeekdays),
                          selected: _recurrenceType == RecurrenceType.specificWeekdays,
                          onSelected: (_) =>
                              setState(() => _recurrenceType = RecurrenceType.specificWeekdays),
                        ),
                        ChoiceChip(
                          key: const Key('recurrence_monthly'),
                          label: Text(l10n.recurrenceMonthly),
                          selected: _recurrenceType == RecurrenceType.monthly,
                          onSelected: (_) => setState(() => _recurrenceType = RecurrenceType.monthly),
                        ),
                      ],
                    ),
                    if (_recurrenceType == RecurrenceType.everyXDays) ...[
                      const SizedBox(height: 12),
                      TextField(
                        key: const Key('interval_days_input'),
                        controller: _intervalDaysController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: l10n.intervalDaysLabel,
                        ),
                      ),
                    ],
                    if (_recurrenceType == RecurrenceType.specificWeekdays) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 6,
                        children: [
                          for (var day = 1; day <= 7; day++)
                            FilterChip(
                              label: Text('$day'),
                              selected: _weekdays.contains(day),
                              onSelected: (sel) {
                                setState(() {
                                  if (sel) {
                                    _weekdays.add(day);
                                  } else {
                                    _weekdays.remove(day);
                                  }
                                });
                              },
                            ),
                        ],
                      ),
                    ],
                    if (_recurrenceType == RecurrenceType.monthly) ...[
                      const SizedBox(height: 12),
                      TextField(
                        key: const Key('day_of_month_input'),
                        controller: _dayOfMonthController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: l10n.dayOfMonthLabel,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.startDateLabel),
                      subtitle: Text(
                        '${_startAt.year}-${_startAt.month.toString().padLeft(2, '0')}-${_startAt.day.toString().padLeft(2, '0')}',
                      ),
                      trailing: const Icon(Icons.calendar_today_rounded),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _startAt,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) {
                          setState(() => _startAt = DateTime(picked.year, picked.month, picked.day));
                        }
                      },
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.endDateLabel),
                      subtitle: Text(
                        _endAt == null
                            ? l10n.noEndDate
                            : '${_endAt!.year}-${_endAt!.month.toString().padLeft(2, '0')}-${_endAt!.day.toString().padLeft(2, '0')}',
                      ),
                      trailing: _endAt == null
                          ? const Icon(Icons.calendar_today_rounded)
                          : IconButton(
                              icon: const Icon(Icons.clear_rounded),
                              onPressed: () => setState(() => _endAt = null),
                            ),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _endAt ?? _startAt.add(const Duration(days: 7)),
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) {
                          setState(() => _endAt = DateTime(picked.year, picked.month, picked.day, 23, 59));
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Section 4: Stock tracking
              GlassSectionHeader(
                key: const Key('editor_section_stock'),
                icon: Icons.inventory_2_outlined,
                title: l10n.stockSection,
              ),
              GlassSurface(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      key: const Key('track_stock_switch'),
                      title: Text(l10n.trackStockLabel),
                      value: _trackStock,
                      onChanged: (v) => setState(() => _trackStock = v),
                    ),
                    if (_trackStock) ...[
                      TextField(
                        key: const Key('stock_quantity_input'),
                        controller: _stockQtyController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: l10n.currentStockLabel,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        key: const Key('low_stock_threshold_input'),
                        controller: _lowStockController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: l10n.lowStockThresholdLabel,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Section 5: Additional details (Recipient above Notes)
              GlassSectionHeader(
                key: const Key('editor_section_details'),
                icon: Icons.person_outline_rounded,
                title: l10n.additionalDetailsSection,
              ),
              GlassSurface(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (distinctRecipients.isNotEmpty) ...[
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: distinctRecipients.map((name) {
                          final isSelected =
                              currentRecipientLower.isNotEmpty && currentRecipientLower == name.toLowerCase();
                          return ChoiceChip(
                            key: Key('recipient_chip_${name.toLowerCase()}'),
                            label: Text(name),
                            selected: isSelected,
                            onSelected: (_) {
                              setState(() {
                                if (isSelected) {
                                  _recipientController.clear();
                                } else {
                                  _recipientController.text = name;
                                  _recipientController.selection = TextSelection.collapsed(
                                    offset: name.length,
                                  );
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 10),
                    ],
                    TextField(
                      key: const Key('medicine_recipient_input'),
                      controller: _recipientController,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: l10n.recipientLabel,
                        hintText: l10n.recipientHint,
                        suffixIcon: _recipientController.text.isNotEmpty
                            ? IconButton(
                                key: const Key('recipient_clear_button'),
                                icon: const Icon(Icons.clear_rounded),
                                onPressed: () => setState(() => _recipientController.clear()),
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('medicine_notes_input'),
                      controller: _notesController,
                      decoration: InputDecoration(
                        labelText: l10n.notesLabel,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                key: const Key('save_medicine_button'),
                onPressed: _save,
                child: Text(l10n.save),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    setState(() => _validationError = null);

    final slotDrafts = <DoseSlotDraft>[];
    for (final s in _slots) {
      final qty = double.tryParse(s.quantityController.text.trim()) ?? -1;
      slotDrafts.add(DoseSlotDraft(hour: s.hour, minute: s.minute, quantity: qty));
    }

    final trimmedRecipient = _recipientController.text.trim();
    final draft = MedicineDraft(
      name: _nameController.text,
      icon: _icon,
      unit: _unit,
      customUnitLabel: _unit == MeasurementUnit.custom ? _customUnitController.text : null,
      notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
      recipient: trimmedRecipient.isEmpty ? null : trimmedRecipient,
      recurrenceType: _recurrenceType,
      intervalDays: _recurrenceType == RecurrenceType.everyXDays
          ? int.tryParse(_intervalDaysController.text.trim())
          : null,
      weekdays: _recurrenceType == RecurrenceType.specificWeekdays ? _weekdays : null,
      dayOfMonth: _recurrenceType == RecurrenceType.monthly
          ? int.tryParse(_dayOfMonthController.text.trim())
          : null,
      startAt: _startAt,
      endAt: _endAt,
      isPaused: widget.existing?.medicine.isPaused ?? false,
      trackStock: _trackStock,
      stockQuantity: _trackStock ? double.tryParse(_stockQtyController.text.trim()) : null,
      lowStockThreshold: _trackStock && _lowStockController.text.trim().isNotEmpty
          ? double.tryParse(_lowStockController.text.trim())
          : null,
    );

    try {
      final repo = ref.read(medicineRepositoryProvider);
      if (widget.existing == null) {
        await repo.createMedicine(draft, slotDrafts);
      } else {
        await repo.updateMedicine(widget.existing!.medicine.id, draft, slotDrafts);
      }
      final now = ref.read(clockProvider)();
      await ref.read(reminderCoordinatorProvider).resyncNextAlarm(now: now);
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    } on DomainValidationException catch (e) {
      setState(() => _validationError = e.message);
    }
  }
}
