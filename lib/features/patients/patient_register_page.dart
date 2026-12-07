import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models.dart';
import '../../state/providers.dart';
import '../../widgets/ui.dart';

class PatientRegisterPage extends ConsumerStatefulWidget {
  const PatientRegisterPage({super.key});

  @override
  ConsumerState<PatientRegisterPage> createState() => _PatientRegisterPageState();
}

class _PatientRegisterPageState extends ConsumerState<PatientRegisterPage> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final mobile = TextEditingController();
  final age = TextEditingController();
  final address = TextEditingController();
  final blood = TextEditingController();
  Gender gender = Gender.female;

  @override
  void dispose() {
    name.dispose();
    mobile.dispose();
    age.dispose();
    address.dispose();
    blood.dispose();
    super.dispose();
  }

  void save() {
    if (!form.currentState!.validate()) return;
    try {
      final patient = ref.read(clinicStoreProvider).registerPatient(
            name: name.text,
            mobile: mobile.text,
            age: int.parse(age.text.trim()),
            gender: gender,
            address: address.text,
            bloodGroup: blood.text,
          );
      if (!mounted) return;
      showSnack(context, '${patient.name} registered');
      context.go('/app/patients/${patient.id}');
    } on AppException catch (e) {
      showSnack(context, e.message, error: true);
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
            title: 'Register patient',
            subtitle: 'Mobile number is unique per clinic.',
            action: OutlinedButton(onPressed: () => context.go('/app/patients'), child: const Text('Cancel')),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  TextFormField(
                    controller: name,
                    decoration: const InputDecoration(labelText: 'Full name'),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: mobile,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'Mobile number'),
                    validator: (v) {
                      final d = (v ?? '').replaceAll(RegExp(r'\D'), '');
                      return d.length == 10 ? null : 'Enter 10 digits';
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: age,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Age'),
                    validator: (v) => int.tryParse(v ?? '') == null ? 'Enter age' : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<Gender>(
                    value: gender,
                    decoration: const InputDecoration(labelText: 'Gender'),
                    items: Gender.values
                        .map((g) => DropdownMenuItem(value: g, child: Text(g.name)))
                        .toList(),
                    onChanged: (v) => setState(() => gender = v ?? gender),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: address,
                    decoration: const InputDecoration(labelText: 'Address'),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: blood,
                    decoration: const InputDecoration(labelText: 'Blood group (optional)'),
                  ),
                  const SizedBox(height: 20),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton(onPressed: save, child: const Text('Save patient')),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
