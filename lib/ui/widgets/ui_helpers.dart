import 'package:flutter/material.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/models.dart';
import 'package:taricordi/l10n/generated/app_localizations.dart';

IconData iconForMedicine(MedicineIcon icon) {
  return switch (icon) {
    MedicineIcon.pill => Icons.medication_rounded,
    MedicineIcon.bottle => Icons.local_drink_rounded,
    MedicineIcon.dropper => Icons.water_drop_rounded,
    MedicineIcon.cream => Icons.healing_rounded,
    MedicineIcon.inhaler => Icons.air_rounded,
    MedicineIcon.syringe => Icons.vaccines_rounded,
    MedicineIcon.sachet => Icons.inventory_2_rounded,
    MedicineIcon.other => Icons.medical_services_rounded,
  };
}

String formatQuantity(double qty) {
  if (qty == qty.roundToDouble()) {
    return qty.toInt().toString();
  }
  return qty.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
}

String localizedUnitLabel(AppLocalizations l10n, MeasurementUnit unit, [String? customLabel]) {
  return switch (unit) {
    MeasurementUnit.pills => l10n.unitPills,
    MeasurementUnit.tablets => l10n.unitTablets,
    MeasurementUnit.capsules => l10n.unitCapsules,
    MeasurementUnit.ml => l10n.unitMl,
    MeasurementUnit.drops => l10n.unitDrops,
    MeasurementUnit.applications => l10n.unitApplications,
    MeasurementUnit.puffs => l10n.unitPuffs,
    MeasurementUnit.mg => l10n.unitMg,
    MeasurementUnit.grams => l10n.unitGrams,
    MeasurementUnit.sachets => l10n.unitSachets,
    MeasurementUnit.custom =>
      (customLabel != null && customLabel.trim().isNotEmpty) ? customLabel.trim() : l10n.unitCustom,
  };
}

String formatTimeHm(int hour, int minute) {
  final h = hour.toString().padLeft(2, '0');
  final m = minute.toString().padLeft(2, '0');
  return '$h:$m';
}

String formatScheduleSummary(AppLocalizations l10n, MedicineWithSlots item) {
  final med = item.medicine;
  final times = item.slots.map((s) => formatTimeHm(s.hour, s.minute)).join(', ');
  final freq = switch (med.recurrenceType) {
    RecurrenceType.daily => l10n.recurrenceDaily,
    RecurrenceType.everyXDays => '${l10n.recurrenceEveryXDays} (${med.intervalDays ?? 1})',
    RecurrenceType.specificWeekdays => l10n.recurrenceWeekdays,
    RecurrenceType.monthly => '${l10n.recurrenceMonthly} (${med.dayOfMonth ?? 1})',
  };
  return '$freq — $times';
}
