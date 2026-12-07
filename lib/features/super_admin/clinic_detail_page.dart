import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models.dart';
import '../../state/providers.dart';
import '../../widgets/credentials_dialog.dart';
import '../../widgets/ui.dart';

class ClinicDetailPage extends ConsumerWidget {
  const ClinicDetailPage({super.key, required this.clinicId});

  final String clinicId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(clinicStoreProvider);
    final clinic = store.clinicById(clinicId);
    if (clinic == null) {
      return const Center(child: Text('Clinic not found'));
    }
    final admins = store.staffOf(clinicId).where((u) => u.role == UserRole.clinicAdmin).toList();
    final staff = store.staffOf(clinicId);
    var flags = clinic.features;

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        PageHeader(
          title: clinic.name,
          subtitle: '${clinic.address}, ${clinic.city}, ${clinic.state} ${clinic.pincode}',
          action: OutlinedButton(onPressed: () => context.go('/super'), child: const Text('Back')),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            StatusPill(label: clinic.isActive ? 'Clinic active' : 'Clinic inactive', ok: clinic.isActive),
            Chip(label: Text('Reg. ${clinic.registrationNumber}')),
            Chip(label: Text(clinic.phone)),
            Chip(label: Text(clinic.email)),
          ],
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Activate / deactivate', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                SwitchListTile(
                  title: const Text('Clinic account'),
                  subtitle: const Text('Inactive clinics cannot sign in.'),
                  value: clinic.isActive,
                  onChanged: (v) => store.setClinicActive(clinic.id, v),
                ),
                for (final admin in admins)
                  SwitchListTile(
                    title: Text('Admin · ${admin.name}'),
                    subtitle: Text(admin.email),
                    value: admin.isActive,
                    onChanged: (v) => store.setUserActive(admin.id, v),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Share admin credentials', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 8),
                const Text(
                  'The clinic admin can sign in with email or phone, plus this password.',
                  style: TextStyle(color: AppColors.muted),
                ),
                for (final admin in admins)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(loginIds(admin)),
                    subtitle: Text('Password: ${admin.password}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Change credentials',
                          icon: const Icon(Icons.manage_accounts_outlined),
                          onPressed: () => showEditCredentialsDialog(context, ref, admin),
                        ),
                        IconButton(
                          icon: const Icon(Icons.copy),
                          onPressed: () => copyText(context, shareCredentials(admin), 'Credentials'),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(12, 12, 12, 0),
                  child: Text('Features', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                ),
                SwitchListTile(
                  title: const Text('Inventory'),
                  value: flags.inventory,
                  onChanged: (v) {
                    flags = flags.copyWith(inventory: v);
                    store.updateClinicFeatures(clinic.id, flags);
                  },
                ),
                SwitchListTile(
                  title: const Text('Appointments'),
                  value: flags.appointments,
                  onChanged: (v) {
                    flags = flags.copyWith(appointments: v);
                    store.updateClinicFeatures(clinic.id, flags);
                  },
                ),
                SwitchListTile(
                  title: const Text('Prescriptions'),
                  value: flags.prescriptions,
                  onChanged: (v) {
                    flags = flags.copyWith(prescriptions: v);
                    store.updateClinicFeatures(clinic.id, flags);
                  },
                ),
                SwitchListTile(
                  title: const Text('Patient history'),
                  value: flags.patientHistory,
                  onChanged: (v) {
                    flags = flags.copyWith(patientHistory: v);
                    store.updateClinicFeatures(clinic.id, flags);
                  },
                ),
                SwitchListTile(
                  title: const Text('Staff management'),
                  value: flags.staffManagement,
                  onChanged: (v) {
                    flags = flags.copyWith(staffManagement: v);
                    store.updateClinicFeatures(clinic.id, flags);
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('People in this clinic', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              ),
              for (final user in staff)
                ListTile(
                  title: Text(user.name),
                  subtitle: Text('${roleLabel(user.role)} · ${user.email}'),
                  trailing: StatusPill(label: user.isActive ? 'Active' : 'Inactive', ok: user.isActive),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
