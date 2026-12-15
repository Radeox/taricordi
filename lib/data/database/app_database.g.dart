// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $MedicinesTable extends Medicines
    with TableInfo<$MedicinesTable, MedicineRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MedicinesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
    'icon',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pill'),
  );
  static const VerificationMeta _unitMeta = const VerificationMeta('unit');
  @override
  late final GeneratedColumn<String> unit = GeneratedColumn<String>(
    'unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _customUnitLabelMeta = const VerificationMeta(
    'customUnitLabel',
  );
  @override
  late final GeneratedColumn<String> customUnitLabel = GeneratedColumn<String>(
    'custom_unit_label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
    'notes',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _recipientMeta = const VerificationMeta(
    'recipient',
  );
  @override
  late final GeneratedColumn<String> recipient = GeneratedColumn<String>(
    'recipient',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _recurrenceTypeMeta = const VerificationMeta(
    'recurrenceType',
  );
  @override
  late final GeneratedColumn<String> recurrenceType = GeneratedColumn<String>(
    'recurrence_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _intervalDaysMeta = const VerificationMeta(
    'intervalDays',
  );
  @override
  late final GeneratedColumn<int> intervalDays = GeneratedColumn<int>(
    'interval_days',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _weekdaysMaskMeta = const VerificationMeta(
    'weekdaysMask',
  );
  @override
  late final GeneratedColumn<int> weekdaysMask = GeneratedColumn<int>(
    'weekdays_mask',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dayOfMonthMeta = const VerificationMeta(
    'dayOfMonth',
  );
  @override
  late final GeneratedColumn<int> dayOfMonth = GeneratedColumn<int>(
    'day_of_month',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _startAtMeta = const VerificationMeta(
    'startAt',
  );
  @override
  late final GeneratedColumn<int> startAt = GeneratedColumn<int>(
    'start_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endAtMeta = const VerificationMeta('endAt');
  @override
  late final GeneratedColumn<int> endAt = GeneratedColumn<int>(
    'end_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isPausedMeta = const VerificationMeta(
    'isPaused',
  );
  @override
  late final GeneratedColumn<bool> isPaused = GeneratedColumn<bool>(
    'is_paused',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_paused" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _trackStockMeta = const VerificationMeta(
    'trackStock',
  );
  @override
  late final GeneratedColumn<bool> trackStock = GeneratedColumn<bool>(
    'track_stock',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("track_stock" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _stockQuantityMeta = const VerificationMeta(
    'stockQuantity',
  );
  @override
  late final GeneratedColumn<double> stockQuantity = GeneratedColumn<double>(
    'stock_quantity',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lowStockThresholdMeta = const VerificationMeta(
    'lowStockThreshold',
  );
  @override
  late final GeneratedColumn<double> lowStockThreshold =
      GeneratedColumn<double>(
        'low_stock_threshold',
        aliasedName,
        true,
        type: DriftSqlType.double,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    icon,
    unit,
    customUnitLabel,
    notes,
    recipient,
    recurrenceType,
    intervalDays,
    weekdaysMask,
    dayOfMonth,
    startAt,
    endAt,
    isPaused,
    trackStock,
    stockQuantity,
    lowStockThreshold,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'medicines';
  @override
  VerificationContext validateIntegrity(
    Insertable<MedicineRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('icon')) {
      context.handle(
        _iconMeta,
        icon.isAcceptableOrUnknown(data['icon']!, _iconMeta),
      );
    }
    if (data.containsKey('unit')) {
      context.handle(
        _unitMeta,
        unit.isAcceptableOrUnknown(data['unit']!, _unitMeta),
      );
    } else if (isInserting) {
      context.missing(_unitMeta);
    }
    if (data.containsKey('custom_unit_label')) {
      context.handle(
        _customUnitLabelMeta,
        customUnitLabel.isAcceptableOrUnknown(
          data['custom_unit_label']!,
          _customUnitLabelMeta,
        ),
      );
    }
    if (data.containsKey('notes')) {
      context.handle(
        _notesMeta,
        notes.isAcceptableOrUnknown(data['notes']!, _notesMeta),
      );
    }
    if (data.containsKey('recipient')) {
      context.handle(
        _recipientMeta,
        recipient.isAcceptableOrUnknown(data['recipient']!, _recipientMeta),
      );
    }
    if (data.containsKey('recurrence_type')) {
      context.handle(
        _recurrenceTypeMeta,
        recurrenceType.isAcceptableOrUnknown(
          data['recurrence_type']!,
          _recurrenceTypeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_recurrenceTypeMeta);
    }
    if (data.containsKey('interval_days')) {
      context.handle(
        _intervalDaysMeta,
        intervalDays.isAcceptableOrUnknown(
          data['interval_days']!,
          _intervalDaysMeta,
        ),
      );
    }
    if (data.containsKey('weekdays_mask')) {
      context.handle(
        _weekdaysMaskMeta,
        weekdaysMask.isAcceptableOrUnknown(
          data['weekdays_mask']!,
          _weekdaysMaskMeta,
        ),
      );
    }
    if (data.containsKey('day_of_month')) {
      context.handle(
        _dayOfMonthMeta,
        dayOfMonth.isAcceptableOrUnknown(
          data['day_of_month']!,
          _dayOfMonthMeta,
        ),
      );
    }
    if (data.containsKey('start_at')) {
      context.handle(
        _startAtMeta,
        startAt.isAcceptableOrUnknown(data['start_at']!, _startAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startAtMeta);
    }
    if (data.containsKey('end_at')) {
      context.handle(
        _endAtMeta,
        endAt.isAcceptableOrUnknown(data['end_at']!, _endAtMeta),
      );
    }
    if (data.containsKey('is_paused')) {
      context.handle(
        _isPausedMeta,
        isPaused.isAcceptableOrUnknown(data['is_paused']!, _isPausedMeta),
      );
    }
    if (data.containsKey('track_stock')) {
      context.handle(
        _trackStockMeta,
        trackStock.isAcceptableOrUnknown(data['track_stock']!, _trackStockMeta),
      );
    }
    if (data.containsKey('stock_quantity')) {
      context.handle(
        _stockQuantityMeta,
        stockQuantity.isAcceptableOrUnknown(
          data['stock_quantity']!,
          _stockQuantityMeta,
        ),
      );
    }
    if (data.containsKey('low_stock_threshold')) {
      context.handle(
        _lowStockThresholdMeta,
        lowStockThreshold.isAcceptableOrUnknown(
          data['low_stock_threshold']!,
          _lowStockThresholdMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MedicineRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MedicineRow(
      id:
          attachedDatabase.typeMapping.read(
            DriftSqlType.int,
            data['${effectivePrefix}id'],
          )!,
      name:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}name'],
          )!,
      icon:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}icon'],
          )!,
      unit:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}unit'],
          )!,
      customUnitLabel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}custom_unit_label'],
      ),
      notes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}notes'],
      ),
      recipient: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recipient'],
      ),
      recurrenceType:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}recurrence_type'],
          )!,
      intervalDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}interval_days'],
      ),
      weekdaysMask: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}weekdays_mask'],
      ),
      dayOfMonth: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}day_of_month'],
      ),
      startAt:
          attachedDatabase.typeMapping.read(
            DriftSqlType.int,
            data['${effectivePrefix}start_at'],
          )!,
      endAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}end_at'],
      ),
      isPaused:
          attachedDatabase.typeMapping.read(
            DriftSqlType.bool,
            data['${effectivePrefix}is_paused'],
          )!,
      trackStock:
          attachedDatabase.typeMapping.read(
            DriftSqlType.bool,
            data['${effectivePrefix}track_stock'],
          )!,
      stockQuantity: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}stock_quantity'],
      ),
      lowStockThreshold: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}low_stock_threshold'],
      ),
      createdAt:
          attachedDatabase.typeMapping.read(
            DriftSqlType.int,
            data['${effectivePrefix}created_at'],
          )!,
      updatedAt:
          attachedDatabase.typeMapping.read(
            DriftSqlType.int,
            data['${effectivePrefix}updated_at'],
          )!,
    );
  }

  @override
  $MedicinesTable createAlias(String alias) {
    return $MedicinesTable(attachedDatabase, alias);
  }
}

