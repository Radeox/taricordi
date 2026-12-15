import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/exceptions.dart';
import 'package:taricordi/domain/models.dart';

class DomainValidators {
  DomainValidators._();

  static void validateMedicineDraft(
    MedicineDraft draft,
    List<DoseSlotDraft> slots,
  ) {
    final trimmedName = draft.name.trim();
    if (trimmedName.isEmpty || trimmedName.length > 100) {
      throw const DomainValidationException(
        code: 'invalid_name',
        field: 'name',
        message: 'Medicine name must be between 1 and 100 characters.',
      );
    }

    if (draft.notes != null && draft.notes!.length > 500) {
      throw const DomainValidationException(
        code: 'invalid_notes',
        field: 'notes',
        message: 'Notes must be at most 500 characters.',
      );
    }

    if (draft.recipient != null && draft.recipient!.trim().length > 50) {
      throw const DomainValidationException(
        code: 'invalid_recipient',
        field: 'recipient',
        message: 'Recipient must be at most 50 characters.',
      );
    }

    if (draft.unit == MeasurementUnit.custom) {
      final label = draft.customUnitLabel?.trim() ?? '';
      if (label.isEmpty || label.length > 30) {
        throw const DomainValidationException(
          code: 'invalid_custom_unit_label',
          field: 'customUnitLabel',
          message: 'Custom unit label must be between 1 and 30 characters when unit is custom.',
        );
      }
    } else if (draft.customUnitLabel != null) {
      throw const DomainValidationException(
        code: 'unexpected_custom_unit_label',
        field: 'customUnitLabel',
        message: 'Custom unit label must be null when unit is not custom.',
      );
    }

    switch (draft.recurrenceType) {
      case RecurrenceType.daily:
        break;
      case RecurrenceType.everyXDays:
        if (draft.intervalDays == null || draft.intervalDays! < 1) {
          throw const DomainValidationException(
            code: 'invalid_interval_days',
            field: 'intervalDays',
            message: 'intervalDays must be >= 1 for everyXDays recurrence.',
          );
        }
      case RecurrenceType.specificWeekdays:
        final days = draft.weekdays;
        if (days == null || days.isEmpty || days.any((d) => d < 1 || d > 7)) {
          throw const DomainValidationException(
            code: 'invalid_weekdays',
            field: 'weekdays',
            message: 'weekdays must be a non-empty subset of 1..7 for specificWeekdays recurrence.',
          );
        }
      case RecurrenceType.monthly:
        final dom = draft.dayOfMonth;
        if (dom == null || dom < 1 || dom > 31) {
          throw const DomainValidationException(
            code: 'invalid_day_of_month',
            field: 'dayOfMonth',
            message: 'dayOfMonth must be between 1 and 31 for monthly recurrence.',
          );
        }
    }

    if (draft.endAt != null && draft.endAt!.isBefore(draft.startAt)) {
      throw const DomainValidationException(
        code: 'invalid_end_at',
        field: 'endAt',
        message: 'endAt must be on or after startAt.',
      );
    }

    if (draft.trackStock) {
      if (draft.stockQuantity == null || draft.stockQuantity! < 0) {
        throw const DomainValidationException(
          code: 'invalid_stock_quantity',
          field: 'stockQuantity',
          message: 'stockQuantity must be >= 0 when trackStock is true.',
        );
      }
      if (draft.lowStockThreshold != null && draft.lowStockThreshold! < 0) {
        throw const DomainValidationException(
          code: 'invalid_low_stock_threshold',
          field: 'lowStockThreshold',
          message: 'lowStockThreshold must be >= 0.',
        );
      }
    }

    validateSlots(slots);
  }

  static void validateSlots(List<DoseSlotDraft> slots) {
    if (slots.isEmpty) {
      throw const DomainValidationException(
        code: 'empty_slots',
        field: 'slots',
        message: 'At least one dose schedule slot is required.',
      );
    }

    final seen = <(int, int)>{};
    for (final slot in slots) {
      if (slot.hour < 0 || slot.hour > 23) {
        throw const DomainValidationException(
          code: 'invalid_slot_hour',
          field: 'hour',
          message: 'Slot hour must be between 0 and 23.',
        );
      }
      if (slot.minute < 0 || slot.minute > 59) {
        throw const DomainValidationException(
          code: 'invalid_slot_minute',
          field: 'minute',
          message: 'Slot minute must be between 0 and 59.',
        );
      }
      if (slot.quantity <= 0) {
        throw const DomainValidationException(
          code: 'invalid_slot_quantity',
          field: 'quantity',
          message: 'Slot quantity must be > 0.',
        );
      }
      if (!seen.add((slot.hour, slot.minute))) {
        throw const DomainValidationException(
          code: 'duplicate_slot',
          field: 'slots',
          message: 'Duplicate (hour, minute) slot is not allowed for the same medicine.',
        );
      }
    }
  }

  static void validateStockUpdate({
    required double quantity,
    double? lowStockThreshold,
  }) {
    if (quantity < 0) {
      throw const DomainValidationException(
        code: 'invalid_stock_quantity',
        field: 'stockQuantity',
        message: 'stockQuantity must be >= 0.',
      );
    }
    if (lowStockThreshold != null && lowStockThreshold < 0) {
      throw const DomainValidationException(
        code: 'invalid_low_stock_threshold',
        field: 'lowStockThreshold',
        message: 'lowStockThreshold must be >= 0.',
      );
    }
  }

  static void validateDoseLogDraft(DoseLogDraft draft) {
    if (draft.quantityTaken < 0) {
      throw const DomainValidationException(
        code: 'invalid_quantity_taken',
        field: 'quantityTaken',
        message: 'quantityTaken must be >= 0.',
      );
    }
    if (draft.note != null && draft.note!.length > 500) {
      throw const DomainValidationException(
        code: 'invalid_note',
        field: 'note',
        message: 'Note must be at most 500 characters.',
      );
    }
    if (draft.status == DoseStatus.delayed) {
      if (draft.delayedUntil == null || !draft.delayedUntil!.isAfter(draft.actedAt)) {
        throw const DomainValidationException(
          code: 'invalid_delayed_until',
          field: 'delayedUntil',
          message: 'delayedUntil must be non-null and strictly after actedAt when status is delayed.',
        );
      }
    } else if (draft.delayedUntil != null) {
      throw const DomainValidationException(
        code: 'unexpected_delayed_until',
        field: 'delayedUntil',
        message: 'delayedUntil must be null unless status is delayed.',
      );
    }
  }

  static void validateAppSettings(AppSettings settings) {
    if (settings.defaultDelayMinutes < 1 || settings.defaultDelayMinutes > 1440) {
      throw const DomainValidationException(
        code: 'invalid_default_delay_minutes',
        field: 'defaultDelayMinutes',
        message: 'defaultDelayMinutes must be between 1 and 1440.',
      );
    }
    if (settings.reRemindIntervalMinutes < 1 || settings.reRemindIntervalMinutes > 1440) {
      throw const DomainValidationException(
        code: 'invalid_re_remind_interval_minutes',
        field: 'reRemindIntervalMinutes',
        message: 'reRemindIntervalMinutes must be between 1 and 1440.',
      );
    }
  }
}
