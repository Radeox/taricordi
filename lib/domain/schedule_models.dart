import 'package:taricordi/domain/models.dart';

enum ScheduledDoseStatus {
  pending,
  taken,
  skipped,
  delayed,
}

class ScheduledDose {
  const ScheduledDose({
    required this.medicine,
    this.slot,
    required this.scheduledAt,
    required this.effectiveDueAt,
    required this.expectedQuantity,
    required this.status,
    this.log,
    required this.isOverdue,
  });

  final Medicine medicine;
  final DoseScheduleSlot? slot;
  final DateTime scheduledAt;
  final DateTime effectiveDueAt;
  final double expectedQuantity;
  final ScheduledDoseStatus status;
  final DoseLog? log;
  final bool isOverdue;
}

class ScheduledDoseGroup {
  const ScheduledDoseGroup({
    required this.dueAt,
    required this.doses,
  });

  final DateTime dueAt;
  final List<ScheduledDose> doses;
}

class StockStatus {
  const StockStatus({
    required this.isTracked,
    this.currentQuantity,
    this.lowStockThreshold,
    required this.isLowStock,
    this.estimatedDaysRemaining,
  });

  final bool isTracked;
  final double? currentQuantity;
  final double? lowStockThreshold;
  final bool isLowStock;
  final int? estimatedDaysRemaining;
}
