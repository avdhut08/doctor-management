import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/appointments/appointments_page.dart';
import '../features/appointments/schedule_page.dart';
import '../features/auth/login_page.dart';
import '../features/clinical/diagnose_page.dart';
import '../features/clinic/clinic_dashboard.dart';
import '../features/clinic/location_form_page.dart';
import '../features/inventory/inventory_form_page.dart';
import '../features/inventory/inventory_page.dart';
import '../features/patients/patient_history_page.dart';
import '../features/patients/patient_register_page.dart';
import '../features/patients/patients_page.dart';
import '../features/staff/staff_page.dart';
import '../features/super_admin/clinic_detail_page.dart';
import '../features/super_admin/clinic_form_page.dart';
import '../features/super_admin/super_dashboard.dart';
import '../models.dart';
import '../state/providers.dart';
import '../widgets/shell.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final store = ref.watch(clinicStoreProvider);
  return GoRouter(
    initialLocation: '/login',
    refreshListenable: store,
    redirect: (context, state) {
      if (!store.ready) return null;
      final loc = state.matchedLocation;
      final user = store.currentUser;
      final loggingIn = loc == '/login';
      if (user == null) return loggingIn ? null : '/login';
      if (loggingIn) {
        return user.role == UserRole.superAdmin ? '/super' : '/app';
      }
      if (user.role == UserRole.superAdmin && loc.startsWith('/app')) return '/super';
      if (user.role != UserRole.superAdmin && loc.startsWith('/super')) return '/app';
      if (loc.startsWith('/app/inventory') && !store.flags.inventory) return '/app';
      if (loc.startsWith('/app/appointments') && !store.flags.appointments) return '/app';
      if (loc.startsWith('/app/diagnose') && !store.canDiagnose) return '/app';
      if (loc.startsWith('/app/staff') && !store.canManageStaff) return '/app';
      if (loc.startsWith('/app/locations') && !store.canAddLocation) return '/app';
      if (loc.startsWith('/app/patients/') && loc != '/app/patients/new') {
        final id = state.pathParameters['id'];
        if (id != null && store.patientById(id) == null) return '/app/patients';
      }
      if (loc == '/app/diagnose') {
        final pid = state.uri.queryParameters['patientId'];
        if (pid != null && pid.isNotEmpty && store.patientById(pid) == null) {
          return '/app/diagnose';
        }
      }
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginPage()),
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(path: '/super', builder: (context, state) => const SuperDashboard()),
          GoRoute(path: '/super/clinics', builder: (context, state) => const SuperDashboard(listOnly: true)),
          GoRoute(path: '/super/clinics/new', builder: (context, state) => const ClinicFormPage()),
          GoRoute(
            path: '/super/clinics/:id',
            builder: (context, state) => ClinicDetailPage(clinicId: state.pathParameters['id']!),
          ),
          GoRoute(path: '/app', builder: (context, state) => const ClinicDashboard()),
          GoRoute(path: '/app/locations/new', builder: (context, state) => const LocationFormPage()),
          GoRoute(path: '/app/patients', builder: (context, state) => const PatientsPage()),
          GoRoute(path: '/app/patients/new', builder: (context, state) => const PatientRegisterPage()),
          GoRoute(
            path: '/app/patients/:id',
            builder: (context, state) => PatientHistoryPage(patientId: state.pathParameters['id']!),
          ),
          GoRoute(path: '/app/appointments', builder: (context, state) => const AppointmentsPage()),
          GoRoute(path: '/app/appointments/new', builder: (context, state) => const SchedulePage()),
          GoRoute(path: '/app/inventory', builder: (context, state) => const InventoryPage()),
          GoRoute(path: '/app/inventory/new', builder: (context, state) => const InventoryFormPage()),
          GoRoute(path: '/app/staff', builder: (context, state) => const StaffPage()),
          GoRoute(
            path: '/app/diagnose',
            builder: (context, state) => DiagnosePage(patientId: state.uri.queryParameters['patientId']),
          ),
        ],
      ),
    ],
  );
});
