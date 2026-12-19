import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models.dart';
import '../../state/providers.dart';
import '../../widgets/ui.dart';

class ClinicDashboard extends ConsumerWidget {
  const ClinicDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(clinicStoreProvider);
    final clinic = store.currentClinic;
    if (clinic == null) return const Center(child: Text('No clinic'));
    final today = DateTime.now();
    final todays = store.appointmentsOf(clinic.id).where((a) {
      return a.scheduledAt.year == today.year &&
          a.scheduledAt.month == today.month &&
          a.scheduledAt.day == today.day &&
          a.status == AppointmentStatus.scheduled;
    }).toList();
    final low = store.lowStockOf(clinic.id);

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        PageHeader(
          title: 'Good day, ${store.currentUser?.name.split(' ').first ?? ''}',
          subtitle:
              '${clinic.name} · ${roleLabel(store.currentUser!.role)}. Patients, staff, and inventory are only for the clinic selected in the header.',
        ),
        if (low.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: AlertBanner(
              message: '${low.length} inventory item${low.length == 1 ? '' : 's'} at or below min stock, including out-of-stock medicines.',
              actionLabel: 'Inventory',
              action: () => context.go('/app/inventory'),
            ),
          ),
        ResponsiveGrid(
          children: [
            StatCard(
              label: 'Patients',
              value: '${store.patientsOf(clinic.id).length}',
              icon: Icons.groups_outlined,
            ),
            StatCard(
              label: "Today's appointments",
              value: '${todays.length}',
              icon: Icons.event_outlined,
            ),
            StatCard(
              label: 'Staff',
              value: '${store.staffOf(clinic.id).length}',
              icon: Icons.badge_outlined,
            ),
            if (store.flags.inventory)
              StatCard(
                label: 'Low / out of stock',
                value: '${low.length}',
                icon: Icons.inventory_2_outlined,
                tone: low.isEmpty ? AppColors.ok : AppColors.warn,
              ),
          ],
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (store.canRegisterPatient)
              FilledButton.icon(
                onPressed: () => context.go('/app/patients/new'),
                icon: const Icon(Icons.person_add_alt),
                label: const Text('Register patient'),
              ),
            if (store.canSchedule)
              OutlinedButton.icon(
                onPressed: () => context.go('/app/appointments/new'),
                icon: const Icon(Icons.event_available),
                label: const Text('Schedule appointment'),
              ),
            if (store.canDiagnose)
              OutlinedButton.icon(
                onPressed: () => context.go('/app/diagnose'),
                icon: const Icon(Icons.medical_services_outlined),
                label: const Text('Diagnose & prescribe'),
              ),
            if (store.canManageStaff)
              OutlinedButton.icon(
                onPressed: () => context.go('/app/staff'),
                icon: const Icon(Icons.badge_outlined),
                label: const Text('Staff profiles'),
              ),
            if (store.canAddLocation)
              OutlinedButton.icon(
                onPressed: () => context.go('/app/locations/new'),
                icon: const Icon(Icons.add_business_outlined),
                label: const Text('Add location'),
              ),
          ],
        ),
        const SizedBox(height: 24),
        Text("Today's appointments", style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Card(
          child: todays.isEmpty
              ? const EmptyView(
                  icon: Icons.event_busy,
                  title: 'No visits scheduled today',
                  subtitle: 'Compounder or assigned staff can book the next slot.',
                )
              : Column(
                  children: [
                    for (final a in todays)
                      ListTile(
                        title: Text(store.patientById(a.patientId)?.name ?? 'Patient'),
                        subtitle: Text(
                          '${timeOf(a.scheduledAt)} · Dr. ${store.userById(a.doctorId)?.name ?? ''} · ${a.notes ?? 'No notes'}',
                        ),
                        trailing: store.canDiagnose
                            ? TextButton(
                                onPressed: () => context.go('/app/diagnose?patientId=${a.patientId}'),
                                child: const Text('Diagnose'),
                              )
                            : StatusPill(label: appointmentLabel(a.status), ok: true),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
