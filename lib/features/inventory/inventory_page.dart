import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../state/providers.dart';
import '../../widgets/ui.dart';

class InventoryPage extends ConsumerWidget {
  const InventoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(clinicStoreProvider);
    final clinicId = store.currentClinic?.id;
    if (clinicId == null) return const SizedBox.shrink();
    final items = store.inventoryOf(clinicId);
    final low = store.lowStockOf(clinicId);

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        PageHeader(
          title: 'Inventory',
          subtitle:
              'Stock at ${store.currentClinic?.name ?? 'this clinic'} only. Prescribing from this list does not change other locations.',
          action: store.canManageInventory
              ? FilledButton.icon(
                  onPressed: () => context.go('/app/inventory/new'),
                  icon: const Icon(Icons.add),
                  label: const Text('Add item'),
                )
              : null,
        ),
        if (low.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: AlertBanner(
              message: low.any((i) => i.isOut)
                  ? 'Out-of-stock items are blocked for prescription. Restock or use a medical store.'
                  : 'Some items are at or below the minimum threshold.',
            ),
          ),
        Card(
          child: items.isEmpty
              ? const EmptyView(
                  icon: Icons.inventory_2_outlined,
                  title: 'No stock yet',
                  subtitle: 'Add medicines and equipment for this clinic.',
                )
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('Item')),
                      DataColumn(label: Text('SKU')),
                      DataColumn(label: Text('Qty')),
                      DataColumn(label: Text('Min')),
                      DataColumn(label: Text('Price')),
                      DataColumn(label: Text('Status')),
                      DataColumn(label: Text('')),
                    ],
                    rows: [
                      for (final item in items)
                        DataRow(
                          color: WidgetStatePropertyAll(
                            item.isOut
                                ? AppColors.dangerSoft
                                : item.isLow
                                    ? AppColors.warnSoft
                                    : null,
                          ),
                          cells: [
                            DataCell(Text('${item.name}\n${categoryLabel(item.category)} · ${item.unit}')),
                            DataCell(Text(item.sku)),
                            DataCell(Text('${item.quantity}')),
                            DataCell(Text('${item.minStock}')),
                            DataCell(Text(inr(item.price))),
                            DataCell(
                              StatusPill(
                                label: item.isOut
                                    ? 'Out of stock'
                                    : item.isLow
                                        ? 'Low stock'
                                        : 'In stock',
                                ok: !item.isLow,
                                warn: item.isLow && !item.isOut,
                              ),
                            ),
                            DataCell(
                              store.canManageInventory
                                  ? TextButton(
                                      onPressed: () async {
                                        final qty = await _askQty(context);
                                        if (qty != null) store.restock(item.id, qty);
                                      },
                                      child: const Text('Restock'),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}

Future<int?> _askQty(BuildContext context) async {
  final controller = TextEditingController(text: '10');
  return showDialog<int>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Restock quantity'),
      content: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(labelText: 'Add units'),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: () => Navigator.pop(context, int.tryParse(controller.text.trim())),
          child: const Text('Add'),
        ),
      ],
    ),
  );
}
