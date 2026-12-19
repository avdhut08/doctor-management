import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models.dart';
import '../../state/providers.dart';
import '../../widgets/credentials_dialog.dart';
import '../../widgets/ui.dart';

class StaffPage extends ConsumerStatefulWidget {
  const StaffPage({super.key});

  @override
  ConsumerState<StaffPage> createState() => _StaffPageState();
}

class _StaffPageState extends ConsumerState<StaffPage> {
  final name = TextEditingController();
  final email = TextEditingController();
  final phone = TextEditingController();
  final password = TextEditingController();
  UserRole role = UserRole.compounder;

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    phone.dispose();
    password.dispose();
    super.dispose();
  }

  void save() {
    try {
      final user = ref.read(clinicStoreProvider).createStaff(
            name: name.text,
            email: email.text,
            phone: phone.text,
            password: password.text,
            role: role,
          );
      name.clear();
      email.clear();
      phone.clear();
      password.clear();
      if (!mounted) return;
      showSnack(context, '${user.name} created. Share ${shareCredentials(user)}');
    } on AppException catch (e) {
      showSnack(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(clinicStoreProvider);
    final clinicId = store.currentClinic?.id;
    if (clinicId == null) return const SizedBox.shrink();
    final staff = store.staffOf(clinicId);
    final creatorIsDoctor = store.currentUser?.role == UserRole.doctor;
    final roles = [
      UserRole.compounder,
      UserRole.assistantDoctor,
      UserRole.staff,
      if (!creatorIsDoctor) UserRole.doctor,
    ];

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        PageHeader(
          title: 'Staff profiles',
          subtitle:
              'Employees belong to ${store.currentClinic?.name ?? 'this location'} only. Switch clinic to manage another location.',
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Create employee', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 8),
                const Text(
                  'Password is required. Email or phone (or both) is used as login.',
                  style: TextStyle(color: AppColors.muted, fontSize: 13),
                ),
                const SizedBox(height: 12),
                TextField(controller: name, decoration: const InputDecoration(labelText: 'Full name')),
                const SizedBox(height: 12),
                TextField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Login email (optional if phone is set)'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Login phone (optional if email is set)'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: password,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Password (required)'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<UserRole>(
                  value: role,
                  decoration: const InputDecoration(labelText: 'Role'),
                  items: roles.map((r) => DropdownMenuItem(value: r, child: Text(roleLabel(r)))).toList(),
                  onChanged: (v) => setState(() => role = v ?? role),
                ),
                const SizedBox(height: 16),
                FilledButton(onPressed: save, child: const Text('Create & share credentials')),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: [
              for (final user in staff)
                ListTile(
                  leading: CircleAvatar(child: Text(initials(user.name))),
                  title: Text(user.name),
                  subtitle: Text('${roleLabel(user.role)} · ${loginIds(user)}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (store.canEditCredentials(user))
                        IconButton(
                          tooltip: 'Change credentials',
                          onPressed: () => showEditCredentialsDialog(context, ref, user),
                          icon: const Icon(Icons.manage_accounts_outlined),
                        ),
                      StatusPill(label: user.isActive ? 'Active' : 'Inactive', ok: user.isActive),
                      if (store.currentUser?.role == UserRole.clinicAdmin && user.role != UserRole.clinicAdmin)
                        Switch(
                          value: user.isActive,
                          onChanged: (v) => store.setUserActive(user.id, v),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
