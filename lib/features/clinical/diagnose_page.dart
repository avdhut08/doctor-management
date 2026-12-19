import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../models.dart';
import '../../state/providers.dart';
import '../../widgets/ui.dart';

class _LineDraft {
  String? inventoryItemId;
  PrescriptionSource source = PrescriptionSource.inventory;
  final name = TextEditingController();
  final dosage = TextEditingController();
  final duration = TextEditingController(text: '3 days');
  final qty = TextEditingController(text: '1');
}

class DiagnosePage extends ConsumerStatefulWidget {
  const DiagnosePage({super.key, this.patientId});

  final String? patientId;

  @override
  ConsumerState<DiagnosePage> createState() => _DiagnosePageState();
}

class _DiagnosePageState extends ConsumerState<DiagnosePage> {
  String? patientId;
  final disease = TextEditingController();
  final remedies = TextEditingController();
  final notes = TextEditingController();
  final lines = <_LineDraft>[_LineDraft()];

  @override
  void initState() {
    super.initState();
    patientId = widget.patientId;
  }

  @override
  void dispose() {
    disease.dispose();
    remedies.dispose();
    notes.dispose();
    for (final l in lines) {
      l.name.dispose();
      l.dosage.dispose();
      l.duration.dispose();
      l.qty.dispose();
    }
    super.dispose();
  }

