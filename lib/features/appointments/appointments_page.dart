import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../models.dart';
import '../../state/providers.dart';
import '../../widgets/ui.dart';

class AppointmentsPage extends ConsumerWidget {
  const AppointmentsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(clinicStoreProvider);
    final clinicId = store.currentClinic?.id;
    if (clinicId == null) return const SizedBox.shrink();
    final list = store.appointmentsOf(clinicId).reversed.toList();

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        PageHeader(
          title: 'Appointments',
          subtitle:
              'Visits at ${store.currentClinic?.name ?? 'this clinic'} only. Switch clinic in the header to see another location.',
          action: store.canSchedule
              ? FilledButton.icon(
                  onPressed: () => context.go('/app/appointments/new'),
                  icon: const Icon(Icons.event_available),
                  label: const Text('Schedule'),
                )
              : null,
        ),
        Card(
          child: list.isEmpty
              ? const EmptyView(
                  icon: Icons.event_outlined,
                  title: 'No appointments',
                  subtitle: 'Schedule the first visit from a patient record.',
                )
              : Column(
                  children: [
                    for (final a in list)
                      ListTile(
                        title: Text(store.patientById(a.patientId)?.name ?? 'Patient'),
                        subtitle: Text(
                          '${dateTime(a.scheduledAt)} · ${store.userById(a.doctorId)?.name ?? ''} · assigned ${store.userById(a.assignedTo ?? '')?.name ?? 'doctor'}',
                        ),
                        trailing: PopupMenuButton<AppointmentStatus>(
                          onSelected: (status) => store.setAppointmentStatus(a.id, status),
                          itemBuilder: (context) => AppointmentStatus.values
                              .map((s) => PopupMenuItem(value: s, child: Text(appointmentLabel(s))))
                              .toList(),
                          child: StatusPill(
                            label: appointmentLabel(a.status),
                            ok: a.status == AppointmentStatus.completed || a.status == AppointmentStatus.scheduled,
                            warn: a.status == AppointmentStatus.scheduled,
                          ),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
