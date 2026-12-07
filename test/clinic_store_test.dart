import 'package:clinic_os/models.dart';
import 'package:clinic_os/state/clinic_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('SuperAdmin creates clinic with admin credentials and feature flags', () async {
    final store = ClinicStore();
    await store.hydrate();
    store.login('superadmin@clinicos.app', 'SuperAdmin@123');

    final created = store.createClinic(
      name: 'Lakeview Care',
      registrationNumber: 'MH-999',
      phone: '02011112222',
      email: 'desk@lakeview.care',
      address: '1 Lake Road',
      city: 'Pune',
      state: 'Maharashtra',
      pincode: '411001',
      adminName: 'Meera Shah',
      adminEmail: 'admin@lakeview.care',
      adminPhone: '9000000001',
      adminPassword: 'Lakeview@123',
      features: const FeatureFlags(inventory: false),
    );

    expect(created.admin.role, UserRole.clinicAdmin);
    expect(created.password, 'Lakeview@123');
    expect(created.clinic.features.inventory, isFalse);

    store.logout();
    store.login('admin@lakeview.care', 'Lakeview@123');
    expect(store.flags.inventory, isFalse);
    store.logout();
    store.login('9000000001', 'Lakeview@123');
    expect(store.currentUser?.email, 'admin@lakeview.care');
  });

  test('staff can be created with phone-only login', () async {
    final store = ClinicStore();
    await store.hydrate();
    store.login('doctor@sunrise.clinic', 'Doctor@123');
    final staff = store.createStaff(
      name: 'Phone Staff',
      email: '',
      phone: '9876501234',
      password: 'StaffPass1',
      role: UserRole.compounder,
    );
    store.logout();
    store.login('9876501234', 'StaffPass1');
    expect(store.currentUser?.id, staff.id);
  });

  test('doctor can change credentials of a profile they created', () async {
    final store = ClinicStore();
    await store.hydrate();
    store.login('doctor@sunrise.clinic', 'Doctor@123');
    store.updateCredentials(
      userId: 'user-sunrise-compounder',
      name: 'Ramesh Patil',
      email: 'ramesh.new@sunrise.clinic',
      phone: '9844444444',
      password: 'NewStaff1',
    );
    store.logout();
    store.login('ramesh.new@sunrise.clinic', 'NewStaff1');
    expect(store.currentUser?.id, 'user-sunrise-compounder');
    store.logout();
    expect(
      () => store.login('compounder@sunrise.clinic', 'Staff@123'),
      throwsA(isA<AppException>()),
    );
  });

  test('doctor cannot change clinic admin credentials', () async {
    final store = ClinicStore();
    await store.hydrate();
    store.login('doctor@sunrise.clinic', 'Doctor@123');
    expect(
      () => store.updateCredentials(
        userId: 'user-sunrise-admin',
        email: 'hacked@sunrise.clinic',
        phone: '9811111111',
        password: 'HackedPass1',
      ),
      throwsA(isA<AppException>()),
    );
  });

  test('cannot create staff without email and phone', () async {
    final store = ClinicStore();
    await store.hydrate();
    store.login('doctor@sunrise.clinic', 'Doctor@123');
    expect(
      () => store.createStaff(
        name: 'Nobody',
        email: '',
        phone: '',
        password: 'StaffPass1',
        role: UserRole.staff,
      ),
      throwsA(isA<AppException>()),
    );
  });

  test('SuperAdmin cannot create a clinic without admin password', () async {
    final store = ClinicStore();
    await store.hydrate();
    store.login('superadmin@clinicos.app', 'SuperAdmin@123');
    expect(
      () => store.createClinic(
        name: 'No Password Clinic',
        registrationNumber: 'MH-000',
        phone: '02000000000',
        email: 'desk@nopass.clinic',
        address: '1 Road',
        city: 'Pune',
        state: 'Maharashtra',
        pincode: '411001',
        adminName: 'Admin',
        adminEmail: 'admin@nopass.clinic',
        adminPhone: '9000000002',
        adminPassword: '',
        features: const FeatureFlags(),
      ),
      throwsA(isA<AppException>()),
    );
  });

  test('deactivated clinic cannot sign in', () async {
    final store = ClinicStore();
    await store.hydrate();
    store.login('superadmin@clinicos.app', 'SuperAdmin@123');
    store.setClinicActive('clinic-sunrise', false);
    store.logout();
    expect(
      () => store.login('doctor@sunrise.clinic', 'Doctor@123'),
      throwsA(isA<AppException>()),
    );
  });

  test('prescribe from inventory decrements stock; medical store does not', () async {
    final store = ClinicStore();
    await store.hydrate();
    store.login('doctor@sunrise.clinic', 'Doctor@123');
    final before = store.itemById('inv-amox')!.quantity;

    store.diagnose(
      patientId: 'pat-rahul',
      disease: 'Bacterial infection',
      remedies: 'Complete the course',
      lines: const [
        PrescriptionLine(
          medicineName: 'Amoxicillin 250mg',
          dosage: '1-0-1',
          duration: '5 days',
          quantity: 10,
          source: PrescriptionSource.inventory,
          inventoryItemId: 'inv-amox',
        ),
        PrescriptionLine(
          medicineName: 'Cough syrup (store)',
          dosage: '10ml TID',
          duration: '5 days',
          quantity: 1,
          source: PrescriptionSource.medicalStore,
        ),
      ],
    );

    expect(store.itemById('inv-amox')!.quantity, before - 10);
    expect(
      () => store.diagnose(
        patientId: 'pat-rahul',
        disease: 'Pain',
        remedies: 'Rest',
        lines: const [
          PrescriptionLine(
            medicineName: 'Ibuprofen 400mg',
            dosage: '1 SOS',
            duration: '2 days',
            quantity: 1,
            source: PrescriptionSource.inventory,
            inventoryItemId: 'inv-ibu',
          ),
        ],
      ),
      throwsA(isA<AppException>()),
    );
  });
}
