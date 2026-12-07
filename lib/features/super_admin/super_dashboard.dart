import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models.dart';
import '../../state/providers.dart';
import '../../widgets/ui.dart';

class SuperDashboard extends ConsumerWidget {
  const SuperDashboard({super.key, this.listOnly = false});

  final bool listOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(clinicStoreProvider);
    final active = store.clinics.where((c) => c.isActive).length;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        PageHeader(
          title: listOnly ? 'Clinics' : 'Platform overview',
          subtitle: 'Create clinics, issue admin credentials, toggle features, and activate accounts.',
          action: FilledButton.icon(
            onPressed: () => context.go('/super/clinics/new'),
            icon: const Icon(Icons.add),
            label: const Text('New clinic'),
          ),
        ),
        if (!listOnly) ...[
          ResponsiveGrid(
            children: [
              StatCard(label: 'Clinics', value: '${store.clinics.length}', icon: Icons.local_hospital_outlined),
              StatCard(label: 'Active', value: '$active', icon: Icons.check_circle_outline, tone: AppColors.ok),
              StatCard(
                label: 'Inactive',
                value: '${store.clinics.length - active}',
                icon: Icons.pause_circle_outline,
                tone: AppColors.warn,
              ),
              StatCard(
                label: 'Clinic admins',
                value: '${store.users.where((u) => u.role == UserRole.clinicAdmin).length}',
                icon: Icons.admin_panel_settings_outlined,
              ),
            ],
          ),
          const SizedBox(height: 24),
        ],
        Card(
          child: Column(
            children: [
              for (final clinic in store.clinics)
                ListTile(
                  onTap: () => context.go('/super/clinics/${clinic.id}'),
                  leading: CircleAvatar(
                    backgroundColor: AppColors.tealSoft,
                    foregroundColor: AppColors.tealDark,
                    child: Text(initials(clinic.name)),
                  ),
                  title: Text(clinic.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${clinic.city}, ${clinic.state} · ${clinic.email}'),
                  trailing: Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      StatusPill(label: clinic.isActive ? 'Active' : 'Inactive', ok: clinic.isActive),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () async {
              await store.resetDemo();
              if (context.mounted) showSnack(context, 'Demo data restored. Sign in again.');
            },
            child: const Text('Reset demo data'),
          ),
        ),
      ],
    );
  }
}
