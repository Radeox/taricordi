import 'package:taricordi/domain/enums.dart';

int encodeWeekdaysMask(Set<int> weekdays) {
  var mask = 0;
  for (final day in weekdays) {
    mask |= 1 << (day - 1);
  }
  return mask;
}

Set<int> decodeWeekdaysMask(int? mask) {
  if (mask == null || mask == 0) return const <int>{};
  final result = <int>{};
  for (var day = 1; day <= 7; day++) {
    if ((mask & (1 << (day - 1))) != 0) {
      result.add(day);
    }
  }
  return Set<int>.unmodifiable(result);
}

class Medicine {
  const Medicine({
    required this.id,
    required this.name,
    required this.icon,
    required this.unit,
    this.customUnitLabel,
    this.notes,
    this.recipient,
    required this.recurrenceType,
    this.intervalDays,
    this.weekdays = const <int>{},
    this.dayOfMonth,
    required this.startAt,
    this.endAt,
    required this.isPaused,
    required this.trackStock,
    this.stockQuantity,
    this.lowStockThreshold,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String name;
  final MedicineIcon icon;
  final MeasurementUnit unit;
  final String? customUnitLabel;
  final String? notes;
  final String? recipient;
  final RecurrenceType recurrenceType;
  final int? intervalDays;
  final Set<int> weekdays;
  final int? dayOfMonth;
  final DateTime startAt;
  final DateTime? endAt;
  final bool isPaused;
  final bool trackStock;
  final double? stockQuantity;
  final double? lowStockThreshold;
  final DateTime createdAt;
  final DateTime updatedAt;
}

class DoseScheduleSlot {
  const DoseScheduleSlot({
    required this.id,
    required this.medicineId,
    required this.hour,
    required this.minute,
    required this.quantity,
  });

  final int id;
  final int medicineId;
  final int hour;
  final int minute;
  final double quantity;
}

class MedicineWithSlots {
  const MedicineWithSlots({
    required this.medicine,
    required this.slots,
  });

  final Medicine medicine;
  final List<DoseScheduleSlot> slots;
}

class MedicineDraft {
  const MedicineDraft({
    required this.name,
    this.icon = MedicineIcon.pill,
    required this.unit,
    this.customUnitLabel,
    this.notes,
    this.recipient,
    required this.recurrenceType,
    this.intervalDays,
    this.weekdays,
    this.dayOfMonth,
    required this.startAt,
    this.endAt,
    this.isPaused = false,
    this.trackStock = false,
    this.stockQuantity,
    this.lowStockThreshold,
  });

  final String name;
  final MedicineIcon icon;
  final MeasurementUnit unit;
  final String? customUnitLabel;
  final String? notes;
  final String? recipient;
  final RecurrenceType recurrenceType;
  final int? intervalDays;
  final Set<int>? weekdays;
  final int? dayOfMonth;
  final DateTime startAt;
  final DateTime? endAt;
  final bool isPaused;
  final bool trackStock;
  final double? stockQuantity;
  final double? lowStockThreshold;
}

class DoseSlotDraft {
  const DoseSlotDraft({
    required this.hour,
    required this.minute,
    required this.quantity,
  });

  final int hour;
  final int minute;
  final double quantity;
}

class DoseLog {
  const DoseLog({
    required this.id,
    required this.medicineId,
    this.slotId,
    required this.scheduledAt,
    required this.status,
    required this.quantityTaken,
    required this.actedAt,
    this.delayedUntil,
    this.note,
  });

  final int id;
  final int medicineId;
  final int? slotId;
  final DateTime scheduledAt;
  final DoseStatus status;
  final double quantityTaken;
  final DateTime actedAt;
  final DateTime? delayedUntil;
  final String? note;
}

class DoseLogDraft {
  const DoseLogDraft({
    required this.medicineId,
    this.slotId,
    required this.scheduledAt,
    required this.status,
    required this.quantityTaken,
    required this.actedAt,
    this.delayedUntil,
    this.note,
  });

  final int medicineId;
  final int? slotId;
  final DateTime scheduledAt;
  final DoseStatus status;
  final double quantityTaken;
  final DateTime actedAt;
  final DateTime? delayedUntil;
  final String? note;
}

class AppSettings {
  const AppSettings({
    this.reminderMode = ReminderMode.lockscreenPopup,
    this.defaultDelayMinutes = 30,
    this.reRemindIntervalMinutes = 15,
    this.themePreference = ThemePreference.system,
    this.localePreference = LocalePreference.system,
  });

  final ReminderMode reminderMode;
  final int defaultDelayMinutes;
  final int reRemindIntervalMinutes;
  final ThemePreference themePreference;
  final LocalePreference localePreference;

  AppSettings copyWith({
    ReminderMode? reminderMode,
    int? defaultDelayMinutes,
    int? reRemindIntervalMinutes,
    ThemePreference? themePreference,
    LocalePreference? localePreference,
  }) {
    return AppSettings(
      reminderMode: reminderMode ?? this.reminderMode,
      defaultDelayMinutes: defaultDelayMinutes ?? this.defaultDelayMinutes,
      reRemindIntervalMinutes: reRemindIntervalMinutes ?? this.reRemindIntervalMinutes,
      themePreference: themePreference ?? this.themePreference,
      localePreference: localePreference ?? this.localePreference,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppSettings &&
        other.reminderMode == reminderMode &&
        other.defaultDelayMinutes == defaultDelayMinutes &&
        other.reRemindIntervalMinutes == reRemindIntervalMinutes &&
        other.themePreference == themePreference &&
        other.localePreference == localePreference;
  }

  @override
  int get hashCode => Object.hash(
        reminderMode,
        defaultDelayMinutes,
        reRemindIntervalMinutes,
        themePreference,
        localePreference,
      );
}
