import 'package:taricordi/data/database/app_database.dart';
import 'package:taricordi/data/repositories/medicine_repository.dart';
import 'package:taricordi/domain/exceptions.dart';
import 'package:taricordi/domain/models.dart';
import 'package:taricordi/domain/schedule_models.dart';
import 'package:taricordi/services/schedule_engine.dart';

class StockService {
  StockService(this._db, this._medicineRepo, this._scheduleEngine);

  final AppDatabase _db;
  final MedicineRepository _medicineRepo;
  final ScheduleEngine _scheduleEngine;

  Future<double> refillStock(
    int medicineId, {
    required double addedQuantity,
  }) async {
    if (addedQuantity <= 0) {
      throw const DomainValidationException(
        code: 'invalid_added_quantity',
        field: 'addedQuantity',
        message: 'addedQuantity must be > 0.',
      );
    }

    return _db.transaction(() async {
      final medWithSlots = await _medicineRepo.getMedicineById(medicineId);
      if (medWithSlots == null) {
        throw StateError('Medicine $medicineId not found');
      }
      final med = medWithSlots.medicine;
      if (!med.trackStock) {
        throw const DomainValidationException(
          code: 'stock_not_tracked',
          field: 'trackStock',
          message: 'Cannot refill stock for a medicine with trackStock == false.',
        );
      }

      final nextQuantity = (med.stockQuantity ?? 0.0) + addedQuantity;
      await _medicineRepo.updateStock(
        medicineId,
        quantity: nextQuantity,
        lowStockThreshold: med.lowStockThreshold,
      );
      return nextQuantity;
    });
  }

  StockStatus computeStockStatus(
    MedicineWithSlots item, {
    DateTime? now,
  }) {
    final med = item.medicine;
    if (!med.trackStock) {
      return const StockStatus(
        isTracked: false,
        currentQuantity: null,
        lowStockThreshold: null,
        isLowStock: false,
        estimatedDaysRemaining: null,
      );
    }

    final current = med.stockQuantity ?? 0.0;
    final threshold = med.lowStockThreshold;
    final isLowStock = current <= 0.0 || (threshold != null && current <= threshold);

    if (med.isPaused) {
      return StockStatus(
        isTracked: true,
        currentQuantity: current,
        lowStockThreshold: threshold,
        isLowStock: isLowStock,
        estimatedDaysRemaining: null,
      );
    }

    if (current <= 0.0) {
      return StockStatus(
        isTracked: true,
        currentQuantity: current,
        lowStockThreshold: threshold,
        isLowStock: true,
        estimatedDaysRemaining: 0,
      );
    }

    final refNow = (now ?? DateTime.now()).toLocal();
    final refDateUtc = DateTime.utc(refNow.year, refNow.month, refNow.day);
    final futureEnd = refNow.add(const Duration(days: 365));

    final upcoming = _scheduleEngine.expandMedicineForRange(
      item,
      const [],
      refNow,
      futureEnd,
      now: refNow,
    );

    var remaining = current;
    int? daysRemaining;
    for (final dose in upcoming) {
      remaining -= dose.expectedQuantity;
      if (remaining <= 0.0) {
        final d = dose.scheduledAt.toLocal();
        final doseDateUtc = DateTime.utc(d.year, d.month, d.day);
        daysRemaining = doseDateUtc.difference(refDateUtc).inDays;
        break;
      }
    }

    return StockStatus(
      isTracked: true,
      currentQuantity: current,
      lowStockThreshold: threshold,
      isLowStock: isLowStock,
      estimatedDaysRemaining: daysRemaining,
    );
  }
}
