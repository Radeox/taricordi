enum MeasurementUnit {
  pills,
  tablets,
  capsules,
  ml,
  drops,
  applications,
  puffs,
  mg,
  grams,
  sachets,
  custom;

  static MeasurementUnit fromName(String value) {
    return MeasurementUnit.values.firstWhere(
      (e) => e.name == value,
      orElse: () => throw ArgumentError('Unknown MeasurementUnit: $value'),
    );
  }
}

enum MedicineIcon {
  pill,
  bottle,
  dropper,
  cream,
  inhaler,
  syringe,
  sachet,
  other;

  static MedicineIcon fromName(String value) {
    return MedicineIcon.values.firstWhere(
      (e) => e.name == value,
      orElse: () => throw ArgumentError('Unknown MedicineIcon: $value'),
    );
  }
}

enum RecurrenceType {
  daily,
  everyXDays,
  specificWeekdays,
  monthly;

  static RecurrenceType fromName(String value) {
    return RecurrenceType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => throw ArgumentError('Unknown RecurrenceType: $value'),
    );
  }
}

enum DoseStatus {
  taken,
  skipped,
  delayed;

  static DoseStatus fromName(String value) {
    return DoseStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => throw ArgumentError('Unknown DoseStatus: $value'),
    );
  }
}

enum ReminderMode {
  lockscreenPopup,
  notification;

  static ReminderMode fromName(String value) {
    return ReminderMode.values.firstWhere(
      (e) => e.name == value,
      orElse: () => throw ArgumentError('Unknown ReminderMode: $value'),
    );
  }
}

enum ThemePreference {
  system,
  light,
  dark;

  static ThemePreference fromName(String value) {
    return ThemePreference.values.firstWhere(
      (e) => e.name == value,
      orElse: () => throw ArgumentError('Unknown ThemePreference: $value'),
    );
  }
}

enum LocalePreference {
  system,
  en,
  it;

  static LocalePreference fromName(String value) {
    return LocalePreference.values.firstWhere(
      (e) => e.name == value,
      orElse: () => throw ArgumentError('Unknown LocalePreference: $value'),
    );
  }
}
