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
      features: const FeatureFlags(inventory: false),
    );

    expect(created.admin.role, UserRole.clinicAdmin);
    expect(created.password.isNotEmpty, isTrue);
    expect(created.clinic.features.inventory, isFalse);

    store.logout();
    store.login('admin@lakeview.care', created.password);
    expect(store.flags.inventory, isFalse);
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
