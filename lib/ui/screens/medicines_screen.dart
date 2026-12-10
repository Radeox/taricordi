import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taricordi/l10n/generated/app_localizations.dart';
import 'package:taricordi/providers/app_providers.dart';
import 'package:taricordi/ui/screens/medicine_detail_screen.dart';
import 'package:taricordi/ui/screens/medicine_editor_screen.dart';
import 'package:taricordi/ui/widgets/glass_surface.dart';
import 'package:taricordi/ui/widgets/ui_helpers.dart';

class MedicinesScreen extends ConsumerWidget {
  const MedicinesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final medicinesAsync = ref.watch(medicinesStreamProvider);
    final healthAsync = ref.watch(reminderHealthProvider);
    final stockService = ref.watch(stockServiceProvider);
    final now = ref.read(clockProvider)();

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
        children: [
          Row(
            children: [
              Text(
                l10n.tabMedicines,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const Spacer(),
              FilledButton.icon(
                key: const Key('add_medicine_button'),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const MedicineEditorScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.add_rounded),
                label: Text(l10n.addMedicine),
              ),
            ],
          ),
          const SizedBox(height: 12),
          healthAsync.maybeWhen(
            data: (health) {
              if (health.isFullyReady) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: InkWell(
                  key: const Key('health_warning_banner'),
                  onTap: () => ref.read(activeTabIndexProvider.notifier).state = 2,
                  borderRadius: BorderRadius.circular(22),
                  child: GlassSurface(
                    padding: const EdgeInsets.all(14),
                    tintColor: Theme.of(context).colorScheme.error.withValues(alpha: 0.18),
                    child: Row(
                      children: [
                        Icon(
                          Icons.notifications_off_rounded,
                          color: Theme.of(context).colorScheme.error,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.healthWarningTitle,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l10n.healthWarningProgress(
                                  health.resolvedCount,
                                  health.totalChecks,
                                ),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded),
                      ],
                    ),
                  ),
                ),
              );
            },
            orElse: () => const SizedBox.shrink(),
          ),
          medicinesAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (e, _) => Text('Error: $e'),
            data: (medicines) {
              if (medicines.isEmpty) {
                return GlassSurface(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const Icon(Icons.medication_outlined, size: 42),
                      const SizedBox(height: 10),
                      Text(l10n.noMedicinesYet),
                    ],
                  ),
                );
              }

              return Column(
                children: medicines.map((item) {
                  final med = item.medicine;
                  final stock = stockService.computeStockStatus(item, now: now);
                  final unitText = localizedUnitLabel(l10n, med.unit, med.customUnitLabel);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InkWell(
                      key: Key('medicine_card_${med.id}'),
                      borderRadius: BorderRadius.circular(22),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => MedicineDetailScreen(medicineId: med.id),
                          ),
                        );
                      },
                      child: GlassSurface(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor:
                                      Theme.of(context).colorScheme.primary.withValues(alpha: 0.14),
                                  child: Icon(
                                    iconForMedicine(med.icon),
                                    color: Theme.of(context).colorScheme.primary,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        med.name,
                                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        formatScheduleSummary(l10n, item),
                                        style: Theme.of(context).textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                if (med.isPaused)
                                  Chip(
                                    label: Text(l10n.pausedBadge),
                                    visualDensity: VisualDensity.compact,
                                  ),
                              ],
                            ),
                            if (stock.isTracked) ...[
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: stock.isLowStock
                                      ? Theme.of(context).colorScheme.error.withValues(alpha: 0.2)
                                      : Theme.of(context)
                                          .colorScheme
                                          .surfaceContainerHighest
                                          .withValues(alpha: 0.5),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  l10n.remainingStock(
                                    '${formatQuantity(stock.currentQuantity ?? 0)} $unitText',
                                  ),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: stock.isLowStock
                                        ? Theme.of(context).colorScheme.error
                                        : null,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
