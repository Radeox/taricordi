import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taricordi/domain/models.dart';
import 'package:taricordi/domain/schedule_models.dart';
import 'package:taricordi/l10n/generated/app_localizations.dart';
import 'package:taricordi/providers/app_providers.dart';
import 'package:taricordi/ui/screens/medicine_detail_screen.dart';
import 'package:taricordi/ui/screens/medicine_editor_screen.dart';
import 'package:taricordi/ui/theme/liquid_glass_theme.dart';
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
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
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
                      final isDark = Theme.of(context).brightness == Brightness.dark;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: InkWell(
                          key: const Key('health_warning_banner'),
                          onTap: () => ref.read(activeTabIndexProvider.notifier).state = 0,
                          borderRadius: GlassTokens.cardBorderRadius,
                          child: GlassSurface(
                            padding: const EdgeInsets.all(14),
                            tintColor: Theme.of(context)
                                .colorScheme
                                .error
                                .withValues(alpha: isDark ? 0.16 : 0.09),
                            child: Row(
                              children: [
                                GlassIconBadge(
                                  icon: Icons.notifications_off_rounded,
                                  color: Theme.of(context).colorScheme.error,
                                  size: 38,
                                  iconSize: 19,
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
                ],
              ),
            ),
          ),
          ...medicinesAsync.when(
            loading: () => const [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 110),
                sliver: SliverToBoxAdapter(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: CircularProgressIndicator(),
                    ),
                  ),
                ),
              ),
            ],
            error: (e, _) => [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
                sliver: SliverToBoxAdapter(child: Text('Error: $e')),
              ),
            ],
            data: (medicines) {
              if (medicines.isEmpty) {
                return [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
                    sliver: SliverToBoxAdapter(
                      child: GlassSurface(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            const Icon(Icons.medication_outlined, size: 42),
                            const SizedBox(height: 10),
                            Text(l10n.noMedicinesYet),
                          ],
                        ),
                      ),
                    ),
                  ),
                ];
              }

              return [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
                  sliver: SliverList.builder(
                    itemCount: medicines.length,
                    itemBuilder: (context, index) {
                      final item = medicines[index];
                      final stock = stockService.computeStockStatus(item, now: now);
                      return _MedicineListCard(
                        item: item,
                        stock: stock,
                      );
                    },
                  ),
                ),
              ];
            },
          ),
        ],
      ),
    );
  }
}

class _MedicineListCard extends StatelessWidget {
  const _MedicineListCard({
    required this.item,
    required this.stock,
  });

  final MedicineWithSlots item;
  final StockStatus stock;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final med = item.medicine;
    final unitText = localizedUnitLabel(l10n, med.unit, med.customUnitLabel);
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        key: Key('medicine_card_${med.id}'),
        borderRadius: GlassTokens.cardBorderRadius,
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
                  GlassIconBadge(icon: iconForMedicine(med.icon)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          med.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          formatScheduleSummary(l10n, item),
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  if (med.isPaused)
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.08),
                        borderRadius: GlassTokens.pillBorderRadius,
                        border: Border.all(
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.16),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        child: Text(
                          l10n.pausedBadge,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              if ((med.recipient != null && med.recipient!.trim().isNotEmpty) || stock.isTracked) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (med.recipient != null && med.recipient!.trim().isNotEmpty)
                      RecipientChip(
                        key: Key('medicine_recipient_chip_${med.id}'),
                        recipient: med.recipient,
                      ),
                    if (stock.isTracked)
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: stock.isLowStock
                              ? theme.colorScheme.error.withValues(alpha: 0.14)
                              : theme.colorScheme.onSurface.withValues(alpha: 0.06),
                          borderRadius: GlassTokens.pillBorderRadius,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          child: Text(
                            l10n.remainingStock(
                              '${formatQuantity(stock.currentQuantity ?? 0)} $unitText',
                            ),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: stock.isLowStock ? theme.colorScheme.error : null,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