  void save() {
    if (patientId == null || disease.text.trim().isEmpty || remedies.text.trim().isEmpty) {
      showSnack(context, 'Patient, disease, and remedies are required', error: true);
      return;
    }
    final store = ref.read(clinicStoreProvider);
    final built = <PrescriptionLine>[];
    for (final draft in lines) {
      final qty = int.tryParse(draft.qty.text.trim()) ?? 0;
      if (qty <= 0) continue;
      if (draft.source == PrescriptionSource.inventory) {
        final item = draft.inventoryItemId == null ? null : store.itemById(draft.inventoryItemId!);
        if (item == null) {
          showSnack(context, 'Pick an inventory item or switch to medical store', error: true);
          return;
        }
        built.add(
          PrescriptionLine(
            medicineName: item.name,
            dosage: draft.dosage.text.trim(),
            duration: draft.duration.text.trim(),
            quantity: qty,
            source: PrescriptionSource.inventory,
            inventoryItemId: item.id,
          ),
        );
      } else {
        if (draft.name.text.trim().isEmpty) {
          showSnack(context, 'Enter the medical-store medicine name', error: true);
          return;
        }
        built.add(
          PrescriptionLine(
            medicineName: draft.name.text.trim(),
            dosage: draft.dosage.text.trim(),
            duration: draft.duration.text.trim(),
            quantity: qty,
            source: PrescriptionSource.medicalStore,
          ),
        );
      }
    }
    try {
      store.diagnose(
        patientId: patientId!,
        disease: disease.text,
        remedies: remedies.text,
        notes: notes.text,
        lines: built,
      );
      if (!mounted) return;
      showSnack(context, 'Diagnosis saved. Inventory updated for clinic-stock medicines.');
      context.go('/app/patients/$patientId');
    } on AppException catch (e) {
      showSnack(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(clinicStoreProvider);
    final clinicId = store.currentClinic?.id;
    if (clinicId == null) return const SizedBox.shrink();
    final patients = store.patientsOf(clinicId);
    final stock = store.inventoryOf(clinicId);

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        PageHeader(
          title: 'Diagnose & prescribe',
          subtitle:
              'For ${store.currentClinic?.name ?? 'this clinic'} only. Record disease and remedies. Prescribe from this location’s inventory or a medical store.',
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<String>(
                  value: patients.any((p) => p.id == patientId) ? patientId : null,
                  decoration: const InputDecoration(labelText: 'Patient'),
                  items: patients
                      .map((p) => DropdownMenuItem(value: p.id, child: Text('${p.name} · ${p.mobile}')))
                      .toList(),
                  onChanged: (v) => setState(() => patientId = v),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: disease,
                  decoration: const InputDecoration(labelText: 'Disease / diagnosis'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: remedies,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Remedies / advice'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notes,
                  decoration: const InputDecoration(labelText: 'Clinical notes (optional)'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Text('Medicines', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
            const Spacer(),
            TextButton.icon(
              onPressed: () => setState(() => lines.add(_LineDraft())),
              icon: const Icon(Icons.add),
              label: const Text('Add line'),
            ),
          ],
        ),
        for (var i = 0; i < lines.length; i++)
          _MedicineCard(
            draft: lines[i],
            stock: stock,
            inventoryEnabled: store.flags.inventory,
            onRemove: lines.length == 1 ? null : () => setState(() => lines.removeAt(i)),
            onChanged: () => setState(() {}),
          ),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton(onPressed: save, child: const Text('Save diagnosis')),
        ),
      ],
    );
  }
}

class _MedicineCard extends StatelessWidget {
  const _MedicineCard({
    required this.draft,
    required this.stock,
    required this.inventoryEnabled,
    required this.onRemove,
    required this.onChanged,
  });

  final _LineDraft draft;
  final List<InventoryItem> stock;
  final bool inventoryEnabled;
  final VoidCallback? onRemove;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final item = draft.inventoryItemId == null
        ? null
        : stock.where((s) => s.id == draft.inventoryItemId).firstOrNull;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: SegmentedButton<PrescriptionSource>(
                    segments: [
                      if (inventoryEnabled)
                        const ButtonSegment(
                          value: PrescriptionSource.inventory,
                          label: Text('Inventory'),
                          icon: Icon(Icons.inventory_2_outlined),
                        ),
                      const ButtonSegment(
                        value: PrescriptionSource.medicalStore,
                        label: Text('Medical store'),
                        icon: Icon(Icons.storefront_outlined),
                      ),
                    ],
                    selected: {
                      inventoryEnabled ? draft.source : PrescriptionSource.medicalStore,
                    },
                    onSelectionChanged: (s) {
                      draft.source = s.first;
                      onChanged();
                    },
                  ),
                ),
                if (onRemove != null)
                  IconButton(onPressed: onRemove, icon: const Icon(Icons.delete_outline)),
              ],
            ),
            const SizedBox(height: 12),
            if (draft.source == PrescriptionSource.inventory && inventoryEnabled)
              DropdownButtonFormField<String>(
                value: stock.any((s) => s.id == draft.inventoryItemId) ? draft.inventoryItemId : null,
                decoration: const InputDecoration(labelText: 'Stock item'),
                items: stock
                    .map(
                      (s) => DropdownMenuItem(
                        value: s.id,
                        enabled: !s.isOut,
                        child: Text(
                          '${s.name} · ${s.quantity} ${s.unit}${s.isOut ? ' (out of stock)' : s.isLow ? ' (low)' : ''}',
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  draft.inventoryItemId = v;
                  onChanged();
                },
              )
            else
              TextField(
                controller: draft.name,
                decoration: const InputDecoration(labelText: 'Medicine name (medical store)'),
              ),
            if (item != null && item.isLow)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    item.isOut
                        ? 'Out of stock — choose another item or medical store.'
                        : 'Low stock warning: ${item.quantity} ${item.unit} left (min ${item.minStock}).',
                    style: TextStyle(color: item.isOut ? AppColors.danger : AppColors.warn, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            const SizedBox(height: 12),
            TextField(controller: draft.dosage, decoration: const InputDecoration(labelText: 'Dosage')),
            const SizedBox(height: 12),
            TextField(controller: draft.duration, decoration: const InputDecoration(labelText: 'Duration')),
            const SizedBox(height: 12),
            TextField(
              controller: draft.qty,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Quantity to dispense'),
            ),
          ],
        ),
      ),
    );
  }
}
