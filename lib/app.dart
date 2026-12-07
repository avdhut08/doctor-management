import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router.dart';
import 'core/theme.dart';
import 'state/providers.dart';

class ClinicOsApp extends ConsumerWidget {
  const ClinicOsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(clinicStoreProvider);
    final router = ref.watch(routerProvider);
    if (!store.ready) {
      return MaterialApp(
        title: 'Clinic OS',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      );
    }
    return MaterialApp.router(
      title: 'Clinic OS',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      routerConfig: router,
    );
  }
}
