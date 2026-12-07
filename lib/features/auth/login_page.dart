import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../models.dart';
import '../../state/providers.dart';
import '../../widgets/ui.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool obscure = true;
  bool loading = false;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    setState(() => loading = true);
    try {
      ref.read(clinicStoreProvider).login(email.text, password.text);
      if (!mounted) return;
      final role = ref.read(clinicStoreProvider).currentUser?.role;
      context.go(role == UserRole.superAdmin ? '/super' : '/app');
    } on AppException catch (e) {
      if (mounted) showSnack(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    final form = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 32, 28, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Sign in', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              const Text('Sign in with email or phone number, plus password.', style: TextStyle(color: AppColors.muted)),
              const SizedBox(height: 24),
              TextField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Email or phone number',
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: password,
                obscureText: obscure,
                onSubmitted: (_) => submit(),
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => obscure = !obscure),
                    icon: Icon(obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: loading ? null : submit,
                child: Text(loading ? 'Signing in…' : 'Continue'),
              ),
            ],
          ),
        ),
      ),
    );

    final brand = Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(28, 36, 28, 36),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.tealDark, Color(0xFF115E59), AppColors.teal],
        ),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.health_and_safety, color: Colors.white, size: 48),
          SizedBox(height: 18),
          Text('Clinic OS', style: TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w800)),
          SizedBox(height: 12),
          Text(
            'One SuperAdmin provisions clinics. Each clinic runs doctors, compounders, patients, appointments, and inventory from the same app — web and mobile.',
            style: TextStyle(color: Color(0xFFCCFBF1), height: 1.5, fontSize: 16),
          ),
        ],
      ),
    );

    if (!wide) {
      return Scaffold(
        body: ListView(
          children: [
            brand,
            Padding(padding: const EdgeInsets.all(20), child: form),
          ],
        ),
      );
    }

    return Scaffold(
      body: Row(
        children: [
          Expanded(child: brand),
          Expanded(
            child: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(32), child: form)),
          ),
        ],
      ),
    );
  }
}
