import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models.dart';
import '../state/clinic_store.dart';
import '../state/providers.dart';

class NavItem {
  const NavItem(this.path, this.label, this.icon);
  final String path;
  final String label;
  final IconData icon;
}

List<NavItem> navFor(WidgetRef ref) {
  final store = ref.watch(clinicStoreProvider);
  final user = store.currentUser;
  if (user == null) return [];
  if (user.role == UserRole.superAdmin) {
    return const [
      NavItem('/super', 'Overview', Icons.dashboard_outlined),
      NavItem('/super/clinics', 'Clinics', Icons.local_hospital_outlined),
    ];
  }
  final items = <NavItem>[
    const NavItem('/app', 'Overview', Icons.dashboard_outlined),
    const NavItem('/app/patients', 'Patients', Icons.groups_outlined),
  ];
  if (store.flags.appointments) {
    items.add(const NavItem('/app/appointments', 'Appointments', Icons.event_outlined));
  }
  if (store.flags.inventory) {
    items.add(const NavItem('/app/inventory', 'Inventory', Icons.inventory_2_outlined));
  }
  if (store.canDiagnose) {
    items.add(const NavItem('/app/diagnose', 'Diagnose', Icons.medical_services_outlined));
  }
  if (store.canManageStaff) {
    items.add(const NavItem('/app/staff', 'Staff', Icons.badge_outlined));
  }
  return items;
}

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(clinicStoreProvider);
    final user = store.currentUser;
    final items = navFor(ref);
    final location = GoRouterState.of(context).uri.path;
    final selected = items.indexWhere((n) => location == n.path || (n.path != '/app' && n.path != '/super' && location.startsWith(n.path)));
    final index = selected < 0 ? 0 : selected;
    final low = store.currentClinic == null ? 0 : store.lowStockOf(store.currentClinic!.id).length;
    final wide = isWide(context);

    final rail = NavigationRail(
      selectedIndex: index,
      onDestinationSelected: (i) => context.go(items[i].path),
      extended: MediaQuery.sizeOf(context).width >= 1180,
      backgroundColor: AppColors.tealDark,
      selectedIconTheme: const IconThemeData(color: Colors.white),
      unselectedIconTheme: const IconThemeData(color: Color(0xFF99F6E4)),
      selectedLabelTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
      unselectedLabelTextStyle: const TextStyle(color: Color(0xFF99F6E4)),
      leading: Padding(
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Column(
          children: [
            const CircleAvatar(
              backgroundColor: AppColors.teal,
              child: Icon(Icons.health_and_safety, color: Colors.white),
            ),
            if (MediaQuery.sizeOf(context).width >= 1180) ...[
              const SizedBox(height: 10),
              const Text('Clinic OS', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
            ],
          ],
        ),
      ),
      destinations: [
        for (final item in items)
          NavigationRailDestination(
            icon: Badge(
              isLabelVisible: item.path.contains('inventory') && low > 0,
              label: Text('$low'),
              child: Icon(item.icon),
            ),
            label: Text(item.label),
          ),
      ],
    );

    final bar = AppBar(
      toolbarHeight: user?.role == UserRole.superAdmin ? kToolbarHeight : 72,
      title: user?.role == UserRole.superAdmin
          ? const Text('Platform')
          : ClinicSessionPicker(store: store),
      actions: [
        if (user?.role == UserRole.doctor)
          IconButton(
            tooltip: 'Add clinic location',
            onPressed: () => context.go('/app/locations/new'),
            icon: const Icon(Icons.add_business_outlined),
          ),
        if (low > 0 && store.flags.inventory)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ActionChip(
              avatar: const Icon(Icons.warning_amber_rounded, size: 18, color: AppColors.warn),
              label: Text('$low low stock'),
              onPressed: () => context.go('/app/inventory'),
            ),
          ),
        if (user != null && wide)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Center(
              child: Text(
                '${user.name} · ${roleLabel(user.role)}',
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ),
          ),
        IconButton(
          tooltip: 'Log out',
          onPressed: () {
            store.logout();
            context.go('/login');
          },
          icon: const Icon(Icons.logout),
        ),
      ],
    );

    if (wide) {
      return Scaffold(
        appBar: bar,
        body: Row(
          children: [
            rail,
            Expanded(child: child),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: bar,
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(color: AppColors.tealDark),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Clinic OS', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Text(user?.name ?? '', style: const TextStyle(color: Colors.white)),
                  Text(roleLabel(user?.role ?? UserRole.staff), style: const TextStyle(color: Color(0xFF99F6E4))),
                ],
              ),
            ),
            for (var i = 0; i < items.length; i++)
              ListTile(
                leading: Icon(items[i].icon),
                title: Text(items[i].label),
                selected: i == index,
                onTap: () {
                  Navigator.pop(context);
                  context.go(items[i].path);
                },
              ),
          ],
        ),
      ),
      body: child,
    );
  }
}

class ClinicSessionPicker extends StatelessWidget {
  const ClinicSessionPicker({super.key, required this.store});

  final ClinicStore store;

  @override
  Widget build(BuildContext context) {
    final clinics = store.myClinics.where((c) => c.isActive).toList();
    final currentId = store.currentClinic?.id;
    final value = clinics.any((c) => c.id == currentId) ? currentId : null;

    return InputDecorator(
      decoration: const InputDecoration(
        labelText: 'Select clinic',
        isDense: true,
        filled: true,
        fillColor: AppColors.tealSoft,
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isDense: true,
          isExpanded: true,
          value: value,
          hint: const Text('Select clinic'),
          items: [
            for (final c in clinics)
              DropdownMenuItem(
                value: c.id,
                child: Text(c.name, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (id) {
            if (id == null || id == store.sessionClinicId) return;
            store.selectClinic(id);
          },
        ),
      ),
    );
  }
}
