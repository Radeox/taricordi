import 'dart:ui';

import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/schedule_models.dart';
import 'package:taricordi/l10n/generated/app_localizations.dart';

String formatExactQuantity(double value) {
  if (value == value.roundToDouble()) {
    return value.toInt().toString();
  }
  return value.toString();
}

AppLocalizations resolveNotificationLocalizations(
  LocalePreference preference, {
  Locale? systemLocale,
}) {
  final locale = switch (preference) {
    LocalePreference.en => const Locale('en'),
    LocalePreference.it => const Locale('it'),
    LocalePreference.system =>
      (systemLocale ?? PlatformDispatcher.instance.locale).languageCode == 'it'
          ? const Locale('it')
          : const Locale('en'),
  };
  return lookupAppLocalizations(locale);
}

String _resolveUnitLabel(
  AppLocalizations l10n,
  MeasurementUnit unit,
  String? customUnitLabel,
) {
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
      (customUnitLabel != null && customUnitLabel.trim().isNotEmpty)
          ? customUnitLabel.trim()
          : l10n.unitCustom,
  };
}

String formatDoseNotificationLabel(ScheduledDose dose, AppLocalizations l10n) {
  final qty = formatExactQuantity(dose.expectedQuantity);
  final unitLabel = _resolveUnitLabel(
    l10n,
    dose.medicine.unit,
    dose.medicine.customUnitLabel,
  );
  final base = '${dose.medicine.name} ($qty $unitLabel)';
  final trimmedRecipient = dose.medicine.recipient?.trim();
  if (trimmedRecipient != null && trimmedRecipient.isNotEmpty) {
    return '$base — $trimmedRecipient';
  }
  return base;
}

String formatDosesNotificationBody(
  Iterable<ScheduledDose> doses,
  AppLocalizations l10n,
) {
  return doses.map((d) => formatDoseNotificationLabel(d, l10n)).join(', ');
}
