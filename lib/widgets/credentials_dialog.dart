import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/format.dart';
import '../models.dart';
import '../state/providers.dart';
import 'ui.dart';

Future<void> showEditCredentialsDialog(BuildContext context, WidgetRef ref, AppUser user) async {
  final name = TextEditingController(text: user.name);
  final email = TextEditingController(text: user.email);
  final phone = TextEditingController(text: user.phone);
  final password = TextEditingController();
  final form = GlobalKey<FormState>();

  final updated = await showDialog<AppUser>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text('Change credentials · ${user.name}'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Email or phone can be used as login. Leave password blank to keep the current one.',
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Full name'),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Login email'),
                  validator: (v) {
                    final e = v?.trim() ?? '';
                    final p = phone.text.replaceAll(RegExp(r'\D'), '');
                    if (e.isEmpty && p.isEmpty) return 'Email or phone is required';
                    if (e.isNotEmpty && !e.contains('@')) return 'Enter a valid email';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Login phone'),
                  validator: (v) {
                    final p = (v ?? '').replaceAll(RegExp(r'\D'), '');
                    final e = email.text.trim();
                    if (e.isEmpty && p.isEmpty) return 'Email or phone is required';
                    if (p.isNotEmpty && p.length != 10) return 'Enter a 10-digit phone';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: password,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'New password (optional)'),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return null;
                    if (v.trim().length < 8) return 'At least 8 characters';
                    return null;
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            if (!form.currentState!.validate()) return;
            try {
              final next = ref.read(clinicStoreProvider).updateCredentials(
                    userId: user.id,
                    name: name.text,
                    email: email.text,
                    phone: phone.text,
                    password: password.text,
                  );
              Navigator.pop(dialogContext, next);
            } on AppException catch (e) {
              showSnack(dialogContext, e.message, error: true);
            }
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );

  name.dispose();
  email.dispose();
  phone.dispose();
  password.dispose();

  if (updated != null && context.mounted) {
    showSnack(context, 'Updated. Share ${shareCredentials(updated)}');
  }
}