class MedicineRow extends DataClass implements Insertable<MedicineRow> {
  final int id;
  final String name;
  final String icon;
  final String unit;
  final String? customUnitLabel;
  final String? notes;
  final String? recipient;
  final String recurrenceType;
  final int? intervalDays;
  final int? weekdaysMask;
  final int? dayOfMonth;
  final int startAt;
  final int? endAt;
  final bool isPaused;
  final bool trackStock;
  final double? stockQuantity;
  final double? lowStockThreshold;
  final int createdAt;
  final int updatedAt;
  const MedicineRow({
    required this.id,
    required this.name,
    required this.icon,
    required this.unit,
    this.customUnitLabel,
    this.notes,
    this.recipient,
    required this.recurrenceType,
    this.intervalDays,
    this.weekdaysMask,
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
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['icon'] = Variable<String>(icon);
    map['unit'] = Variable<String>(unit);
    if (!nullToAbsent || customUnitLabel != null) {
      map['custom_unit_label'] = Variable<String>(customUnitLabel);
    }
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    if (!nullToAbsent || recipient != null) {
      map['recipient'] = Variable<String>(recipient);
    }
    map['recurrence_type'] = Variable<String>(recurrenceType);
    if (!nullToAbsent || intervalDays != null) {
      map['interval_days'] = Variable<int>(intervalDays);
    }
    if (!nullToAbsent || weekdaysMask != null) {
      map['weekdays_mask'] = Variable<int>(weekdaysMask);
    }
    if (!nullToAbsent || dayOfMonth != null) {
      map['day_of_month'] = Variable<int>(dayOfMonth);
    }
    map['start_at'] = Variable<int>(startAt);
    if (!nullToAbsent || endAt != null) {
      map['end_at'] = Variable<int>(endAt);
    }
    map['is_paused'] = Variable<bool>(isPaused);
    map['track_stock'] = Variable<bool>(trackStock);
    if (!nullToAbsent || stockQuantity != null) {
      map['stock_quantity'] = Variable<double>(stockQuantity);
    }
    if (!nullToAbsent || lowStockThreshold != null) {
      map['low_stock_threshold'] = Variable<double>(lowStockThreshold);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  MedicinesCompanion toCompanion(bool nullToAbsent) {
    return MedicinesCompanion(
      id: Value(id),
      name: Value(name),
      icon: Value(icon),
      unit: Value(unit),
      customUnitLabel:
          customUnitLabel == null && nullToAbsent
              ? const Value.absent()
              : Value(customUnitLabel),
      notes:
          notes == null && nullToAbsent ? const Value.absent() : Value(notes),
      recipient:
          recipient == null && nullToAbsent
              ? const Value.absent()
              : Value(recipient),
      recurrenceType: Value(recurrenceType),
      intervalDays:
          intervalDays == null && nullToAbsent
              ? const Value.absent()
              : Value(intervalDays),
      weekdaysMask:
          weekdaysMask == null && nullToAbsent
              ? const Value.absent()
              : Value(weekdaysMask),
      dayOfMonth:
          dayOfMonth == null && nullToAbsent
              ? const Value.absent()
              : Value(dayOfMonth),
      startAt: Value(startAt),
      endAt:
          endAt == null && nullToAbsent ? const Value.absent() : Value(endAt),
      isPaused: Value(isPaused),
      trackStock: Value(trackStock),
      stockQuantity:
          stockQuantity == null && nullToAbsent
              ? const Value.absent()
              : Value(stockQuantity),
      lowStockThreshold:
          lowStockThreshold == null && nullToAbsent
              ? const Value.absent()
              : Value(lowStockThreshold),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory MedicineRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MedicineRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      icon: serializer.fromJson<String>(json['icon']),
      unit: serializer.fromJson<String>(json['unit']),
      customUnitLabel: serializer.fromJson<String?>(json['customUnitLabel']),
      notes: serializer.fromJson<String?>(json['notes']),
      recipient: serializer.fromJson<String?>(json['recipient']),
      recurrenceType: serializer.fromJson<String>(json['recurrenceType']),
      intervalDays: serializer.fromJson<int?>(json['intervalDays']),
      weekdaysMask: serializer.fromJson<int?>(json['weekdaysMask']),
      dayOfMonth: serializer.fromJson<int?>(json['dayOfMonth']),
      startAt: serializer.fromJson<int>(json['startAt']),
      endAt: serializer.fromJson<int?>(json['endAt']),
      isPaused: serializer.fromJson<bool>(json['isPaused']),
      trackStock: serializer.fromJson<bool>(json['trackStock']),
      stockQuantity: serializer.fromJson<double?>(json['stockQuantity']),
      lowStockThreshold: serializer.fromJson<double?>(
        json['lowStockThreshold'],
      ),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'icon': serializer.toJson<String>(icon),
      'unit': serializer.toJson<String>(unit),
      'customUnitLabel': serializer.toJson<String?>(customUnitLabel),
      'notes': serializer.toJson<String?>(notes),
      'recipient': serializer.toJson<String?>(recipient),
      'recurrenceType': serializer.toJson<String>(recurrenceType),
      'intervalDays': serializer.toJson<int?>(intervalDays),
      'weekdaysMask': serializer.toJson<int?>(weekdaysMask),
      'dayOfMonth': serializer.toJson<int?>(dayOfMonth),
      'startAt': serializer.toJson<int>(startAt),
      'endAt': serializer.toJson<int?>(endAt),
      'isPaused': serializer.toJson<bool>(isPaused),
      'trackStock': serializer.toJson<bool>(trackStock),
      'stockQuantity': serializer.toJson<double?>(stockQuantity),
      'lowStockThreshold': serializer.toJson<double?>(lowStockThreshold),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  MedicineRow copyWith({
    int? id,
    String? name,
    String? icon,
    String? unit,
    Value<String?> customUnitLabel = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    Value<String?> recipient = const Value.absent(),
    String? recurrenceType,
    Value<int?> intervalDays = const Value.absent(),
    Value<int?> weekdaysMask = const Value.absent(),
    Value<int?> dayOfMonth = const Value.absent(),
    int? startAt,
    Value<int?> endAt = const Value.absent(),
    bool? isPaused,
    bool? trackStock,
    Value<double?> stockQuantity = const Value.absent(),
    Value<double?> lowStockThreshold = const Value.absent(),
    int? createdAt,
    int? updatedAt,
  }) => MedicineRow(
    id: id ?? this.id,
    name: name ?? this.name,
    icon: icon ?? this.icon,
    unit: unit ?? this.unit,
    customUnitLabel:
        customUnitLabel.present ? customUnitLabel.value : this.customUnitLabel,
    notes: notes.present ? notes.value : this.notes,
    recipient: recipient.present ? recipient.value : this.recipient,
    recurrenceType: recurrenceType ?? this.recurrenceType,
    intervalDays: intervalDays.present ? intervalDays.value : this.intervalDays,
    weekdaysMask: weekdaysMask.present ? weekdaysMask.value : this.weekdaysMask,
    dayOfMonth: dayOfMonth.present ? dayOfMonth.value : this.dayOfMonth,
    startAt: startAt ?? this.startAt,
    endAt: endAt.present ? endAt.value : this.endAt,
    isPaused: isPaused ?? this.isPaused,
    trackStock: trackStock ?? this.trackStock,
    stockQuantity:
        stockQuantity.present ? stockQuantity.value : this.stockQuantity,
    lowStockThreshold:
        lowStockThreshold.present
            ? lowStockThreshold.value
            : this.lowStockThreshold,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  MedicineRow copyWithCompanion(MedicinesCompanion data) {
    return MedicineRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      icon: data.icon.present ? data.icon.value : this.icon,
      unit: data.unit.present ? data.unit.value : this.unit,
      customUnitLabel:
          data.customUnitLabel.present
              ? data.customUnitLabel.value
              : this.customUnitLabel,
      notes: data.notes.present ? data.notes.value : this.notes,
      recipient: data.recipient.present ? data.recipient.value : this.recipient,
      recurrenceType:
          data.recurrenceType.present
              ? data.recurrenceType.value
              : this.recurrenceType,
      intervalDays:
          data.intervalDays.present
              ? data.intervalDays.value
              : this.intervalDays,
      weekdaysMask:
          data.weekdaysMask.present
              ? data.weekdaysMask.value
              : this.weekdaysMask,
      dayOfMonth:
          data.dayOfMonth.present ? data.dayOfMonth.value : this.dayOfMonth,
      startAt: data.startAt.present ? data.startAt.value : this.startAt,
      endAt: data.endAt.present ? data.endAt.value : this.endAt,
      isPaused: data.isPaused.present ? data.isPaused.value : this.isPaused,
      trackStock:
          data.trackStock.present ? data.trackStock.value : this.trackStock,
      stockQuantity:
          data.stockQuantity.present
              ? data.stockQuantity.value
              : this.stockQuantity,
      lowStockThreshold:
          data.lowStockThreshold.present
              ? data.lowStockThreshold.value
              : this.lowStockThreshold,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MedicineRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('unit: $unit, ')
          ..write('customUnitLabel: $customUnitLabel, ')
          ..write('notes: $notes, ')
          ..write('recipient: $recipient, ')
          ..write('recurrenceType: $recurrenceType, ')
          ..write('intervalDays: $intervalDays, ')
          ..write('weekdaysMask: $weekdaysMask, ')
          ..write('dayOfMonth: $dayOfMonth, ')
          ..write('startAt: $startAt, ')
          ..write('endAt: $endAt, ')
          ..write('isPaused: $isPaused, ')
          ..write('trackStock: $trackStock, ')
          ..write('stockQuantity: $stockQuantity, ')
          ..write('lowStockThreshold: $lowStockThreshold, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    icon,
    unit,
    customUnitLabel,
    notes,
    recipient,
    recurrenceType,
    intervalDays,
    weekdaysMask,
    dayOfMonth,
    startAt,
    endAt,
    isPaused,
    trackStock,
    stockQuantity,
    lowStockThreshold,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MedicineRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.icon == this.icon &&
          other.unit == this.unit &&
          other.customUnitLabel == this.customUnitLabel &&
          other.notes == this.notes &&
          other.recipient == this.recipient &&
          other.recurrenceType == this.recurrenceType &&
          other.intervalDays == this.intervalDays &&
          other.weekdaysMask == this.weekdaysMask &&
          other.dayOfMonth == this.dayOfMonth &&
          other.startAt == this.startAt &&
          other.endAt == this.endAt &&
          other.isPaused == this.isPaused &&
          other.trackStock == this.trackStock &&
          other.stockQuantity == this.stockQuantity &&
          other.lowStockThreshold == this.lowStockThreshold &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class MedicinesCompanion extends UpdateCompanion<MedicineRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> icon;
  final Value<String> unit;
  final Value<String?> customUnitLabel;
  final Value<String?> notes;
  final Value<String?> recipient;
  final Value<String> recurrenceType;
  final Value<int?> intervalDays;
  final Value<int?> weekdaysMask;
  final Value<int?> dayOfMonth;
  final Value<int> startAt;
  final Value<int?> endAt;
  final Value<bool> isPaused;
  final Value<bool> trackStock;
  final Value<double?> stockQuantity;
  final Value<double?> lowStockThreshold;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  const MedicinesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.icon = const Value.absent(),
    this.unit = const Value.absent(),
    this.customUnitLabel = const Value.absent(),
    this.notes = const Value.absent(),
    this.recipient = const Value.absent(),
    this.recurrenceType = const Value.absent(),
    this.intervalDays = const Value.absent(),
    this.weekdaysMask = const Value.absent(),
    this.dayOfMonth = const Value.absent(),
    this.startAt = const Value.absent(),
    this.endAt = const Value.absent(),
    this.isPaused = const Value.absent(),
    this.trackStock = const Value.absent(),
    this.stockQuantity = const Value.absent(),
    this.lowStockThreshold = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  MedicinesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.icon = const Value.absent(),
    required String unit,
    this.customUnitLabel = const Value.absent(),
    this.notes = const Value.absent(),
    this.recipient = const Value.absent(),
    required String recurrenceType,
    this.intervalDays = const Value.absent(),
    this.weekdaysMask = const Value.absent(),
    this.dayOfMonth = const Value.absent(),
    required int startAt,
    this.endAt = const Value.absent(),
    this.isPaused = const Value.absent(),
    this.trackStock = const Value.absent(),
    this.stockQuantity = const Value.absent(),
    this.lowStockThreshold = const Value.absent(),
    required int createdAt,
    required int updatedAt,
  }) : name = Value(name),
       unit = Value(unit),
       recurrenceType = Value(recurrenceType),
       startAt = Value(startAt),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<MedicineRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? icon,
    Expression<String>? unit,
    Expression<String>? customUnitLabel,
    Expression<String>? notes,
    Expression<String>? recipient,
    Expression<String>? recurrenceType,
    Expression<int>? intervalDays,
    Expression<int>? weekdaysMask,
    Expression<int>? dayOfMonth,
    Expression<int>? startAt,
    Expression<int>? endAt,
    Expression<bool>? isPaused,
    Expression<bool>? trackStock,
    Expression<double>? stockQuantity,
    Expression<double>? lowStockThreshold,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (icon != null) 'icon': icon,
      if (unit != null) 'unit': unit,
      if (customUnitLabel != null) 'custom_unit_label': customUnitLabel,
      if (notes != null) 'notes': notes,
      if (recipient != null) 'recipient': recipient,
      if (recurrenceType != null) 'recurrence_type': recurrenceType,
      if (intervalDays != null) 'interval_days': intervalDays,
      if (weekdaysMask != null) 'weekdays_mask': weekdaysMask,
      if (dayOfMonth != null) 'day_of_month': dayOfMonth,
      if (startAt != null) 'start_at': startAt,
      if (endAt != null) 'end_at': endAt,
      if (isPaused != null) 'is_paused': isPaused,
      if (trackStock != null) 'track_stock': trackStock,
      if (stockQuantity != null) 'stock_quantity': stockQuantity,
      if (lowStockThreshold != null) 'low_stock_threshold': lowStockThreshold,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  MedicinesCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? icon,
    Value<String>? unit,
    Value<String?>? customUnitLabel,
    Value<String?>? notes,
    Value<String?>? recipient,
    Value<String>? recurrenceType,
    Value<int?>? intervalDays,
    Value<int?>? weekdaysMask,
    Value<int?>? dayOfMonth,
    Value<int>? startAt,
    Value<int?>? endAt,
    Value<bool>? isPaused,
    Value<bool>? trackStock,
    Value<double?>? stockQuantity,
    Value<double?>? lowStockThreshold,
    Value<int>? createdAt,
    Value<int>? updatedAt,
  }) {
    return MedicinesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      unit: unit ?? this.unit,
      customUnitLabel: customUnitLabel ?? this.customUnitLabel,
      notes: notes ?? this.notes,
      recipient: recipient ?? this.recipient,
      recurrenceType: recurrenceType ?? this.recurrenceType,
      intervalDays: intervalDays ?? this.intervalDays,
      weekdaysMask: weekdaysMask ?? this.weekdaysMask,
      dayOfMonth: dayOfMonth ?? this.dayOfMonth,
      startAt: startAt ?? this.startAt,
      endAt: endAt ?? this.endAt,
      isPaused: isPaused ?? this.isPaused,
      trackStock: trackStock ?? this.trackStock,
      stockQuantity: stockQuantity ?? this.stockQuantity,
      lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>(unit.value);
    }
    if (customUnitLabel.present) {
      map['custom_unit_label'] = Variable<String>(customUnitLabel.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (recipient.present) {
      map['recipient'] = Variable<String>(recipient.value);
    }
    if (recurrenceType.present) {
      map['recurrence_type'] = Variable<String>(recurrenceType.value);
    }
    if (intervalDays.present) {
      map['interval_days'] = Variable<int>(intervalDays.value);
    }
    if (weekdaysMask.present) {
      map['weekdays_mask'] = Variable<int>(weekdaysMask.value);
    }
    if (dayOfMonth.present) {
      map['day_of_month'] = Variable<int>(dayOfMonth.value);
    }
    if (startAt.present) {
      map['start_at'] = Variable<int>(startAt.value);
    }
    if (endAt.present) {
      map['end_at'] = Variable<int>(endAt.value);
    }
    if (isPaused.present) {
      map['is_paused'] = Variable<bool>(isPaused.value);
    }
    if (trackStock.present) {
      map['track_stock'] = Variable<bool>(trackStock.value);
    }
    if (stockQuantity.present) {
      map['stock_quantity'] = Variable<double>(stockQuantity.value);
    }
    if (lowStockThreshold.present) {
      map['low_stock_threshold'] = Variable<double>(lowStockThreshold.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MedicinesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('unit: $unit, ')
          ..write('customUnitLabel: $customUnitLabel, ')
          ..write('notes: $notes, ')
          ..write('recipient: $recipient, ')
          ..write('recurrenceType: $recurrenceType, ')
          ..write('intervalDays: $intervalDays, ')
          ..write('weekdaysMask: $weekdaysMask, ')
          ..write('dayOfMonth: $dayOfMonth, ')
          ..write('startAt: $startAt, ')
          ..write('endAt: $endAt, ')
          ..write('isPaused: $isPaused, ')
          ..write('trackStock: $trackStock, ')
          ..write('stockQuantity: $stockQuantity, ')
          ..write('lowStockThreshold: $lowStockThreshold, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $DoseScheduleSlotsTable extends DoseScheduleSlots
    with TableInfo<$DoseScheduleSlotsTable, DoseScheduleSlotRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DoseScheduleSlotsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _medicineIdMeta = const VerificationMeta(
    'medicineId',
  );
  @override
  late final GeneratedColumn<int> medicineId = GeneratedColumn<int>(
    'medicine_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES medicines (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _hourMeta = const VerificationMeta('hour');
  @override
  late final GeneratedColumn<int> hour = GeneratedColumn<int>(
    'hour',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _minuteMeta = const VerificationMeta('minute');
  @override
  late final GeneratedColumn<int> minute = GeneratedColumn<int>(
    'minute',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _quantityMeta = const VerificationMeta(
    'quantity',
  );
  @override
  late final GeneratedColumn<double> quantity = GeneratedColumn<double>(
    'quantity',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    medicineId,
    hour,
    minute,
    quantity,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'dose_schedule_slots';
  @override
  VerificationContext validateIntegrity(
    Insertable<DoseScheduleSlotRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('medicine_id')) {
      context.handle(
        _medicineIdMeta,
        medicineId.isAcceptableOrUnknown(data['medicine_id']!, _medicineIdMeta),
      );
    } else if (isInserting) {
      context.missing(_medicineIdMeta);
    }
    if (data.containsKey('hour')) {
      context.handle(
        _hourMeta,
        hour.isAcceptableOrUnknown(data['hour']!, _hourMeta),
      );
    } else if (isInserting) {
      context.missing(_hourMeta);
    }
    if (data.containsKey('minute')) {
      context.handle(
        _minuteMeta,
        minute.isAcceptableOrUnknown(data['minute']!, _minuteMeta),
      );
    } else if (isInserting) {
      context.missing(_minuteMeta);
    }
    if (data.containsKey('quantity')) {
      context.handle(
        _quantityMeta,
        quantity.isAcceptableOrUnknown(data['quantity']!, _quantityMeta),
      );
    } else if (isInserting) {
      context.missing(_quantityMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {medicineId, hour, minute},
  ];
  @override
  DoseScheduleSlotRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DoseScheduleSlotRow(
      id:
          attachedDatabase.typeMapping.read(
            DriftSqlType.int,
            data['${effectivePrefix}id'],
          )!,
      medicineId:
          attachedDatabase.typeMapping.read(
            DriftSqlType.int,
            data['${effectivePrefix}medicine_id'],
          )!,
      hour:
          attachedDatabase.typeMapping.read(
            DriftSqlType.int,
            data['${effectivePrefix}hour'],
          )!,
      minute:
          attachedDatabase.typeMapping.read(
            DriftSqlType.int,
            data['${effectivePrefix}minute'],
          )!,
      quantity:
          attachedDatabase.typeMapping.read(
            DriftSqlType.double,
            data['${effectivePrefix}quantity'],
          )!,
    );
  }

  @override
  $DoseScheduleSlotsTable createAlias(String alias) {
    return $DoseScheduleSlotsTable(attachedDatabase, alias);
  }
}

class DoseScheduleSlotRow extends DataClass
    implements Insertable<DoseScheduleSlotRow> {
  final int id;
  final int medicineId;
  final int hour;
  final int minute;
  final double quantity;
  const DoseScheduleSlotRow({
    required this.id,
    required this.medicineId,
    required this.hour,
    required this.minute,
    required this.quantity,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['medicine_id'] = Variable<int>(medicineId);
    map['hour'] = Variable<int>(hour);
    map['minute'] = Variable<int>(minute);
    map['quantity'] = Variable<double>(quantity);
    return map;
  }

  DoseScheduleSlotsCompanion toCompanion(bool nullToAbsent) {
    return DoseScheduleSlotsCompanion(
      id: Value(id),
      medicineId: Value(medicineId),
      hour: Value(hour),
      minute: Value(minute),
      quantity: Value(quantity),
    );
  }

  factory DoseScheduleSlotRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DoseScheduleSlotRow(
      id: serializer.fromJson<int>(json['id']),
      medicineId: serializer.fromJson<int>(json['medicineId']),
      hour: serializer.fromJson<int>(json['hour']),
      minute: serializer.fromJson<int>(json['minute']),
      quantity: serializer.fromJson<double>(json['quantity']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'medicineId': serializer.toJson<int>(medicineId),
      'hour': serializer.toJson<int>(hour),
      'minute': serializer.toJson<int>(minute),
      'quantity': serializer.toJson<double>(quantity),
    };
  }

  DoseScheduleSlotRow copyWith({
    int? id,
    int? medicineId,
    int? hour,
    int? minute,
    double? quantity,
  }) => DoseScheduleSlotRow(
    id: id ?? this.id,
    medicineId: medicineId ?? this.medicineId,
    hour: hour ?? this.hour,
    minute: minute ?? this.minute,
    quantity: quantity ?? this.quantity,
  );
  DoseScheduleSlotRow copyWithCompanion(DoseScheduleSlotsCompanion data) {
    return DoseScheduleSlotRow(
      id: data.id.present ? data.id.value : this.id,
      medicineId:
          data.medicineId.present ? data.medicineId.value : this.medicineId,
      hour: data.hour.present ? data.hour.value : this.hour,
      minute: data.minute.present ? data.minute.value : this.minute,
      quantity: data.quantity.present ? data.quantity.value : this.quantity,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DoseScheduleSlotRow(')
          ..write('id: $id, ')
          ..write('medicineId: $medicineId, ')
          ..write('hour: $hour, ')
          ..write('minute: $minute, ')
          ..write('quantity: $quantity')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, medicineId, hour, minute, quantity);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DoseScheduleSlotRow &&
          other.id == this.id &&
          other.medicineId == this.medicineId &&
          other.hour == this.hour &&
          other.minute == this.minute &&
          other.quantity == this.quantity);
}

class DoseScheduleSlotsCompanion extends UpdateCompanion<DoseScheduleSlotRow> {
  final Value<int> id;
  final Value<int> medicineId;
  final Value<int> hour;
  final Value<int> minute;
  final Value<double> quantity;
  const DoseScheduleSlotsCompanion({
    this.id = const Value.absent(),
    this.medicineId = const Value.absent(),
    this.hour = const Value.absent(),
    this.minute = const Value.absent(),
    this.quantity = const Value.absent(),
  });
  DoseScheduleSlotsCompanion.insert({
    this.id = const Value.absent(),
    required int medicineId,
    required int hour,
    required int minute,
    required double quantity,
  }) : medicineId = Value(medicineId),
       hour = Value(hour),
       minute = Value(minute),
       quantity = Value(quantity);
  static Insertable<DoseScheduleSlotRow> custom({
    Expression<int>? id,
    Expression<int>? medicineId,
    Expression<int>? hour,
    Expression<int>? minute,
    Expression<double>? quantity,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (medicineId != null) 'medicine_id': medicineId,
      if (hour != null) 'hour': hour,
      if (minute != null) 'minute': minute,
      if (quantity != null) 'quantity': quantity,
    });
  }

  DoseScheduleSlotsCompanion copyWith({
    Value<int>? id,
    Value<int>? medicineId,
    Value<int>? hour,
    Value<int>? minute,
    Value<double>? quantity,
  }) {
    return DoseScheduleSlotsCompanion(
      id: id ?? this.id,
      medicineId: medicineId ?? this.medicineId,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      quantity: quantity ?? this.quantity,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (medicineId.present) {
      map['medicine_id'] = Variable<int>(medicineId.value);
    }
    if (hour.present) {
      map['hour'] = Variable<int>(hour.value);
    }
    if (minute.present) {
      map['minute'] = Variable<int>(minute.value);
    }
    if (quantity.present) {
      map['quantity'] = Variable<double>(quantity.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DoseScheduleSlotsCompanion(')
          ..write('id: $id, ')
          ..write('medicineId: $medicineId, ')
          ..write('hour: $hour, ')
          ..write('minute: $minute, ')
          ..write('quantity: $quantity')
          ..write(')'))
        .toString();
  }
}

class $DoseLogsTable extends DoseLogs
    with TableInfo<$DoseLogsTable, DoseLogRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DoseLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _medicineIdMeta = const VerificationMeta(
    'medicineId',
  );
  @override
  late final GeneratedColumn<int> medicineId = GeneratedColumn<int>(
    'medicine_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES medicines (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _slotIdMeta = const VerificationMeta('slotId');
  @override
  late final GeneratedColumn<int> slotId = GeneratedColumn<int>(
    'slot_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES dose_schedule_slots (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _scheduledAtMeta = const VerificationMeta(
    'scheduledAt',
  );
  @override
  late final GeneratedColumn<int> scheduledAt = GeneratedColumn<int>(
    'scheduled_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _quantityTakenMeta = const VerificationMeta(
    'quantityTaken',
  );
  @override
  late final GeneratedColumn<double> quantityTaken = GeneratedColumn<double>(
    'quantity_taken',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actedAtMeta = const VerificationMeta(
    'actedAt',
  );
  @override
  late final GeneratedColumn<int> actedAt = GeneratedColumn<int>(
    'acted_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _delayedUntilMeta = const VerificationMeta(
    'delayedUntil',
  );
  @override
  late final GeneratedColumn<int> delayedUntil = GeneratedColumn<int>(
    'delayed_until',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    medicineId,
    slotId,
    scheduledAt,
    status,
    quantityTaken,
    actedAt,
    delayedUntil,
    note,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'dose_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<DoseLogRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('medicine_id')) {
      context.handle(
        _medicineIdMeta,
        medicineId.isAcceptableOrUnknown(data['medicine_id']!, _medicineIdMeta),
      );
    } else if (isInserting) {
      context.missing(_medicineIdMeta);
    }
    if (data.containsKey('slot_id')) {
      context.handle(
        _slotIdMeta,
        slotId.isAcceptableOrUnknown(data['slot_id']!, _slotIdMeta),
      );
    }
    if (data.containsKey('scheduled_at')) {
      context.handle(
        _scheduledAtMeta,
        scheduledAt.isAcceptableOrUnknown(
          data['scheduled_at']!,
          _scheduledAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_scheduledAtMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('quantity_taken')) {
      context.handle(
        _quantityTakenMeta,
        quantityTaken.isAcceptableOrUnknown(
          data['quantity_taken']!,
          _quantityTakenMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_quantityTakenMeta);
    }
    if (data.containsKey('acted_at')) {
      context.handle(
        _actedAtMeta,
        actedAt.isAcceptableOrUnknown(data['acted_at']!, _actedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_actedAtMeta);
    }
    if (data.containsKey('delayed_until')) {
      context.handle(
        _delayedUntilMeta,
        delayedUntil.isAcceptableOrUnknown(
          data['delayed_until']!,
          _delayedUntilMeta,
        ),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {medicineId, scheduledAt},
  ];
  @override
  DoseLogRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DoseLogRow(
      id:
          attachedDatabase.typeMapping.read(
            DriftSqlType.int,
            data['${effectivePrefix}id'],
          )!,
      medicineId:
          attachedDatabase.typeMapping.read(
            DriftSqlType.int,
            data['${effectivePrefix}medicine_id'],
          )!,
      slotId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}slot_id'],
      ),
      scheduledAt:
          attachedDatabase.typeMapping.read(
            DriftSqlType.int,
            data['${effectivePrefix}scheduled_at'],
          )!,
      status:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}status'],
          )!,
      quantityTaken:
          attachedDatabase.typeMapping.read(
            DriftSqlType.double,
            data['${effectivePrefix}quantity_taken'],
          )!,
      actedAt:
          attachedDatabase.typeMapping.read(
            DriftSqlType.int,
            data['${effectivePrefix}acted_at'],
          )!,
      delayedUntil: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}delayed_until'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
    );
  }

  @override
  $DoseLogsTable createAlias(String alias) {
    return $DoseLogsTable(attachedDatabase, alias);
  }
}

class DoseLogRow extends DataClass implements Insertable<DoseLogRow> {
  final int id;
  final int medicineId;
  final int? slotId;
  final int scheduledAt;
  final String status;
  final double quantityTaken;
  final int actedAt;
  final int? delayedUntil;
  final String? note;
  const DoseLogRow({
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
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['medicine_id'] = Variable<int>(medicineId);
    if (!nullToAbsent || slotId != null) {
      map['slot_id'] = Variable<int>(slotId);
    }
    map['scheduled_at'] = Variable<int>(scheduledAt);
    map['status'] = Variable<String>(status);
    map['quantity_taken'] = Variable<double>(quantityTaken);
    map['acted_at'] = Variable<int>(actedAt);
    if (!nullToAbsent || delayedUntil != null) {
      map['delayed_until'] = Variable<int>(delayedUntil);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    return map;
  }

  DoseLogsCompanion toCompanion(bool nullToAbsent) {
    return DoseLogsCompanion(
      id: Value(id),
      medicineId: Value(medicineId),
      slotId:
          slotId == null && nullToAbsent ? const Value.absent() : Value(slotId),
      scheduledAt: Value(scheduledAt),
      status: Value(status),
      quantityTaken: Value(quantityTaken),
      actedAt: Value(actedAt),
      delayedUntil:
          delayedUntil == null && nullToAbsent
              ? const Value.absent()
              : Value(delayedUntil),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
    );
  }

  factory DoseLogRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DoseLogRow(
      id: serializer.fromJson<int>(json['id']),
      medicineId: serializer.fromJson<int>(json['medicineId']),
      slotId: serializer.fromJson<int?>(json['slotId']),
      scheduledAt: serializer.fromJson<int>(json['scheduledAt']),
      status: serializer.fromJson<String>(json['status']),
      quantityTaken: serializer.fromJson<double>(json['quantityTaken']),
      actedAt: serializer.fromJson<int>(json['actedAt']),
      delayedUntil: serializer.fromJson<int?>(json['delayedUntil']),
      note: serializer.fromJson<String?>(json['note']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'medicineId': serializer.toJson<int>(medicineId),
      'slotId': serializer.toJson<int?>(slotId),
      'scheduledAt': serializer.toJson<int>(scheduledAt),
      'status': serializer.toJson<String>(status),
      'quantityTaken': serializer.toJson<double>(quantityTaken),
      'actedAt': serializer.toJson<int>(actedAt),
      'delayedUntil': serializer.toJson<int?>(delayedUntil),
      'note': serializer.toJson<String?>(note),
    };
  }

  DoseLogRow copyWith({
    int? id,
    int? medicineId,
    Value<int?> slotId = const Value.absent(),
    int? scheduledAt,
    String? status,
    double? quantityTaken,
    int? actedAt,
    Value<int?> delayedUntil = const Value.absent(),
    Value<String?> note = const Value.absent(),
  }) => DoseLogRow(
    id: id ?? this.id,
    medicineId: medicineId ?? this.medicineId,
    slotId: slotId.present ? slotId.value : this.slotId,
    scheduledAt: scheduledAt ?? this.scheduledAt,
    status: status ?? this.status,
    quantityTaken: quantityTaken ?? this.quantityTaken,
    actedAt: actedAt ?? this.actedAt,
    delayedUntil: delayedUntil.present ? delayedUntil.value : this.delayedUntil,
    note: note.present ? note.value : this.note,
  );
  DoseLogRow copyWithCompanion(DoseLogsCompanion data) {
    return DoseLogRow(
      id: data.id.present ? data.id.value : this.id,
      medicineId:
          data.medicineId.present ? data.medicineId.value : this.medicineId,
      slotId: data.slotId.present ? data.slotId.value : this.slotId,
      scheduledAt:
          data.scheduledAt.present ? data.scheduledAt.value : this.scheduledAt,
      status: data.status.present ? data.status.value : this.status,
      quantityTaken:
          data.quantityTaken.present
              ? data.quantityTaken.value
              : this.quantityTaken,
      actedAt: data.actedAt.present ? data.actedAt.value : this.actedAt,
      delayedUntil:
          data.delayedUntil.present
              ? data.delayedUntil.value
              : this.delayedUntil,
      note: data.note.present ? data.note.value : this.note,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DoseLogRow(')
          ..write('id: $id, ')
          ..write('medicineId: $medicineId, ')
          ..write('slotId: $slotId, ')
          ..write('scheduledAt: $scheduledAt, ')
          ..write('status: $status, ')
          ..write('quantityTaken: $quantityTaken, ')
          ..write('actedAt: $actedAt, ')
          ..write('delayedUntil: $delayedUntil, ')
          ..write('note: $note')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    medicineId,
    slotId,
    scheduledAt,
    status,
    quantityTaken,
    actedAt,
    delayedUntil,
    note,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DoseLogRow &&
          other.id == this.id &&
          other.medicineId == this.medicineId &&
          other.slotId == this.slotId &&
          other.scheduledAt == this.scheduledAt &&
          other.status == this.status &&
          other.quantityTaken == this.quantityTaken &&
          other.actedAt == this.actedAt &&
          other.delayedUntil == this.delayedUntil &&
          other.note == this.note);
}

class DoseLogsCompanion extends UpdateCompanion<DoseLogRow> {
  final Value<int> id;
  final Value<int> medicineId;
  final Value<int?> slotId;
  final Value<int> scheduledAt;
  final Value<String> status;
  final Value<double> quantityTaken;
  final Value<int> actedAt;
  final Value<int?> delayedUntil;
  final Value<String?> note;
  const DoseLogsCompanion({
    this.id = const Value.absent(),
    this.medicineId = const Value.absent(),
    this.slotId = const Value.absent(),
    this.scheduledAt = const Value.absent(),
    this.status = const Value.absent(),
    this.quantityTaken = const Value.absent(),
    this.actedAt = const Value.absent(),
    this.delayedUntil = const Value.absent(),
    this.note = const Value.absent(),
  });
  DoseLogsCompanion.insert({
    this.id = const Value.absent(),
    required int medicineId,
    this.slotId = const Value.absent(),
    required int scheduledAt,
    required String status,
    required double quantityTaken,
    required int actedAt,
    this.delayedUntil = const Value.absent(),
    this.note = const Value.absent(),
  }) : medicineId = Value(medicineId),
       scheduledAt = Value(scheduledAt),
       status = Value(status),
       quantityTaken = Value(quantityTaken),
       actedAt = Value(actedAt);
  static Insertable<DoseLogRow> custom({
    Expression<int>? id,
    Expression<int>? medicineId,
    Expression<int>? slotId,
    Expression<int>? scheduledAt,
    Expression<String>? status,
    Expression<double>? quantityTaken,
    Expression<int>? actedAt,
    Expression<int>? delayedUntil,
    Expression<String>? note,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (medicineId != null) 'medicine_id': medicineId,
      if (slotId != null) 'slot_id': slotId,
      if (scheduledAt != null) 'scheduled_at': scheduledAt,
      if (status != null) 'status': status,
      if (quantityTaken != null) 'quantity_taken': quantityTaken,
      if (actedAt != null) 'acted_at': actedAt,
      if (delayedUntil != null) 'delayed_until': delayedUntil,
      if (note != null) 'note': note,
    });
  }

  DoseLogsCompanion copyWith({
    Value<int>? id,
    Value<int>? medicineId,
    Value<int?>? slotId,
    Value<int>? scheduledAt,
    Value<String>? status,
    Value<double>? quantityTaken,
    Value<int>? actedAt,
    Value<int?>? delayedUntil,
    Value<String?>? note,
  }) {
    return DoseLogsCompanion(
      id: id ?? this.id,
      medicineId: medicineId ?? this.medicineId,
      slotId: slotId ?? this.slotId,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      status: status ?? this.status,
      quantityTaken: quantityTaken ?? this.quantityTaken,
      actedAt: actedAt ?? this.actedAt,
      delayedUntil: delayedUntil ?? this.delayedUntil,
      note: note ?? this.note,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (medicineId.present) {
      map['medicine_id'] = Variable<int>(medicineId.value);
    }
    if (slotId.present) {
      map['slot_id'] = Variable<int>(slotId.value);
    }
    if (scheduledAt.present) {
      map['scheduled_at'] = Variable<int>(scheduledAt.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (quantityTaken.present) {
      map['quantity_taken'] = Variable<double>(quantityTaken.value);
    }
    if (actedAt.present) {
      map['acted_at'] = Variable<int>(actedAt.value);
    }
    if (delayedUntil.present) {
      map['delayed_until'] = Variable<int>(delayedUntil.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DoseLogsCompanion(')
          ..write('id: $id, ')
          ..write('medicineId: $medicineId, ')
          ..write('slotId: $slotId, ')
          ..write('scheduledAt: $scheduledAt, ')
          ..write('status: $status, ')
          ..write('quantityTaken: $quantityTaken, ')
          ..write('actedAt: $actedAt, ')
          ..write('delayedUntil: $delayedUntil, ')
          ..write('note: $note')
          ..write(')'))
        .toString();
  }
}

class $AppSettingsTableTable extends AppSettingsTable
    with TableInfo<$AppSettingsTableTable, AppSettingsRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppSettingsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reminderModeMeta = const VerificationMeta(
    'reminderMode',
  );
  @override
  late final GeneratedColumn<String> reminderMode = GeneratedColumn<String>(
    'reminder_mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('lockscreenPopup'),
  );
  static const VerificationMeta _defaultDelayMinutesMeta =
      const VerificationMeta('defaultDelayMinutes');
  @override
  late final GeneratedColumn<int> defaultDelayMinutes = GeneratedColumn<int>(
    'default_delay_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(30),
  );
  static const VerificationMeta _reRemindIntervalMinutesMeta =
      const VerificationMeta('reRemindIntervalMinutes');
  @override
  late final GeneratedColumn<int> reRemindIntervalMinutes =
      GeneratedColumn<int>(
        're_remind_interval_minutes',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
        defaultValue: const Constant(15),
      );
  static const VerificationMeta _themePreferenceMeta = const VerificationMeta(
    'themePreference',
  );
  @override
  late final GeneratedColumn<String> themePreference = GeneratedColumn<String>(
    'theme_preference',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('system'),
  );
  static const VerificationMeta _localePreferenceMeta = const VerificationMeta(
    'localePreference',
  );
  @override
  late final GeneratedColumn<String> localePreference = GeneratedColumn<String>(
    'locale_preference',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('system'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    reminderMode,
    defaultDelayMinutes,
    reRemindIntervalMinutes,
    themePreference,
    localePreference,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppSettingsRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('reminder_mode')) {
      context.handle(
        _reminderModeMeta,
        reminderMode.isAcceptableOrUnknown(
          data['reminder_mode']!,
          _reminderModeMeta,
        ),
      );
    }
    if (data.containsKey('default_delay_minutes')) {
      context.handle(
        _defaultDelayMinutesMeta,
        defaultDelayMinutes.isAcceptableOrUnknown(
          data['default_delay_minutes']!,
          _defaultDelayMinutesMeta,
        ),
      );
    }
    if (data.containsKey('re_remind_interval_minutes')) {
      context.handle(
        _reRemindIntervalMinutesMeta,
        reRemindIntervalMinutes.isAcceptableOrUnknown(
          data['re_remind_interval_minutes']!,
          _reRemindIntervalMinutesMeta,
        ),
      );
    }
    if (data.containsKey('theme_preference')) {
      context.handle(
        _themePreferenceMeta,
        themePreference.isAcceptableOrUnknown(
          data['theme_preference']!,
          _themePreferenceMeta,
        ),
      );
    }
    if (data.containsKey('locale_preference')) {
      context.handle(
        _localePreferenceMeta,
        localePreference.isAcceptableOrUnknown(
          data['locale_preference']!,
          _localePreferenceMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AppSettingsRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppSettingsRow(
      id:
          attachedDatabase.typeMapping.read(
            DriftSqlType.int,
            data['${effectivePrefix}id'],
          )!,
      reminderMode:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}reminder_mode'],
          )!,
      defaultDelayMinutes:
          attachedDatabase.typeMapping.read(
            DriftSqlType.int,
            data['${effectivePrefix}default_delay_minutes'],
          )!,
      reRemindIntervalMinutes:
          attachedDatabase.typeMapping.read(
            DriftSqlType.int,
            data['${effectivePrefix}re_remind_interval_minutes'],
          )!,
      themePreference:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}theme_preference'],
          )!,
      localePreference:
          attachedDatabase.typeMapping.read(
            DriftSqlType.string,
            data['${effectivePrefix}locale_preference'],
          )!,
    );
  }

  @override
  $AppSettingsTableTable createAlias(String alias) {
    return $AppSettingsTableTable(attachedDatabase, alias);
  }
}

class AppSettingsRow extends DataClass implements Insertable<AppSettingsRow> {
  final int id;
  final String reminderMode;
  final int defaultDelayMinutes;
  final int reRemindIntervalMinutes;
  final String themePreference;
  final String localePreference;
  const AppSettingsRow({
    required this.id,
    required this.reminderMode,
    required this.defaultDelayMinutes,
    required this.reRemindIntervalMinutes,
    required this.themePreference,
    required this.localePreference,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['reminder_mode'] = Variable<String>(reminderMode);
    map['default_delay_minutes'] = Variable<int>(defaultDelayMinutes);
    map['re_remind_interval_minutes'] = Variable<int>(reRemindIntervalMinutes);
    map['theme_preference'] = Variable<String>(themePreference);
    map['locale_preference'] = Variable<String>(localePreference);
    return map;
  }

  AppSettingsTableCompanion toCompanion(bool nullToAbsent) {
    return AppSettingsTableCompanion(
      id: Value(id),
      reminderMode: Value(reminderMode),
      defaultDelayMinutes: Value(defaultDelayMinutes),
      reRemindIntervalMinutes: Value(reRemindIntervalMinutes),
      themePreference: Value(themePreference),
      localePreference: Value(localePreference),
    );
  }

  factory AppSettingsRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppSettingsRow(
      id: serializer.fromJson<int>(json['id']),
      reminderMode: serializer.fromJson<String>(json['reminderMode']),
      defaultDelayMinutes: serializer.fromJson<int>(
        json['defaultDelayMinutes'],
      ),
      reRemindIntervalMinutes: serializer.fromJson<int>(
        json['reRemindIntervalMinutes'],
      ),
      themePreference: serializer.fromJson<String>(json['themePreference']),
      localePreference: serializer.fromJson<String>(json['localePreference']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'reminderMode': serializer.toJson<String>(reminderMode),
      'defaultDelayMinutes': serializer.toJson<int>(defaultDelayMinutes),
      'reRemindIntervalMinutes': serializer.toJson<int>(
        reRemindIntervalMinutes,
      ),
      'themePreference': serializer.toJson<String>(themePreference),
      'localePreference': serializer.toJson<String>(localePreference),
    };
  }

  AppSettingsRow copyWith({
    int? id,
    String? reminderMode,
    int? defaultDelayMinutes,
    int? reRemindIntervalMinutes,
    String? themePreference,
    String? localePreference,
  }) => AppSettingsRow(
    id: id ?? this.id,
    reminderMode: reminderMode ?? this.reminderMode,
    defaultDelayMinutes: defaultDelayMinutes ?? this.defaultDelayMinutes,
    reRemindIntervalMinutes:
        reRemindIntervalMinutes ?? this.reRemindIntervalMinutes,
    themePreference: themePreference ?? this.themePreference,
    localePreference: localePreference ?? this.localePreference,
  );
  AppSettingsRow copyWithCompanion(AppSettingsTableCompanion data) {
    return AppSettingsRow(
      id: data.id.present ? data.id.value : this.id,
      reminderMode:
          data.reminderMode.present
              ? data.reminderMode.value
              : this.reminderMode,
      defaultDelayMinutes:
          data.defaultDelayMinutes.present
              ? data.defaultDelayMinutes.value
              : this.defaultDelayMinutes,
      reRemindIntervalMinutes:
          data.reRemindIntervalMinutes.present
              ? data.reRemindIntervalMinutes.value
              : this.reRemindIntervalMinutes,
      themePreference:
          data.themePreference.present
              ? data.themePreference.value
              : this.themePreference,
      localePreference:
          data.localePreference.present
              ? data.localePreference.value
              : this.localePreference,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsRow(')
          ..write('id: $id, ')
          ..write('reminderMode: $reminderMode, ')
          ..write('defaultDelayMinutes: $defaultDelayMinutes, ')
          ..write('reRemindIntervalMinutes: $reRemindIntervalMinutes, ')
          ..write('themePreference: $themePreference, ')
          ..write('localePreference: $localePreference')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    reminderMode,
    defaultDelayMinutes,
    reRemindIntervalMinutes,
    themePreference,
    localePreference,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppSettingsRow &&
          other.id == this.id &&
          other.reminderMode == this.reminderMode &&
          other.defaultDelayMinutes == this.defaultDelayMinutes &&
          other.reRemindIntervalMinutes == this.reRemindIntervalMinutes &&
          other.themePreference == this.themePreference &&
          other.localePreference == this.localePreference);
}

class AppSettingsTableCompanion extends UpdateCompanion<AppSettingsRow> {
  final Value<int> id;
  final Value<String> reminderMode;
  final Value<int> defaultDelayMinutes;
  final Value<int> reRemindIntervalMinutes;
  final Value<String> themePreference;
  final Value<String> localePreference;
  const AppSettingsTableCompanion({
    this.id = const Value.absent(),
    this.reminderMode = const Value.absent(),
    this.defaultDelayMinutes = const Value.absent(),
    this.reRemindIntervalMinutes = const Value.absent(),
    this.themePreference = const Value.absent(),
    this.localePreference = const Value.absent(),
  });
  AppSettingsTableCompanion.insert({
    this.id = const Value.absent(),
    this.reminderMode = const Value.absent(),
    this.defaultDelayMinutes = const Value.absent(),
    this.reRemindIntervalMinutes = const Value.absent(),
    this.themePreference = const Value.absent(),
    this.localePreference = const Value.absent(),
  });
  static Insertable<AppSettingsRow> custom({
    Expression<int>? id,
    Expression<String>? reminderMode,
    Expression<int>? defaultDelayMinutes,
    Expression<int>? reRemindIntervalMinutes,
    Expression<String>? themePreference,
    Expression<String>? localePreference,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (reminderMode != null) 'reminder_mode': reminderMode,
      if (defaultDelayMinutes != null)
        'default_delay_minutes': defaultDelayMinutes,
      if (reRemindIntervalMinutes != null)
        're_remind_interval_minutes': reRemindIntervalMinutes,
      if (themePreference != null) 'theme_preference': themePreference,
      if (localePreference != null) 'locale_preference': localePreference,
    });
  }

  AppSettingsTableCompanion copyWith({
    Value<int>? id,
    Value<String>? reminderMode,
    Value<int>? defaultDelayMinutes,
    Value<int>? reRemindIntervalMinutes,
    Value<String>? themePreference,
    Value<String>? localePreference,
  }) {
    return AppSettingsTableCompanion(
      id: id ?? this.id,
      reminderMode: reminderMode ?? this.reminderMode,
      defaultDelayMinutes: defaultDelayMinutes ?? this.defaultDelayMinutes,
      reRemindIntervalMinutes:
          reRemindIntervalMinutes ?? this.reRemindIntervalMinutes,
      themePreference: themePreference ?? this.themePreference,
      localePreference: localePreference ?? this.localePreference,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (reminderMode.present) {
      map['reminder_mode'] = Variable<String>(reminderMode.value);
    }
    if (defaultDelayMinutes.present) {
      map['default_delay_minutes'] = Variable<int>(defaultDelayMinutes.value);
    }
    if (reRemindIntervalMinutes.present) {
      map['re_remind_interval_minutes'] = Variable<int>(
        reRemindIntervalMinutes.value,
      );
    }
    if (themePreference.present) {
      map['theme_preference'] = Variable<String>(themePreference.value);
    }
    if (localePreference.present) {
      map['locale_preference'] = Variable<String>(localePreference.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsTableCompanion(')
          ..write('id: $id, ')
          ..write('reminderMode: $reminderMode, ')
          ..write('defaultDelayMinutes: $defaultDelayMinutes, ')
          ..write('reRemindIntervalMinutes: $reRemindIntervalMinutes, ')
          ..write('themePreference: $themePreference, ')
          ..write('localePreference: $localePreference')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $MedicinesTable medicines = $MedicinesTable(this);
  late final $DoseScheduleSlotsTable doseScheduleSlots =
      $DoseScheduleSlotsTable(this);
  late final $DoseLogsTable doseLogs = $DoseLogsTable(this);
  late final $AppSettingsTableTable appSettingsTable = $AppSettingsTableTable(
    this,
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    medicines,
    doseScheduleSlots,
    doseLogs,
    appSettingsTable,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'medicines',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('dose_schedule_slots', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'medicines',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('dose_logs', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'dose_schedule_slots',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('dose_logs', kind: UpdateKind.update)],
    ),
  ]);
}

typedef $$MedicinesTableCreateCompanionBuilder =
    MedicinesCompanion Function({
      Value<int> id,
      required String name,
      Value<String> icon,
      required String unit,
      Value<String?> customUnitLabel,
      Value<String?> notes,
      Value<String?> recipient,
      required String recurrenceType,
      Value<int?> intervalDays,
      Value<int?> weekdaysMask,
      Value<int?> dayOfMonth,
      required int startAt,
      Value<int?> endAt,
      Value<bool> isPaused,
      Value<bool> trackStock,
      Value<double?> stockQuantity,
      Value<double?> lowStockThreshold,
      required int createdAt,
      required int updatedAt,
    });
typedef $$MedicinesTableUpdateCompanionBuilder =
    MedicinesCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String> icon,
      Value<String> unit,
      Value<String?> customUnitLabel,
      Value<String?> notes,
      Value<String?> recipient,
      Value<String> recurrenceType,
      Value<int?> intervalDays,
      Value<int?> weekdaysMask,
      Value<int?> dayOfMonth,
      Value<int> startAt,
      Value<int?> endAt,
      Value<bool> isPaused,
      Value<bool> trackStock,
      Value<double?> stockQuantity,
      Value<double?> lowStockThreshold,
      Value<int> createdAt,
      Value<int> updatedAt,
    });

final class $$MedicinesTableReferences
    extends BaseReferences<_$AppDatabase, $MedicinesTable, MedicineRow> {
  $$MedicinesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$DoseScheduleSlotsTable, List<DoseScheduleSlotRow>>
  _doseScheduleSlotsRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.doseScheduleSlots,
        aliasName: $_aliasNameGenerator(
          db.medicines.id,
          db.doseScheduleSlots.medicineId,
        ),
      );

  $$DoseScheduleSlotsTableProcessedTableManager get doseScheduleSlotsRefs {
    final manager = $$DoseScheduleSlotsTableTableManager(
      $_db,
      $_db.doseScheduleSlots,
    ).filter((f) => f.medicineId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _doseScheduleSlotsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$DoseLogsTable, List<DoseLogRow>>
  _doseLogsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.doseLogs,
    aliasName: $_aliasNameGenerator(db.medicines.id, db.doseLogs.medicineId),
  );

  $$DoseLogsTableProcessedTableManager get doseLogsRefs {
    final manager = $$DoseLogsTableTableManager(
      $_db,
      $_db.doseLogs,
    ).filter((f) => f.medicineId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_doseLogsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$MedicinesTableFilterComposer
    extends Composer<_$AppDatabase, $MedicinesTable> {
  $$MedicinesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get customUnitLabel => $composableBuilder(
    column: $table.customUnitLabel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recipient => $composableBuilder(
    column: $table.recipient,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recurrenceType => $composableBuilder(
    column: $table.recurrenceType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get intervalDays => $composableBuilder(
    column: $table.intervalDays,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get weekdaysMask => $composableBuilder(
    column: $table.weekdaysMask,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dayOfMonth => $composableBuilder(
    column: $table.dayOfMonth,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get startAt => $composableBuilder(
    column: $table.startAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get endAt => $composableBuilder(
    column: $table.endAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isPaused => $composableBuilder(
    column: $table.isPaused,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get trackStock => $composableBuilder(
    column: $table.trackStock,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get stockQuantity => $composableBuilder(
    column: $table.stockQuantity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get lowStockThreshold => $composableBuilder(
    column: $table.lowStockThreshold,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> doseScheduleSlotsRefs(
    Expression<bool> Function($$DoseScheduleSlotsTableFilterComposer f) f,
  ) {
    final $$DoseScheduleSlotsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.doseScheduleSlots,
      getReferencedColumn: (t) => t.medicineId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DoseScheduleSlotsTableFilterComposer(
            $db: $db,
            $table: $db.doseScheduleSlots,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> doseLogsRefs(
    Expression<bool> Function($$DoseLogsTableFilterComposer f) f,
  ) {
    final $$DoseLogsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.doseLogs,
      getReferencedColumn: (t) => t.medicineId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DoseLogsTableFilterComposer(
            $db: $db,
            $table: $db.doseLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$MedicinesTableOrderingComposer
    extends Composer<_$AppDatabase, $MedicinesTable> {
  $$MedicinesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customUnitLabel => $composableBuilder(
    column: $table.customUnitLabel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notes => $composableBuilder(
    column: $table.notes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recipient => $composableBuilder(
    column: $table.recipient,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recurrenceType => $composableBuilder(
    column: $table.recurrenceType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get intervalDays => $composableBuilder(
    column: $table.intervalDays,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get weekdaysMask => $composableBuilder(
    column: $table.weekdaysMask,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dayOfMonth => $composableBuilder(
    column: $table.dayOfMonth,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get startAt => $composableBuilder(
    column: $table.startAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get endAt => $composableBuilder(
    column: $table.endAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isPaused => $composableBuilder(
    column: $table.isPaused,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get trackStock => $composableBuilder(
    column: $table.trackStock,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get stockQuantity => $composableBuilder(
    column: $table.stockQuantity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get lowStockThreshold => $composableBuilder(
    column: $table.lowStockThreshold,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MedicinesTableAnnotationComposer
    extends Composer<_$AppDatabase, $MedicinesTable> {
  $$MedicinesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => column);

  GeneratedColumn<String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => column);

  GeneratedColumn<String> get customUnitLabel => $composableBuilder(
    column: $table.customUnitLabel,
    builder: (column) => column,
  );

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<String> get recipient =>
      $composableBuilder(column: $table.recipient, builder: (column) => column);

  GeneratedColumn<String> get recurrenceType => $composableBuilder(
    column: $table.recurrenceType,
    builder: (column) => column,
  );

  GeneratedColumn<int> get intervalDays => $composableBuilder(
    column: $table.intervalDays,
    builder: (column) => column,
  );

  GeneratedColumn<int> get weekdaysMask => $composableBuilder(
    column: $table.weekdaysMask,
    builder: (column) => column,
  );

  GeneratedColumn<int> get dayOfMonth => $composableBuilder(
    column: $table.dayOfMonth,
    builder: (column) => column,
  );

  GeneratedColumn<int> get startAt =>
      $composableBuilder(column: $table.startAt, builder: (column) => column);

  GeneratedColumn<int> get endAt =>
      $composableBuilder(column: $table.endAt, builder: (column) => column);

  GeneratedColumn<bool> get isPaused =>
      $composableBuilder(column: $table.isPaused, builder: (column) => column);

  GeneratedColumn<bool> get trackStock => $composableBuilder(
    column: $table.trackStock,
    builder: (column) => column,
  );

  GeneratedColumn<double> get stockQuantity => $composableBuilder(
    column: $table.stockQuantity,
    builder: (column) => column,
  );

  GeneratedColumn<double> get lowStockThreshold => $composableBuilder(
    column: $table.lowStockThreshold,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> doseScheduleSlotsRefs<T extends Object>(
    Expression<T> Function($$DoseScheduleSlotsTableAnnotationComposer a) f,
  ) {
    final $$DoseScheduleSlotsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.id,
          referencedTable: $db.doseScheduleSlots,
          getReferencedColumn: (t) => t.medicineId,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$DoseScheduleSlotsTableAnnotationComposer(
                $db: $db,
                $table: $db.doseScheduleSlots,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return f(composer);
  }

  Expression<T> doseLogsRefs<T extends Object>(
    Expression<T> Function($$DoseLogsTableAnnotationComposer a) f,
  ) {
    final $$DoseLogsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.doseLogs,
      getReferencedColumn: (t) => t.medicineId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DoseLogsTableAnnotationComposer(
            $db: $db,
            $table: $db.doseLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$MedicinesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MedicinesTable,
          MedicineRow,
          $$MedicinesTableFilterComposer,
          $$MedicinesTableOrderingComposer,
          $$MedicinesTableAnnotationComposer,
          $$MedicinesTableCreateCompanionBuilder,
          $$MedicinesTableUpdateCompanionBuilder,
          (MedicineRow, $$MedicinesTableReferences),
          MedicineRow,
          PrefetchHooks Function({
            bool doseScheduleSlotsRefs,
            bool doseLogsRefs,
          })
        > {
  $$MedicinesTableTableManager(_$AppDatabase db, $MedicinesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer:
              () => $$MedicinesTableFilterComposer($db: db, $table: table),
          createOrderingComposer:
              () => $$MedicinesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer:
              () => $$MedicinesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> icon = const Value.absent(),
                Value<String> unit = const Value.absent(),
                Value<String?> customUnitLabel = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<String?> recipient = const Value.absent(),
                Value<String> recurrenceType = const Value.absent(),
                Value<int?> intervalDays = const Value.absent(),
                Value<int?> weekdaysMask = const Value.absent(),
                Value<int?> dayOfMonth = const Value.absent(),
                Value<int> startAt = const Value.absent(),
                Value<int?> endAt = const Value.absent(),
                Value<bool> isPaused = const Value.absent(),
                Value<bool> trackStock = const Value.absent(),
                Value<double?> stockQuantity = const Value.absent(),
                Value<double?> lowStockThreshold = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
              }) => MedicinesCompanion(
                id: id,
                name: name,
                icon: icon,
                unit: unit,
                customUnitLabel: customUnitLabel,
                notes: notes,
                recipient: recipient,
                recurrenceType: recurrenceType,
                intervalDays: intervalDays,
                weekdaysMask: weekdaysMask,
                dayOfMonth: dayOfMonth,
                startAt: startAt,
                endAt: endAt,
                isPaused: isPaused,
                trackStock: trackStock,
                stockQuantity: stockQuantity,
                lowStockThreshold: lowStockThreshold,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<String> icon = const Value.absent(),
                required String unit,
                Value<String?> customUnitLabel = const Value.absent(),
                Value<String?> notes = const Value.absent(),
                Value<String?> recipient = const Value.absent(),
                required String recurrenceType,
                Value<int?> intervalDays = const Value.absent(),
                Value<int?> weekdaysMask = const Value.absent(),
                Value<int?> dayOfMonth = const Value.absent(),
                required int startAt,
                Value<int?> endAt = const Value.absent(),
                Value<bool> isPaused = const Value.absent(),
                Value<bool> trackStock = const Value.absent(),
                Value<double?> stockQuantity = const Value.absent(),
                Value<double?> lowStockThreshold = const Value.absent(),
                required int createdAt,
                required int updatedAt,
              }) => MedicinesCompanion.insert(
                id: id,
                name: name,
                icon: icon,
                unit: unit,
                customUnitLabel: customUnitLabel,
                notes: notes,
                recipient: recipient,
                recurrenceType: recurrenceType,
                intervalDays: intervalDays,
                weekdaysMask: weekdaysMask,
                dayOfMonth: dayOfMonth,
                startAt: startAt,
                endAt: endAt,
                isPaused: isPaused,
                trackStock: trackStock,
                stockQuantity: stockQuantity,
                lowStockThreshold: lowStockThreshold,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          withReferenceMapper:
              (p0) =>
                  p0
                      .map(
                        (e) => (
                          e.readTable(table),
                          $$MedicinesTableReferences(db, table, e),
                        ),
                      )
                      .toList(),
          prefetchHooksCallback: ({
            doseScheduleSlotsRefs = false,
            doseLogsRefs = false,
          }) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (doseScheduleSlotsRefs) db.doseScheduleSlots,
                if (doseLogsRefs) db.doseLogs,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (doseScheduleSlotsRefs)
                    await $_getPrefetchedData<
                      MedicineRow,
                      $MedicinesTable,
                      DoseScheduleSlotRow
                    >(
                      currentTable: table,
                      referencedTable: $$MedicinesTableReferences
                          ._doseScheduleSlotsRefsTable(db),
                      managerFromTypedResult:
                          (p0) =>
                              $$MedicinesTableReferences(
                                db,
                                table,
                                p0,
                              ).doseScheduleSlotsRefs,
                      referencedItemsForCurrentItem:
                          (item, referencedItems) => referencedItems.where(
                            (e) => e.medicineId == item.id,
                          ),
                      typedResults: items,
                    ),
                  if (doseLogsRefs)
                    await $_getPrefetchedData<
                      MedicineRow,
                      $MedicinesTable,
                      DoseLogRow
                    >(
                      currentTable: table,
                      referencedTable: $$MedicinesTableReferences
                          ._doseLogsRefsTable(db),
                      managerFromTypedResult:
                          (p0) =>
                              $$MedicinesTableReferences(
                                db,
                                table,
                                p0,
                              ).doseLogsRefs,
                      referencedItemsForCurrentItem:
                          (item, referencedItems) => referencedItems.where(
                            (e) => e.medicineId == item.id,
                          ),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$MedicinesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MedicinesTable,
      MedicineRow,
      $$MedicinesTableFilterComposer,
      $$MedicinesTableOrderingComposer,
      $$MedicinesTableAnnotationComposer,
      $$MedicinesTableCreateCompanionBuilder,
      $$MedicinesTableUpdateCompanionBuilder,
      (MedicineRow, $$MedicinesTableReferences),
      MedicineRow,
      PrefetchHooks Function({bool doseScheduleSlotsRefs, bool doseLogsRefs})
    >;
typedef $$DoseScheduleSlotsTableCreateCompanionBuilder =
    DoseScheduleSlotsCompanion Function({
      Value<int> id,
      required int medicineId,
      required int hour,
      required int minute,
      required double quantity,
    });
typedef $$DoseScheduleSlotsTableUpdateCompanionBuilder =
    DoseScheduleSlotsCompanion Function({
      Value<int> id,
      Value<int> medicineId,
      Value<int> hour,
      Value<int> minute,
      Value<double> quantity,
    });

final class $$DoseScheduleSlotsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $DoseScheduleSlotsTable,
          DoseScheduleSlotRow
        > {
  $$DoseScheduleSlotsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $MedicinesTable _medicineIdTable(_$AppDatabase db) =>
      db.medicines.createAlias(
        $_aliasNameGenerator(db.doseScheduleSlots.medicineId, db.medicines.id),
      );

  $$MedicinesTableProcessedTableManager get medicineId {
    final $_column = $_itemColumn<int>('medicine_id')!;

    final manager = $$MedicinesTableTableManager(
      $_db,
      $_db.medicines,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_medicineIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$DoseLogsTable, List<DoseLogRow>>
  _doseLogsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.doseLogs,
    aliasName: $_aliasNameGenerator(
      db.doseScheduleSlots.id,
      db.doseLogs.slotId,
    ),
  );

  $$DoseLogsTableProcessedTableManager get doseLogsRefs {
    final manager = $$DoseLogsTableTableManager(
      $_db,
      $_db.doseLogs,
    ).filter((f) => f.slotId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_doseLogsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$DoseScheduleSlotsTableFilterComposer
    extends Composer<_$AppDatabase, $DoseScheduleSlotsTable> {
  $$DoseScheduleSlotsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get hour => $composableBuilder(
    column: $table.hour,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get minute => $composableBuilder(
    column: $table.minute,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get quantity => $composableBuilder(
    column: $table.quantity,
    builder: (column) => ColumnFilters(column),
  );

  $$MedicinesTableFilterComposer get medicineId {
    final $$MedicinesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.medicineId,
      referencedTable: $db.medicines,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MedicinesTableFilterComposer(
            $db: $db,
            $table: $db.medicines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> doseLogsRefs(
    Expression<bool> Function($$DoseLogsTableFilterComposer f) f,
  ) {
    final $$DoseLogsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.doseLogs,
      getReferencedColumn: (t) => t.slotId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DoseLogsTableFilterComposer(
            $db: $db,
            $table: $db.doseLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DoseScheduleSlotsTableOrderingComposer
    extends Composer<_$AppDatabase, $DoseScheduleSlotsTable> {
  $$DoseScheduleSlotsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get hour => $composableBuilder(
    column: $table.hour,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get minute => $composableBuilder(
    column: $table.minute,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get quantity => $composableBuilder(
    column: $table.quantity,
    builder: (column) => ColumnOrderings(column),
  );

  $$MedicinesTableOrderingComposer get medicineId {
    final $$MedicinesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.medicineId,
      referencedTable: $db.medicines,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MedicinesTableOrderingComposer(
            $db: $db,
            $table: $db.medicines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DoseScheduleSlotsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DoseScheduleSlotsTable> {
  $$DoseScheduleSlotsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get hour =>
      $composableBuilder(column: $table.hour, builder: (column) => column);

  GeneratedColumn<int> get minute =>
      $composableBuilder(column: $table.minute, builder: (column) => column);

  GeneratedColumn<double> get quantity =>
      $composableBuilder(column: $table.quantity, builder: (column) => column);

  $$MedicinesTableAnnotationComposer get medicineId {
    final $$MedicinesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.medicineId,
      referencedTable: $db.medicines,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MedicinesTableAnnotationComposer(
            $db: $db,
            $table: $db.medicines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> doseLogsRefs<T extends Object>(
    Expression<T> Function($$DoseLogsTableAnnotationComposer a) f,
  ) {
    final $$DoseLogsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.doseLogs,
      getReferencedColumn: (t) => t.slotId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DoseLogsTableAnnotationComposer(
            $db: $db,
            $table: $db.doseLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DoseScheduleSlotsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DoseScheduleSlotsTable,
          DoseScheduleSlotRow,
          $$DoseScheduleSlotsTableFilterComposer,
          $$DoseScheduleSlotsTableOrderingComposer,
          $$DoseScheduleSlotsTableAnnotationComposer,
          $$DoseScheduleSlotsTableCreateCompanionBuilder,
          $$DoseScheduleSlotsTableUpdateCompanionBuilder,
          (DoseScheduleSlotRow, $$DoseScheduleSlotsTableReferences),
          DoseScheduleSlotRow,
          PrefetchHooks Function({bool medicineId, bool doseLogsRefs})
        > {
  $$DoseScheduleSlotsTableTableManager(
    _$AppDatabase db,
    $DoseScheduleSlotsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer:
              () => $$DoseScheduleSlotsTableFilterComposer(
                $db: db,
                $table: table,
              ),
          createOrderingComposer:
              () => $$DoseScheduleSlotsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer:
              () => $$DoseScheduleSlotsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> medicineId = const Value.absent(),
                Value<int> hour = const Value.absent(),
                Value<int> minute = const Value.absent(),
                Value<double> quantity = const Value.absent(),
              }) => DoseScheduleSlotsCompanion(
                id: id,
                medicineId: medicineId,
                hour: hour,
                minute: minute,
                quantity: quantity,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int medicineId,
                required int hour,
                required int minute,
                required double quantity,
              }) => DoseScheduleSlotsCompanion.insert(
                id: id,
                medicineId: medicineId,
                hour: hour,
                minute: minute,
                quantity: quantity,
              ),
          withReferenceMapper:
              (p0) =>
                  p0
                      .map(
                        (e) => (
                          e.readTable(table),
                          $$DoseScheduleSlotsTableReferences(db, table, e),
                        ),
                      )
                      .toList(),
          prefetchHooksCallback: ({medicineId = false, doseLogsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (doseLogsRefs) db.doseLogs],
              addJoins: <
                T extends TableManagerState<
                  dynamic,
                  dynamic,
                  dynamic,
                  dynamic,
                  dynamic,
                  dynamic,
                  dynamic,
                  dynamic,
                  dynamic,
                  dynamic,
                  dynamic
                >
              >(state) {
                if (medicineId) {
                  state =
                      state.withJoin(
                            currentTable: table,
                            currentColumn: table.medicineId,
                            referencedTable: $$DoseScheduleSlotsTableReferences
                                ._medicineIdTable(db),
                            referencedColumn:
                                $$DoseScheduleSlotsTableReferences
                                    ._medicineIdTable(db)
                                    .id,
                          )
                          as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (doseLogsRefs)
                    await $_getPrefetchedData<
                      DoseScheduleSlotRow,
                      $DoseScheduleSlotsTable,
                      DoseLogRow
                    >(
                      currentTable: table,
                      referencedTable: $$DoseScheduleSlotsTableReferences
                          ._doseLogsRefsTable(db),
                      managerFromTypedResult:
                          (p0) =>
                              $$DoseScheduleSlotsTableReferences(
                                db,
                                table,
                                p0,
                              ).doseLogsRefs,
                      referencedItemsForCurrentItem:
                          (item, referencedItems) =>
                              referencedItems.where((e) => e.slotId == item.id),
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$DoseScheduleSlotsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DoseScheduleSlotsTable,
      DoseScheduleSlotRow,
      $$DoseScheduleSlotsTableFilterComposer,
      $$DoseScheduleSlotsTableOrderingComposer,
      $$DoseScheduleSlotsTableAnnotationComposer,
      $$DoseScheduleSlotsTableCreateCompanionBuilder,
      $$DoseScheduleSlotsTableUpdateCompanionBuilder,
      (DoseScheduleSlotRow, $$DoseScheduleSlotsTableReferences),
      DoseScheduleSlotRow,
      PrefetchHooks Function({bool medicineId, bool doseLogsRefs})
    >;
typedef $$DoseLogsTableCreateCompanionBuilder =
    DoseLogsCompanion Function({
      Value<int> id,
      required int medicineId,
      Value<int?> slotId,
      required int scheduledAt,
      required String status,
      required double quantityTaken,
      required int actedAt,
      Value<int?> delayedUntil,
      Value<String?> note,
    });
typedef $$DoseLogsTableUpdateCompanionBuilder =
    DoseLogsCompanion Function({
      Value<int> id,
      Value<int> medicineId,
      Value<int?> slotId,
      Value<int> scheduledAt,
      Value<String> status,
      Value<double> quantityTaken,
      Value<int> actedAt,
      Value<int?> delayedUntil,
      Value<String?> note,
    });

final class $$DoseLogsTableReferences
    extends BaseReferences<_$AppDatabase, $DoseLogsTable, DoseLogRow> {
  $$DoseLogsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $MedicinesTable _medicineIdTable(_$AppDatabase db) =>
      db.medicines.createAlias(
        $_aliasNameGenerator(db.doseLogs.medicineId, db.medicines.id),
      );

  $$MedicinesTableProcessedTableManager get medicineId {
    final $_column = $_itemColumn<int>('medicine_id')!;

    final manager = $$MedicinesTableTableManager(
      $_db,
      $_db.medicines,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_medicineIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $DoseScheduleSlotsTable _slotIdTable(_$AppDatabase db) =>
      db.doseScheduleSlots.createAlias(
        $_aliasNameGenerator(db.doseLogs.slotId, db.doseScheduleSlots.id),
      );

  $$DoseScheduleSlotsTableProcessedTableManager? get slotId {
    final $_column = $_itemColumn<int>('slot_id');
    if ($_column == null) return null;
    final manager = $$DoseScheduleSlotsTableTableManager(
      $_db,
      $_db.doseScheduleSlots,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_slotIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$DoseLogsTableFilterComposer
    extends Composer<_$AppDatabase, $DoseLogsTable> {
  $$DoseLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get scheduledAt => $composableBuilder(
    column: $table.scheduledAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get quantityTaken => $composableBuilder(
    column: $table.quantityTaken,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get actedAt => $composableBuilder(
    column: $table.actedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get delayedUntil => $composableBuilder(
    column: $table.delayedUntil,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  $$MedicinesTableFilterComposer get medicineId {
    final $$MedicinesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.medicineId,
      referencedTable: $db.medicines,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MedicinesTableFilterComposer(
            $db: $db,
            $table: $db.medicines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$DoseScheduleSlotsTableFilterComposer get slotId {
    final $$DoseScheduleSlotsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.slotId,
      referencedTable: $db.doseScheduleSlots,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DoseScheduleSlotsTableFilterComposer(
            $db: $db,
            $table: $db.doseScheduleSlots,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DoseLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $DoseLogsTable> {
  $$DoseLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get scheduledAt => $composableBuilder(
    column: $table.scheduledAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get quantityTaken => $composableBuilder(
    column: $table.quantityTaken,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get actedAt => $composableBuilder(
    column: $table.actedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get delayedUntil => $composableBuilder(
    column: $table.delayedUntil,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  $$MedicinesTableOrderingComposer get medicineId {
    final $$MedicinesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.medicineId,
      referencedTable: $db.medicines,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MedicinesTableOrderingComposer(
            $db: $db,
            $table: $db.medicines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$DoseScheduleSlotsTableOrderingComposer get slotId {
    final $$DoseScheduleSlotsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.slotId,
      referencedTable: $db.doseScheduleSlots,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DoseScheduleSlotsTableOrderingComposer(
            $db: $db,
            $table: $db.doseScheduleSlots,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DoseLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DoseLogsTable> {
  $$DoseLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get scheduledAt => $composableBuilder(
    column: $table.scheduledAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<double> get quantityTaken => $composableBuilder(
    column: $table.quantityTaken,
    builder: (column) => column,
  );

  GeneratedColumn<int> get actedAt =>
      $composableBuilder(column: $table.actedAt, builder: (column) => column);

  GeneratedColumn<int> get delayedUntil => $composableBuilder(
    column: $table.delayedUntil,
    builder: (column) => column,
  );

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  $$MedicinesTableAnnotationComposer get medicineId {
    final $$MedicinesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.medicineId,
      referencedTable: $db.medicines,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MedicinesTableAnnotationComposer(
            $db: $db,
            $table: $db.medicines,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$DoseScheduleSlotsTableAnnotationComposer get slotId {
    final $$DoseScheduleSlotsTableAnnotationComposer composer =
        $composerBuilder(
          composer: this,
          getCurrentColumn: (t) => t.slotId,
          referencedTable: $db.doseScheduleSlots,
          getReferencedColumn: (t) => t.id,
          builder:
              (
                joinBuilder, {
                $addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer,
              }) => $$DoseScheduleSlotsTableAnnotationComposer(
                $db: $db,
                $table: $db.doseScheduleSlots,
                $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
                joinBuilder: joinBuilder,
                $removeJoinBuilderFromRootComposer:
                    $removeJoinBuilderFromRootComposer,
              ),
        );
    return composer;
  }
}

class $$DoseLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DoseLogsTable,
          DoseLogRow,
          $$DoseLogsTableFilterComposer,
          $$DoseLogsTableOrderingComposer,
          $$DoseLogsTableAnnotationComposer,
          $$DoseLogsTableCreateCompanionBuilder,
          $$DoseLogsTableUpdateCompanionBuilder,
          (DoseLogRow, $$DoseLogsTableReferences),
          DoseLogRow,
          PrefetchHooks Function({bool medicineId, bool slotId})
        > {
  $$DoseLogsTableTableManager(_$AppDatabase db, $DoseLogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer:
              () => $$DoseLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer:
              () => $$DoseLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer:
              () => $$DoseLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> medicineId = const Value.absent(),
                Value<int?> slotId = const Value.absent(),
                Value<int> scheduledAt = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<double> quantityTaken = const Value.absent(),
                Value<int> actedAt = const Value.absent(),
                Value<int?> delayedUntil = const Value.absent(),
                Value<String?> note = const Value.absent(),
              }) => DoseLogsCompanion(
                id: id,
                medicineId: medicineId,
                slotId: slotId,
                scheduledAt: scheduledAt,
                status: status,
                quantityTaken: quantityTaken,
                actedAt: actedAt,
                delayedUntil: delayedUntil,
                note: note,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int medicineId,
                Value<int?> slotId = const Value.absent(),
                required int scheduledAt,
                required String status,
                required double quantityTaken,
                required int actedAt,
                Value<int?> delayedUntil = const Value.absent(),
                Value<String?> note = const Value.absent(),
              }) => DoseLogsCompanion.insert(
                id: id,
                medicineId: medicineId,
                slotId: slotId,
                scheduledAt: scheduledAt,
                status: status,
                quantityTaken: quantityTaken,
                actedAt: actedAt,
                delayedUntil: delayedUntil,
                note: note,
              ),
          withReferenceMapper:
              (p0) =>
                  p0
                      .map(
                        (e) => (
                          e.readTable(table),
                          $$DoseLogsTableReferences(db, table, e),
                        ),
                      )
                      .toList(),
          prefetchHooksCallback: ({medicineId = false, slotId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                T extends TableManagerState<
                  dynamic,
                  dynamic,
                  dynamic,
                  dynamic,
                  dynamic,
                  dynamic,
                  dynamic,
                  dynamic,
                  dynamic,
                  dynamic,
                  dynamic
                >
              >(state) {
                if (medicineId) {
                  state =
                      state.withJoin(
                            currentTable: table,
                            currentColumn: table.medicineId,
                            referencedTable: $$DoseLogsTableReferences
                                ._medicineIdTable(db),
                            referencedColumn:
                                $$DoseLogsTableReferences
                                    ._medicineIdTable(db)
                                    .id,
                          )
                          as T;
                }
                if (slotId) {
                  state =
                      state.withJoin(
                            currentTable: table,
                            currentColumn: table.slotId,
                            referencedTable: $$DoseLogsTableReferences
                                ._slotIdTable(db),
                            referencedColumn:
                                $$DoseLogsTableReferences._slotIdTable(db).id,
                          )
                          as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$DoseLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DoseLogsTable,
      DoseLogRow,
      $$DoseLogsTableFilterComposer,
      $$DoseLogsTableOrderingComposer,
      $$DoseLogsTableAnnotationComposer,
      $$DoseLogsTableCreateCompanionBuilder,
      $$DoseLogsTableUpdateCompanionBuilder,
      (DoseLogRow, $$DoseLogsTableReferences),
      DoseLogRow,
      PrefetchHooks Function({bool medicineId, bool slotId})
    >;
typedef $$AppSettingsTableTableCreateCompanionBuilder =
    AppSettingsTableCompanion Function({
      Value<int> id,
      Value<String> reminderMode,
      Value<int> defaultDelayMinutes,
      Value<int> reRemindIntervalMinutes,
      Value<String> themePreference,
      Value<String> localePreference,
    });
typedef $$AppSettingsTableTableUpdateCompanionBuilder =
    AppSettingsTableCompanion Function({
      Value<int> id,
      Value<String> reminderMode,
      Value<int> defaultDelayMinutes,
      Value<int> reRemindIntervalMinutes,
      Value<String> themePreference,
      Value<String> localePreference,
    });

class $$AppSettingsTableTableFilterComposer
    extends Composer<_$AppDatabase, $AppSettingsTableTable> {
  $$AppSettingsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reminderMode => $composableBuilder(
    column: $table.reminderMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get defaultDelayMinutes => $composableBuilder(
    column: $table.defaultDelayMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reRemindIntervalMinutes => $composableBuilder(
    column: $table.reRemindIntervalMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get themePreference => $composableBuilder(
    column: $table.themePreference,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get localePreference => $composableBuilder(
    column: $table.localePreference,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppSettingsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $AppSettingsTableTable> {
  $$AppSettingsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reminderMode => $composableBuilder(
    column: $table.reminderMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get defaultDelayMinutes => $composableBuilder(
    column: $table.defaultDelayMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reRemindIntervalMinutes => $composableBuilder(
    column: $table.reRemindIntervalMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get themePreference => $composableBuilder(
    column: $table.themePreference,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localePreference => $composableBuilder(
    column: $table.localePreference,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppSettingsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $AppSettingsTableTable> {
  $$AppSettingsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get reminderMode => $composableBuilder(
    column: $table.reminderMode,
    builder: (column) => column,
  );

  GeneratedColumn<int> get defaultDelayMinutes => $composableBuilder(
    column: $table.defaultDelayMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get reRemindIntervalMinutes => $composableBuilder(
    column: $table.reRemindIntervalMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get themePreference => $composableBuilder(
    column: $table.themePreference,
    builder: (column) => column,
  );

  GeneratedColumn<String> get localePreference => $composableBuilder(
    column: $table.localePreference,
    builder: (column) => column,
  );
}

class $$AppSettingsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AppSettingsTableTable,
          AppSettingsRow,
          $$AppSettingsTableTableFilterComposer,
          $$AppSettingsTableTableOrderingComposer,
          $$AppSettingsTableTableAnnotationComposer,
          $$AppSettingsTableTableCreateCompanionBuilder,
          $$AppSettingsTableTableUpdateCompanionBuilder,
          (
            AppSettingsRow,
            BaseReferences<
              _$AppDatabase,
              $AppSettingsTableTable,
              AppSettingsRow
            >,
          ),
          AppSettingsRow,
          PrefetchHooks Function()
        > {
  $$AppSettingsTableTableTableManager(
    _$AppDatabase db,
    $AppSettingsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer:
              () =>
                  $$AppSettingsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer:
              () => $$AppSettingsTableTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer:
              () => $$AppSettingsTableTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> reminderMode = const Value.absent(),
                Value<int> defaultDelayMinutes = const Value.absent(),
                Value<int> reRemindIntervalMinutes = const Value.absent(),
                Value<String> themePreference = const Value.absent(),
                Value<String> localePreference = const Value.absent(),
              }) => AppSettingsTableCompanion(
                id: id,
                reminderMode: reminderMode,
                defaultDelayMinutes: defaultDelayMinutes,
                reRemindIntervalMinutes: reRemindIntervalMinutes,
                themePreference: themePreference,
                localePreference: localePreference,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> reminderMode = const Value.absent(),
                Value<int> defaultDelayMinutes = const Value.absent(),
                Value<int> reRemindIntervalMinutes = const Value.absent(),
                Value<String> themePreference = const Value.absent(),
                Value<String> localePreference = const Value.absent(),
              }) => AppSettingsTableCompanion.insert(
                id: id,
                reminderMode: reminderMode,
                defaultDelayMinutes: defaultDelayMinutes,
                reRemindIntervalMinutes: reRemindIntervalMinutes,
                themePreference: themePreference,
                localePreference: localePreference,
              ),
          withReferenceMapper:
              (p0) =>
                  p0
                      .map(
                        (e) => (
                          e.readTable(table),
                          BaseReferences(db, table, e),
                        ),
                      )
                      .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppSettingsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AppSettingsTableTable,
      AppSettingsRow,
      $$AppSettingsTableTableFilterComposer,
      $$AppSettingsTableTableOrderingComposer,
      $$AppSettingsTableTableAnnotationComposer,
      $$AppSettingsTableTableCreateCompanionBuilder,
      $$AppSettingsTableTableUpdateCompanionBuilder,
      (
        AppSettingsRow,
        BaseReferences<_$AppDatabase, $AppSettingsTableTable, AppSettingsRow>,
      ),
      AppSettingsRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$MedicinesTableTableManager get medicines =>
      $$MedicinesTableTableManager(_db, _db.medicines);
  $$DoseScheduleSlotsTableTableManager get doseScheduleSlots =>
      $$DoseScheduleSlotsTableTableManager(_db, _db.doseScheduleSlots);
  $$DoseLogsTableTableManager get doseLogs =>
      $$DoseLogsTableTableManager(_db, _db.doseLogs);
  $$AppSettingsTableTableTableManager get appSettingsTable =>
      $$AppSettingsTableTableTableManager(_db, _db.appSettingsTable);
}
