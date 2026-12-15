import 'dart:convert';

import 'package:taricordi/data/database/app_database.dart';
import 'package:taricordi/data/repositories/medicine_repository.dart';
import 'package:taricordi/domain/enums.dart';
import 'package:taricordi/domain/exceptions.dart';
import 'package:taricordi/domain/models.dart';
import 'package:taricordi/domain/validators.dart';
import 'package:taricordi/services/reminder_coordinator.dart';

class MedicineImportResult {
  const MedicineImportResult({
    required this.importedCount,
    required this.skippedDuplicates,
  });

  final int importedCount;
  final int skippedDuplicates;
}

class MedicineBackupService {
  MedicineBackupService({
    required AppDatabase database,
    required MedicineRepository medicineRepository,
    required ReminderCoordinator reminderCoordinator,
  })  : _db = database,
        _medicineRepo = medicineRepository,
        _coordinator = reminderCoordinator;

  static const int currentSchemaVersion = 1;

  final AppDatabase _db;
  final MedicineRepository _medicineRepo;
  final ReminderCoordinator _coordinator;

  Future<String> exportToJson({DateTime? now}) async {
    final exportedAt = (now ?? DateTime.now()).toUtc();
    final medicines = await _medicineRepo.getAllMedicines();

    final payload = <String, dynamic>{
      'schemaVersion': currentSchemaVersion,
      'exportedAt': exportedAt.toIso8601String(),
      'medicines': medicines.map(_encodeMedicine).toList(growable: false),
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<MedicineImportResult> importFromJson(
    String rawJson, {
    DateTime? now,
  }) async {
    final referenceNow = now ?? DateTime.now();
    final dynamic decoded;
    try {
      decoded = jsonDecode(rawJson);
    } on FormatException catch (e) {
      throw DomainValidationException(
        code: 'invalid_backup_format',
        field: 'backup',
        message: 'Invalid JSON syntax: ${e.message}',
      );
    }

    final List<dynamic> rawEntries;
    if (decoded is List) {
      rawEntries = decoded;
    } else if (decoded is Map) {
      final rawVersion = decoded['schemaVersion'];
      if (rawVersion != null) {
        if (rawVersion is! int || rawVersion != currentSchemaVersion) {
          throw DomainValidationException(
            code: 'unsupported_schema_version',
            field: 'schemaVersion',
            message: 'Unsupported backup schema version: $rawVersion',
          );
        }
      }
      final meds = decoded['medicines'];
      if (meds is! List) {
        throw const DomainValidationException(
          code: 'invalid_backup_format',
          field: 'medicines',
          message: 'Backup JSON must contain a "medicines" array.',
        );
      }
      rawEntries = meds;
    } else {
      throw const DomainValidationException(
        code: 'invalid_backup_format',
        field: 'backup',
        message: 'Backup JSON root must be an object or array.',
      );
    }

    // Parse & validate ALL entries before writing anything (all-or-nothing).
    final parsedItems = <(MedicineDraft, List<DoseSlotDraft>)>[];
    final defaultStart = DateTime(referenceNow.year, referenceNow.month, referenceNow.day);

    for (var i = 0; i < rawEntries.length; i++) {
      final entry = rawEntries[i];
      if (entry is! Map) {
        throw DomainValidationException(
          code: 'invalid_backup_format',
          field: 'medicines[$i]',
          message: 'Each medicine entry must be a JSON object.',
        );
      }
      final map = Map<String, dynamic>.from(entry);
      final parsed = _parseMedicineEntry(map, index: i, defaultStart: defaultStart);
      DomainValidators.validateMedicineDraft(parsed.$1, parsed.$2);
      parsedItems.add(parsed);
    }

    final existing = await _medicineRepo.getAllMedicines();
    final seenSignatures = <String>{
      for (final item in existing)
        _signature(
          item.medicine.name,
          item.medicine.recipient,
          item.slots
              .map((s) => DoseSlotDraft(hour: s.hour, minute: s.minute, quantity: s.quantity))
              .toList(growable: false),
        ),
    };

    var importedCount = 0;
    var skippedDuplicates = 0;

    await _db.transaction(() async {
      for (final (draft, slots) in parsedItems) {
        final sig = _signature(draft.name, draft.recipient, slots);
        if (seenSignatures.contains(sig)) {
          skippedDuplicates++;
          continue;
        }
        seenSignatures.add(sig);
        await _medicineRepo.createMedicine(draft, slots);
        importedCount++;
      }
    });

    if (importedCount > 0) {
      await _coordinator.resyncNextAlarm(now: referenceNow);
    }

    return MedicineImportResult(
      importedCount: importedCount,
      skippedDuplicates: skippedDuplicates,
    );
  }

  Map<String, dynamic> _encodeMedicine(MedicineWithSlots item) {
    final m = item.medicine;
    final sortedWeekdays = m.weekdays.toList()..sort();
    return <String, dynamic>{
      'name': m.name,
      'icon': m.icon.name,
      'unit': m.unit.name,
      'customUnitLabel': m.customUnitLabel,
      'notes': m.notes,
      'recipient': m.recipient,
      'recurrenceType': m.recurrenceType.name,
      'intervalDays': m.intervalDays,
      'weekdays': sortedWeekdays,
      'dayOfMonth': m.dayOfMonth,
      'startAt': m.startAt.toLocal().toIso8601String(),
      'endAt': m.endAt?.toLocal().toIso8601String(),
      'isPaused': m.isPaused,
      'trackStock': m.trackStock,
      'stockQuantity': m.stockQuantity,
      'lowStockThreshold': m.lowStockThreshold,
      'slots': item.slots
          .map(
            (s) => <String, dynamic>{
              'hour': s.hour,
              'minute': s.minute,
              'quantity': s.quantity,
            },
          )
          .toList(growable: false),
    };
  }

  (MedicineDraft, List<DoseSlotDraft>) _parseMedicineEntry(
    Map<String, dynamic> map, {
    required int index,
    required DateTime defaultStart,
  }) {
    final rawName = map['name'];
    if (rawName is! String) {
      throw DomainValidationException(
        code: 'invalid_backup_format',
        field: 'medicines[$index].name',
        message: 'Medicine name must be a string.',
      );
    }

    final icon = _parseIcon(map['icon'], index);
    final unit = _parseUnit(map['unit'], index);
    final recurrenceType = _parseRecurrence(map['recurrenceType'], index);

    final rawSlots = map['slots'];
    if (rawSlots is! List) {
      throw DomainValidationException(
        code: 'invalid_backup_format',
        field: 'medicines[$index].slots',
        message: 'Medicine must contain a "slots" array.',
      );
    }
    final slots = <DoseSlotDraft>[];
    for (var sIdx = 0; sIdx < rawSlots.length; sIdx++) {
      final rawSlot = rawSlots[sIdx];
      if (rawSlot is! Map) {
        throw DomainValidationException(
          code: 'invalid_backup_format',
          field: 'medicines[$index].slots[$sIdx]',
          message: 'Each slot must be a JSON object.',
        );
      }
      final hour = rawSlot['hour'];
      final minute = rawSlot['minute'];
      final qty = rawSlot['quantity'];
      if (hour is! int || minute is! int || qty is! num) {
        throw DomainValidationException(
          code: 'invalid_backup_format',
          field: 'medicines[$index].slots[$sIdx]',
          message: 'Slot must include integer hour, integer minute, and numeric quantity.',
        );
      }
      slots.add(DoseSlotDraft(hour: hour, minute: minute, quantity: qty.toDouble()));
    }

    final weekdays = _parseWeekdays(map['weekdays'], index);
    final startAt = _parseDateTime(map['startAt'], 'medicines[$index].startAt') ?? defaultStart;
    final endAt = _parseDateTime(map['endAt'], 'medicines[$index].endAt');
    final recipient = _parseRecipient(map['recipient'], index);

    final draft = MedicineDraft(
      name: rawName,
      icon: icon,
      unit: unit,
      customUnitLabel: map['customUnitLabel'] is String ? map['customUnitLabel'] as String : null,
      notes: map['notes'] is String ? map['notes'] as String : null,
      recipient: recipient,
      recurrenceType: recurrenceType,
      intervalDays: map['intervalDays'] is int ? map['intervalDays'] as int : null,
      weekdays: weekdays,
      dayOfMonth: map['dayOfMonth'] is int ? map['dayOfMonth'] as int : null,
      startAt: startAt,
      endAt: endAt,
      isPaused: map['isPaused'] == true,
      trackStock: map['trackStock'] == true,
      stockQuantity: map['stockQuantity'] is num ? (map['stockQuantity'] as num).toDouble() : null,
      lowStockThreshold: map['lowStockThreshold'] is num
          ? (map['lowStockThreshold'] as num).toDouble()
          : null,
    );

    return (draft, slots);
  }

  MedicineIcon _parseIcon(dynamic value, int index) {
    if (value == null) return MedicineIcon.pill;
    if (value is! String) {
      throw DomainValidationException(
        code: 'invalid_backup_format',
        field: 'medicines[$index].icon',
        message: 'Invalid icon value.',
      );
    }
    try {
      return MedicineIcon.fromName(value);
    } on ArgumentError {
      throw DomainValidationException(
        code: 'invalid_backup_format',
        field: 'medicines[$index].icon',
        message: 'Unknown icon: $value',
      );
    }
  }

  MeasurementUnit _parseUnit(dynamic value, int index) {
    if (value is! String) {
      throw DomainValidationException(
        code: 'invalid_backup_format',
        field: 'medicines[$index].unit',
        message: 'Medicine unit must be a string.',
      );
    }
    try {
      return MeasurementUnit.fromName(value);
    } on ArgumentError {
      throw DomainValidationException(
        code: 'invalid_backup_format',
        field: 'medicines[$index].unit',
        message: 'Unknown unit: $value',
      );
    }
  }

  RecurrenceType _parseRecurrence(dynamic value, int index) {
    if (value is! String) {
      throw DomainValidationException(
        code: 'invalid_backup_format',
        field: 'medicines[$index].recurrenceType',
        message: 'Recurrence type must be a string.',
      );
    }
    try {
      return RecurrenceType.fromName(value);
    } on ArgumentError {
      throw DomainValidationException(
        code: 'invalid_backup_format',
        field: 'medicines[$index].recurrenceType',
        message: 'Unknown recurrenceType: $value',
      );
    }
  }

  Set<int>? _parseWeekdays(dynamic value, int index) {
    if (value == null) return null;
    if (value is! List) {
      throw DomainValidationException(
        code: 'invalid_backup_format',
        field: 'medicines[$index].weekdays',
        message: 'Weekdays must be an array of integers (1..7).',
      );
    }
    final result = <int>{};
    for (final item in value) {
      if (item is! int) {
        throw DomainValidationException(
          code: 'invalid_backup_format',
          field: 'medicines[$index].weekdays',
          message: 'Weekdays must contain integers only.',
        );
      }
      result.add(item);
    }
    return result;
  }

  DateTime? _parseDateTime(dynamic value, String field) {
    if (value == null) return null;
    if (value is! String) {
      throw DomainValidationException(
        code: 'invalid_backup_format',
        field: field,
        message: 'Date must be an ISO-8601 string.',
      );
    }
    final parsed = DateTime.tryParse(value);
    if (parsed == null) {
      throw DomainValidationException(
        code: 'invalid_backup_format',
        field: field,
        message: 'Invalid ISO-8601 date: $value',
      );
    }
    return parsed;
  }

  String? _parseRecipient(dynamic value, int index) {
    if (value == null) return null;
    if (value is! String) {
      throw DomainValidationException(
        code: 'invalid_backup_format',
        field: 'medicines[$index].recipient',
        message: 'Recipient must be a string.',
      );
    }
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  String _signature(String name, String? recipient, List<DoseSlotDraft> slots) {
    final normalizedName = name.trim().toLowerCase();
    final normalizedRecipient = (recipient ?? '').trim().toLowerCase();
    final sorted = List<DoseSlotDraft>.from(slots)
      ..sort((a, b) {
        final h = a.hour.compareTo(b.hour);
        if (h != 0) return h;
        final m = a.minute.compareTo(b.minute);
        if (m != 0) return m;
        return a.quantity.compareTo(b.quantity);
      });
    final slotKey = sorted.map((s) => '${s.hour}:${s.minute}:${s.quantity}').join('|');
    return '$normalizedName#$normalizedRecipient#$slotKey';
  }
}
