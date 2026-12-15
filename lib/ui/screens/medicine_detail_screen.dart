import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taricordi/domain/models.dart';
import 'package:taricordi/l10n/generated/app_localizations.dart';
import 'package:taricordi/providers/app_providers.dart';
import 'package:taricordi/ui/screens/medicine_editor_screen.dart';
import 'package:taricordi/ui/widgets/ambient_cloud_background.dart';
import 'package:taricordi/ui/widgets/glass_surface.dart';
import 'package:taricordi/ui/widgets/ui_helpers.dart';

class MedicineDetailScreen extends ConsumerWidget {
  const MedicineDetailScreen({
    super.key,
    required this.medicineId,
  });

  final int medicineId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final medicinesAsync = ref.watch(medicinesStreamProvider);
    final stockService = ref.watch(stockServiceProvider);
    final now = ref.read(clockProvider)();

    MedicineWithSlots? item;
    for (final m in medicinesAsync.valueOrNull ?? const <MedicineWithSlots>[]) {
      if (m.medicine.id == medicineId) {
        item = m;
        break;
      }
    }

    return AmbientCloudBackground(
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.medicineDetails),
          actions: [
            if (item != null)
              IconButton(
                key: const Key('detail_edit_button'),
                icon: const Icon(Icons.edit_rounded),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => MedicineEditorScreen(existing: item),
                    ),
                  );
                },
              ),
          ],
        ),
        body: item == null
            ? const Center(child: CircularProgressIndicator())
            : _buildContent(context, ref, l10n, item, stockService.computeStockStatus(item, now: now)),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    MedicineWithSlots item,
    dynamic stockStatus,
  ) {
    final med = item.medicine;
    final unitText = localizedUnitLabel(l10n, med.unit, med.customUnitLabel);

    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
      children: [
        GlassSurface(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              GlassIconBadge(
                icon: iconForMedicine(med.icon),
                size: 52,
                iconSize: 26,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      med.name,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    if (med.recipient != null && med.recipient!.trim().isNotEmpty) ...[
                      const SizedBox(height: 6),
                      RecipientChip(
                        key: const Key('detail_recipient_chip'),
                        recipient: med.recipient,
                      ),
                    ],
                    if (med.notes != null && med.notes!.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(med.notes!),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (med.trackStock)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GlassSurface(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(Icons.inventory_2_outlined),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.stockSection, style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text(
                          l10n.remainingStock('${formatQuantity(med.stockQuantity ?? 0)} $unitText'),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.tonal(
                    key: const Key('detail_refill_button'),
                    onPressed: () => _showRefillDialog(context, ref, med.id, med.name),
                    child: Text(l10n.refill),
                  ),
                ],
              ),
            ),
          ),
        GlassSurface(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.recurrenceLabel, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(formatScheduleSummary(l10n, item)),
            ],
          ),
        ),
        const SizedBox(height: 24),
        FilledButton.tonal(
          key: const Key('detail_pause_button'),
          onPressed: () async {
            final now = ref.read(clockProvider)();
            await ref.read(medicineRepositoryProvider).setPaused(med.id, !med.isPaused);
            await ref.read(reminderCoordinatorProvider).resyncNextAlarm(now: now);
          },
          child: Text(med.isPaused ? l10n.resumeReminders : l10n.pauseReminders),
        ),
        const SizedBox(height: 10),
        TextButton(
          key: const Key('detail_delete_button'),
          style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
          onPressed: () async {
            final confirmed = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text(l10n.deleteMedicineConfirmTitle),
                content: Text(l10n.deleteMedicineConfirmBody),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    child: Text(l10n.cancel),
                  ),
                  FilledButton(
                    key: const Key('confirm_delete_button'),
                    style: FilledButton.styleFrom(
                      backgroundColor: Theme.of(ctx).colorScheme.error,
                    ),
                    onPressed: () => Navigator.of(ctx).pop(true),
                    child: Text(l10n.delete),
                  ),
                ],
              ),
            );
            if (confirmed == true) {
              final now = ref.read(clockProvider)();
              await ref.read(medicineRepositoryProvider).deleteMedicine(med.id);
              await ref.read(reminderCoordinatorProvider).resyncNextAlarm(now: now);
              if (context.mounted) Navigator.of(context).pop();
            }
          },
          child: Text(l10n.delete),
        ),
      ],
    );
  }

  Future<void> _showRefillDialog(
    BuildContext context,
    WidgetRef ref,
    int medId,
    String medName,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final controller = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${l10n.refill}: $medName'),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: l10n.refillAmountLabel),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text(l10n.cancel)),
          FilledButton(
            onPressed: () async {
              final val = double.tryParse(controller.text.trim());
              if (val != null && val > 0) {
                await ref.read(stockServiceProvider).refillStock(medId, addedQuantity: val);
                if (ctx.mounted) Navigator.of(ctx).pop();
              }
            },
            child: Text(l10n.refill),
          ),
        ],
      ),
    );
    controller.dispose();
  }
}
