import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../state/providers.dart';
import '../../widgets/ui.dart';

class PatientHistoryPage extends ConsumerWidget {
  const PatientHistoryPage({super.key, required this.patientId});

  final String patientId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(clinicStoreProvider);
    final patient = store.patientById(patientId);
    if (patient == null) return const Center(child: Text('Patient not found'));
    final history = store.historyOf(patient.id);
    final visits = store.appointments.where((a) => a.patientId == patient.id).toList()
      ..sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        PageHeader(
          title: patient.name,
          subtitle: '${patient.mobile} · ${patient.age}y · ${genderLabel(patient.gender)} · ${patient.bloodGroup ?? 'Blood group n/a'}',
          action: Wrap(
            spacing: 8,
            children: [
              if (store.canSchedule)
                OutlinedButton(
                  onPressed: () => context.go('/app/appointments/new?patientId=${patient.id}'),
                  child: const Text('Schedule'),
                ),
              if (store.canDiagnose)
                FilledButton(
                  onPressed: () => context.go('/app/diagnose?patientId=${patient.id}'),
                  child: const Text('Diagnose'),
                ),
            ],
          ),
        ),
        if (!store.flags.patientHistory)
          const AlertBanner(message: 'Patient history is disabled for this clinic by SuperAdmin.')
        else ...[
          Text('Diagnoses & prescriptions', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          if (history.isEmpty)
            const Card(
              child: EmptyView(
                icon: Icons.history,
                title: 'No clinical history yet',
                subtitle: 'When a doctor diagnoses this patient, visits appear here.',
              ),
            )
          else
            for (final dx in history)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(dx.disease, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      const SizedBox(height: 4),
                      Text(
                        '${dateTime(dx.createdAt)} · ${store.userById(dx.doctorId)?.name ?? 'Doctor'}',
                        style: const TextStyle(color: AppColors.muted),
                      ),
                      const SizedBox(height: 8),
                      Text('Remedies: ${dx.remedies}'),
                      if (dx.notes != null && dx.notes!.isNotEmpty) Text('Notes: ${dx.notes}'),
                      const SizedBox(height: 8),
                      for (final line in dx.lines)
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            line.source.name == 'inventory' ? Icons.inventory_2_outlined : Icons.storefront_outlined,
                          ),
                          title: Text(line.medicineName),
                          subtitle: Text('${line.dosage} · ${line.duration} · qty ${line.quantity} · ${sourceLabel(line.source)}'),
                        ),
                    ],
                  ),
                ),
              ),
          const SizedBox(height: 20),
          Text('Appointments', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                for (final a in visits)
                  ListTile(
                    title: Text(dateTime(a.scheduledAt)),
                    subtitle: Text('${appointmentLabel(a.status)} · ${a.notes ?? ''}'),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
