import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../models.dart';
import '../../state/providers.dart';
import '../../widgets/ui.dart';

class ClinicFormPage extends ConsumerStatefulWidget {
  const ClinicFormPage({super.key});

  @override
  ConsumerState<ClinicFormPage> createState() => _ClinicFormPageState();
}

class _ClinicFormPageState extends ConsumerState<ClinicFormPage> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final registration = TextEditingController();
  final phone = TextEditingController();
  final email = TextEditingController();
  final address = TextEditingController();
  final city = TextEditingController();
  final state = TextEditingController();
  final pincode = TextEditingController();
  final adminName = TextEditingController();
  final adminEmail = TextEditingController();
  final adminPhone = TextEditingController();
  FeatureFlags flags = const FeatureFlags();
  bool saving = false;

  @override
  void dispose() {
    name.dispose();
    registration.dispose();
    phone.dispose();
    email.dispose();
    address.dispose();
    city.dispose();
    state.dispose();
    pincode.dispose();
    adminName.dispose();
    adminEmail.dispose();
    adminPhone.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    setState(() => saving = true);
    try {
      final created = ref.read(clinicStoreProvider).createClinic(
            name: name.text,
            registrationNumber: registration.text,
            phone: phone.text,
            email: email.text,
            address: address.text,
            city: city.text,
            state: state.text,
            pincode: pincode.text,
            adminName: adminName.text,
            adminEmail: adminEmail.text,
            adminPhone: adminPhone.text,
            features: flags,
          );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Share admin credentials'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${created.clinic.name} is live. Send these to ${created.admin.name}.'),
              const SizedBox(height: 12),
              SelectableText('Email: ${created.admin.email}'),
              SelectableText('Password: ${created.password}'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                copyText(
                  context,
                  'Clinic: ${created.clinic.name}\nEmail: ${created.admin.email}\nPassword: ${created.password}',
                  'Credentials',
                );
              },
              child: const Text('Copy'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Done'),
            ),
          ],
        ),
      );
      if (mounted) context.go('/super/clinics/${created.clinic.id}');
    } on AppException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => saving = false);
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
            title: 'Create clinic',
            subtitle: 'Clinic details, admin account, and feature access in one step.',
            action: OutlinedButton(onPressed: () => context.go('/super'), child: const Text('Cancel')),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Clinic details', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 16),
                  _field(name, 'Clinic name'),
                  _field(registration, 'Registration / license number'),
                  _field(phone, 'Phone'),
                  _field(email, 'Clinic email'),
                  _field(address, 'Address'),
                  _field(city, 'City'),
                  _field(state, 'State'),
                  _field(pincode, 'Pincode'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Clinic admin', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 8),
                  const Text(
                    'Credentials are generated after save so you can share them with the admin.',
                    style: TextStyle(color: AppColors.muted),
                  ),
                  const SizedBox(height: 16),
                  _field(adminName, 'Admin full name'),
                  _field(adminEmail, 'Admin email'),
                  _field(adminPhone, 'Admin phone'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Features this clinic can use', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  SwitchListTile(
                    title: const Text('Inventory'),
                    subtitle: const Text('Medicines, equipment, low-stock alerts, prescribe from stock'),
                    value: flags.inventory,
                    onChanged: (v) => setState(() => flags = flags.copyWith(inventory: v)),
                  ),
                  SwitchListTile(
                    title: const Text('Appointments'),
                    value: flags.appointments,
                    onChanged: (v) => setState(() => flags = flags.copyWith(appointments: v)),
                  ),
                  SwitchListTile(
                    title: const Text('Prescriptions'),
                    value: flags.prescriptions,
                    onChanged: (v) => setState(() => flags = flags.copyWith(prescriptions: v)),
                  ),
                  SwitchListTile(
                    title: const Text('Patient history'),
                    value: flags.patientHistory,
                    onChanged: (v) => setState(() => flags = flags.copyWith(patientHistory: v)),
                  ),
                  SwitchListTile(
                    title: const Text('Staff management'),
                    subtitle: const Text('Doctor/admin can create compounder and assistant profiles'),
                    value: flags.staffManagement,
                    onChanged: (v) => setState(() => flags = flags.copyWith(staffManagement: v)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton(
              onPressed: saving ? null : save,
              child: Text(saving ? 'Creating…' : 'Create clinic & admin'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(TextEditingController c, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        decoration: InputDecoration(labelText: label),
        validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
      ),
    );
  }
}
