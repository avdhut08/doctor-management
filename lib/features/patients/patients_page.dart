import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../state/providers.dart';
import '../../widgets/ui.dart';

class PatientsPage extends ConsumerStatefulWidget {
  const PatientsPage({super.key});

  @override
  ConsumerState<PatientsPage> createState() => _PatientsPageState();
}

class _PatientsPageState extends ConsumerState<PatientsPage> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(clinicStoreProvider);
    final clinicId = store.currentClinic?.id;
    if (clinicId == null) return const SizedBox.shrink();
    final list = store.patientsOf(clinicId).where((p) {
      if (query.trim().isEmpty) return true;
      final q = query.toLowerCase();
      return p.name.toLowerCase().contains(q) || p.mobile.contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        PageHeader(
          title: 'Patients',
          subtitle:
              'Patients at ${store.currentClinic?.name ?? 'this clinic'} only. Switch clinic in the header to work on another location.',
          action: store.canRegisterPatient
              ? FilledButton.icon(
                  onPressed: () => context.go('/app/patients/new'),
                  icon: const Icon(Icons.person_add_alt),
                  label: const Text('Register'),
                )
              : null,
        ),
        TextField(
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: 'Search name or mobile',
          ),
          onChanged: (v) => setState(() => query = v),
        ),
        const SizedBox(height: 16),
        Card(
          child: list.isEmpty
              ? const EmptyView(
                  icon: Icons.groups_outlined,
                  title: 'No patients match',
                  subtitle: 'Register with a 10-digit mobile number to start the history.',
                )
              : Column(
                  children: [
                    for (final p in list)
                      ListTile(
                        onTap: () => context.go('/app/patients/${p.id}'),
                        leading: CircleAvatar(child: Text(initials(p.name))),
                        title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text('${p.mobile} · ${p.age}y · ${genderLabel(p.gender)}'),
                        trailing: const Icon(Icons.chevron_right),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
