import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models.dart';
import '../../state/providers.dart';
import '../../widgets/ui.dart';

class LocationFormPage extends ConsumerStatefulWidget {
  const LocationFormPage({super.key});

  @override
  ConsumerState<LocationFormPage> createState() => _LocationFormPageState();
}

class _LocationFormPageState extends ConsumerState<LocationFormPage> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final registration = TextEditingController();
  final phone = TextEditingController();
  final email = TextEditingController();
  final address = TextEditingController();
  final city = TextEditingController();
  final state = TextEditingController();
  final pincode = TextEditingController();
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
    super.dispose();
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    setState(() => saving = true);
    try {
      final clinic = ref.read(clinicStoreProvider).addDoctorLocation(
            name: name.text,
            registrationNumber: registration.text,
            phone: phone.text,
            email: email.text,
            address: address.text,
            city: city.text,
            state: state.text,
            pincode: pincode.text,
          );
      if (!mounted) return;
      showSnack(context, '${clinic.name} added. You are now working in this location.');
      context.go('/app');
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
            title: 'Add clinic location',
            subtitle:
                'Same doctor login. Patients, staff, inventory, and appointments stay separate at each location.',
            action: OutlinedButton(onPressed: () => context.go('/app'), child: const Text('Cancel')),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Location details', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 16),
                  _field(name, 'Clinic name'),
                  _field(registration, 'Registration / license number'),
                  _field(phone, 'Phone'),
                  _field(email, 'Clinic email', keyboard: TextInputType.emailAddress),
                  _field(address, 'Address'),
                  _field(city, 'City'),
                  _field(state, 'State'),
                  _field(pincode, 'Pincode'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton(
              onPressed: saving ? null : save,
              child: Text(saving ? 'Adding…' : 'Add location'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(TextEditingController c, String label, {TextInputType? keyboard}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: c,
        keyboardType: keyboard,
        decoration: InputDecoration(labelText: label),
        validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
      ),
    );
  }
}
