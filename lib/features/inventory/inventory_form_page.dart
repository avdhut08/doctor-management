import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models.dart';
import '../../state/providers.dart';
import '../../widgets/ui.dart';

class InventoryFormPage extends ConsumerStatefulWidget {
  const InventoryFormPage({super.key});

  @override
  ConsumerState<InventoryFormPage> createState() => _InventoryFormPageState();
}

class _InventoryFormPageState extends ConsumerState<InventoryFormPage> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final sku = TextEditingController();
  final qty = TextEditingController(text: '0');
  final min = TextEditingController(text: '10');
  final unit = TextEditingController(text: 'strips');
  final price = TextEditingController();
  InventoryCategory category = InventoryCategory.medicine;

  @override
  void dispose() {
    name.dispose();
    sku.dispose();
    qty.dispose();
    min.dispose();
    unit.dispose();
    price.dispose();
    super.dispose();
  }

  void save() {
    if (!form.currentState!.validate()) return;
    try {
      ref.read(clinicStoreProvider).addInventory(
            name: name.text,
            category: category,
            sku: sku.text,
            quantity: int.parse(qty.text.trim()),
            minStock: int.parse(min.text.trim()),
            unit: unit.text,
            price: double.parse(price.text.trim()),
          );
      if (!mounted) return;
      showSnack(context, 'Item added');
      context.go('/app/inventory');
    } on AppException catch (e) {
      showSnack(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: form,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          PageHeader(
            title: 'Add inventory',
            subtitle: 'Set a minimum so the portal warns before the item runs out.',
            action: OutlinedButton(onPressed: () => context.go('/app/inventory'), child: const Text('Cancel')),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  TextFormField(
                    controller: name,
                    decoration: const InputDecoration(labelText: 'Name'),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<InventoryCategory>(
                    value: category,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: InventoryCategory.values
                        .map((c) => DropdownMenuItem(value: c, child: Text(c.name)))
                        .toList(),
                    onChanged: (v) => setState(() => category = v ?? category),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: sku,
                    decoration: const InputDecoration(labelText: 'SKU'),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: qty,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Quantity'),
                    validator: (v) => int.tryParse(v ?? '') == null ? 'Number' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: min,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Min stock (alert threshold)'),
                    validator: (v) => int.tryParse(v ?? '') == null ? 'Number' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: unit,
                    decoration: const InputDecoration(labelText: 'Unit (strips, pcs, bottles)'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: price,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Unit price (₹)'),
                    validator: (v) => double.tryParse(v ?? '') == null ? 'Number' : null,
                  ),
                  const SizedBox(height: 20),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton(onPressed: save, child: const Text('Save item')),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
