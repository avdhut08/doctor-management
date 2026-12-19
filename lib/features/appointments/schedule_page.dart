import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../models.dart';
import '../../state/providers.dart';
import '../../widgets/ui.dart';

class SchedulePage extends ConsumerStatefulWidget {
  const SchedulePage({super.key});

  @override
  ConsumerState<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends ConsumerState<SchedulePage> {
  String? patientId;
  String? doctorId;
  String? assignedTo;
  DateTime when = DateTime.now().add(const Duration(hours: 1));
  final notes = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    patientId ??= GoRouterState.of(context).uri.queryParameters['patientId'];
  }

  @override
  void dispose() {
    notes.dispose();
    super.dispose();
  }

  Future<void> pickWhen() async {
    final date = await showDatePicker(
      context: context,
      initialDate: when,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(when));
    if (time == null) return;
    setState(() => when = DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }

  void save() {
    if (patientId == null || doctorId == null) {
      showSnack(context, 'Choose patient and doctor', error: true);
      return;
    }
    try {
      final store = ref.read(clinicStoreProvider);
      final clinicId = store.currentClinic?.id;
      if (clinicId == null) return;
      final atThisClinic = store.staffOf(clinicId).any((s) => s.id == assignedTo);
      store.scheduleAppointment(
        patientId: patientId!,
        doctorId: doctorId!,
        assignedTo: atThisClinic ? assignedTo : null,
        scheduledAt: when,
        notes: notes.text,
      );
      if (!mounted) return;
      showSnack(context, 'Appointment scheduled');
      context.go('/app/appointments');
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
    final doctors = store.doctorsOf(clinicId);
    final staff = store.staffOf(clinicId);

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        PageHeader(
          title: 'Schedule appointment',
          subtitle:
              'Booking at ${store.currentClinic?.name ?? 'this clinic'}. Patients and doctors listed here belong to this location only.',
          action: OutlinedButton(onPressed: () => context.go('/app/appointments'), child: const Text('Cancel')),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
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
                DropdownButtonFormField<String>(
                  value: doctors.any((d) => d.id == doctorId) ? doctorId : null,
                  decoration: const InputDecoration(labelText: 'Doctor'),
                  items: doctors.map((d) => DropdownMenuItem(value: d.id, child: Text(d.name))).toList(),
                  onChanged: (v) => setState(() => doctorId = v),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: assignedTo != null && staff.any((s) => s.id == assignedTo) ? assignedTo : '',
                  decoration: const InputDecoration(labelText: 'Assign to employee (optional)'),
                  items: [
                    const DropdownMenuItem(value: '', child: Text('Unassigned')),
                    ...staff.map((s) => DropdownMenuItem(value: s.id, child: Text('${s.name} · ${roleLabel(s.role)}'))),
                  ],
                  onChanged: (v) => setState(() => assignedTo = (v == null || v.isEmpty) ? null : v),
                ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Date & time'),
                  subtitle: Text(dateTime(when)),
                  trailing: OutlinedButton(onPressed: pickWhen, child: const Text('Pick')),
                ),
                TextField(
                  controller: notes,
                  decoration: const InputDecoration(labelText: 'Notes'),
                ),
                const SizedBox(height: 20),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton(onPressed: save, child: const Text('Save appointment')),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
