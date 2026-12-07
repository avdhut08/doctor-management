import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models.dart';

const _storageKey = 'clinic_os_state_v1';
const _uuid = Uuid();

class ClinicStore extends ChangeNotifier {
  bool ready = false;
  String? sessionUserId;

  List<Clinic> clinics = [];
  List<AppUser> users = [];
  List<Patient> patients = [];
  List<Appointment> appointments = [];
  List<InventoryItem> inventory = [];
  List<Diagnosis> diagnoses = [];

  AppUser? get currentUser {
    if (sessionUserId == null) return null;
    return userById(sessionUserId!);
  }

  Clinic? get currentClinic {
    final id = currentUser?.clinicId;
    if (id == null) return null;
    return clinicById(id);
  }

  FeatureFlags get flags => currentClinic?.features ?? const FeatureFlags(
        inventory: false,
        appointments: false,
        prescriptions: false,
        patientHistory: false,
        staffManagement: false,
      );

  Clinic? clinicById(String id) {
    for (final c in clinics) {
      if (c.id == id) return c;
    }
    return null;
  }

  AppUser? userById(String id) {
    for (final u in users) {
      if (u.id == id) return u;
    }
    return null;
  }

  Patient? patientById(String id) {
    for (final p in patients) {
      if (p.id == id) return p;
    }
    return null;
  }

  InventoryItem? itemById(String id) {
    for (final i in inventory) {
      if (i.id == id) return i;
    }
    return null;
  }

  List<AppUser> staffOf(String clinicId) =>
      users.where((u) => u.clinicId == clinicId && u.role != UserRole.superAdmin).toList();

  List<AppUser> doctorsOf(String clinicId) => staffOf(clinicId)
      .where((u) => u.role == UserRole.doctor || u.role == UserRole.assistantDoctor)
      .toList();

  List<Patient> patientsOf(String clinicId) => patients.where((p) => p.clinicId == clinicId).toList();

  List<Appointment> appointmentsOf(String clinicId) =>
      appointments.where((a) => a.clinicId == clinicId).toList()
        ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

  List<InventoryItem> inventoryOf(String clinicId) =>
      inventory.where((i) => i.clinicId == clinicId).toList();

  List<InventoryItem> lowStockOf(String clinicId) =>
      inventoryOf(clinicId).where((i) => i.isLow).toList();

  List<Diagnosis> historyOf(String patientId) =>
      diagnoses.where((d) => d.patientId == patientId).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  bool get canDiagnose => currentUser?.role == UserRole.doctor && flags.prescriptions;

  bool get canManageStaff =>
      flags.staffManagement &&
      (currentUser?.role == UserRole.clinicAdmin || currentUser?.role == UserRole.doctor);

  bool get canManageInventory {
    if (!flags.inventory) return false;
    final role = currentUser?.role;
    return role == UserRole.clinicAdmin ||
        role == UserRole.doctor ||
        role == UserRole.assistantDoctor ||
        role == UserRole.compounder;
  }

  bool get canRegisterPatient {
    final role = currentUser?.role;
    return role == UserRole.clinicAdmin ||
        role == UserRole.doctor ||
        role == UserRole.assistantDoctor ||
        role == UserRole.compounder ||
        role == UserRole.staff;
  }

  bool get canSchedule {
    if (!flags.appointments) return false;
    return canRegisterPatient;
  }

  Future<void> hydrate() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null) {
      _seed();
      await persist();
    } else {
      try {
        _fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {
        _seed();
        await persist();
      }
    }
    ready = true;
    notifyListeners();
  }

  Future<void> persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(_toJson()));
  }

  Future<void> _commit() async {
    notifyListeners();
    await persist();
  }

  Future<void> resetDemo() async {
    sessionUserId = null;
    _seed();
    await _commit();
  }

  void login(String email, String password) {
    final normalized = email.trim().toLowerCase();
    AppUser? match;
    for (final u in users) {
      if (u.email.toLowerCase() == normalized) {
        match = u;
        break;
      }
    }
    if (match == null || match.password != password) {
      throw const AppException('Email or password is incorrect.');
    }
    if (!match.isActive) {
      throw const AppException('This account is deactivated. Contact SuperAdmin or your clinic admin.');
    }
    if (match.clinicId != null) {
      final clinic = clinicById(match.clinicId!);
      if (clinic == null || !clinic.isActive) {
        throw const AppException('This clinic is deactivated. Contact SuperAdmin.');
      }
    }
    sessionUserId = match.id;
    _commit();
  }

  void logout() {
    sessionUserId = null;
    _commit();
  }

  ({Clinic clinic, AppUser admin, String password}) createClinic({
    required String name,
    required String registrationNumber,
    required String phone,
    required String email,
    required String address,
    required String city,
    required String state,
    required String pincode,
    required String adminName,
    required String adminEmail,
    required String adminPhone,
    String? adminPassword,
    required FeatureFlags features,
  }) {
    _requireSuperAdmin();
    if (clinics.any((c) => c.email.toLowerCase() == email.trim().toLowerCase())) {
      throw const AppException('A clinic with this email already exists.');
    }
    if (users.any((u) => u.email.toLowerCase() == adminEmail.trim().toLowerCase())) {
      throw const AppException('An account with this admin email already exists.');
    }
    final clinicId = _uuid.v4();
    final password = (adminPassword == null || adminPassword.isEmpty)
        ? _generatedPassword(name)
        : adminPassword;
    final clinic = Clinic(
      id: clinicId,
      name: name.trim(),
      registrationNumber: registrationNumber.trim(),
      phone: phone.trim(),
      email: email.trim().toLowerCase(),
      address: address.trim(),
      city: city.trim(),
      state: state.trim(),
      pincode: pincode.trim(),
      status: ClinicStatus.active,
      features: features,
      createdAt: DateTime.now(),
    );
    final admin = AppUser(
      id: _uuid.v4(),
      clinicId: clinicId,
      name: adminName.trim(),
      email: adminEmail.trim().toLowerCase(),
      phone: adminPhone.trim(),
      password: password,
      role: UserRole.clinicAdmin,
      isActive: true,
      createdAt: DateTime.now(),
      createdBy: currentUser!.id,
    );
    clinics = [...clinics, clinic];
    users = [...users, admin];
    _commit();
    return (clinic: clinic, admin: admin, password: password);
  }

  void updateClinicFeatures(String clinicId, FeatureFlags features) {
    _requireSuperAdmin();
    clinics = [
      for (final c in clinics)
        if (c.id == clinicId) c.copyWith(features: features) else c,
    ];
    _commit();
  }

  void setClinicActive(String clinicId, bool active) {
    _requireSuperAdmin();
    clinics = [
      for (final c in clinics)
        if (c.id == clinicId)
          c.copyWith(status: active ? ClinicStatus.active : ClinicStatus.inactive)
        else
          c,
    ];
    if (!active && currentUser?.clinicId == clinicId) {
      sessionUserId = null;
    }
    _commit();
  }

  void setUserActive(String userId, bool active) {
    final target = userById(userId);
    if (target == null) throw const AppException('User not found.');
    if (currentUser?.role == UserRole.superAdmin) {
      if (target.role != UserRole.clinicAdmin && target.role != UserRole.superAdmin) {
        // SuperAdmin may deactivate clinic admins; staff is clinic-scoped.
      }
    } else if (currentUser?.role == UserRole.clinicAdmin) {
      if (target.clinicId != currentUser!.clinicId) {
        throw const AppException('You can only manage staff in your clinic.');
      }
      if (target.role == UserRole.superAdmin) {
        throw const AppException('Cannot change SuperAdmin.');
      }
    } else {
      throw const AppException('You cannot activate or deactivate accounts.');
    }
    users = [
      for (final u in users)
        if (u.id == userId) u.copyWith(isActive: active) else u,
    ];
    if (!active && sessionUserId == userId) sessionUserId = null;
    _commit();
  }

  AppUser createStaff({
    required String name,
    required String email,
    required String phone,
    required String password,
    required UserRole role,
  }) {
    if (!canManageStaff) {
      throw const AppException('Staff management is not available.');
    }
    if (role == UserRole.superAdmin || role == UserRole.clinicAdmin) {
      throw const AppException('Use SuperAdmin to create clinic admins.');
    }
    if (currentUser!.role == UserRole.doctor && role == UserRole.clinicAdmin) {
      throw const AppException('Doctors cannot create clinic admins.');
    }
    if (users.any((u) => u.email.toLowerCase() == email.trim().toLowerCase())) {
      throw const AppException('An account with this email already exists.');
    }
    final user = AppUser(
      id: _uuid.v4(),
      clinicId: currentUser!.clinicId,
      name: name.trim(),
      email: email.trim().toLowerCase(),
      phone: phone.trim(),
      password: password,
      role: role,
      isActive: true,
      createdAt: DateTime.now(),
      createdBy: currentUser!.id,
    );
    users = [...users, user];
    _commit();
    return user;
  }

  Patient registerPatient({
    required String name,
    required String mobile,
    required int age,
    required Gender gender,
    required String address,
    String? bloodGroup,
  }) {
    if (!canRegisterPatient) {
      throw const AppException('You cannot register patients.');
    }
    final clinicId = currentUser!.clinicId!;
    final digits = mobile.replaceAll(RegExp(r'\D'), '');
    if (digits.length != 10) {
      throw const AppException('Enter a 10-digit mobile number.');
    }
    if (patients.any((p) => p.clinicId == clinicId && p.mobile == digits)) {
      throw const AppException('A patient with this mobile number already exists in this clinic.');
    }
    final patient = Patient(
      id: _uuid.v4(),
      clinicId: clinicId,
      name: name.trim(),
      mobile: digits,
      age: age,
      gender: gender,
      address: address.trim(),
      bloodGroup: bloodGroup?.trim().isEmpty == true ? null : bloodGroup?.trim(),
      registeredBy: currentUser!.id,
      createdAt: DateTime.now(),
    );
    patients = [...patients, patient];
    _commit();
    return patient;
  }

  Appointment scheduleAppointment({
    required String patientId,
    required String doctorId,
    String? assignedTo,
    required DateTime scheduledAt,
    String? notes,
  }) {
    if (!canSchedule) {
      throw const AppException('Appointments are not enabled for this clinic.');
    }
    final clinicId = currentUser!.clinicId!;
    final patient = patientById(patientId);
    if (patient == null || patient.clinicId != clinicId) {
      throw const AppException('Patient not found.');
    }
    final appt = Appointment(
      id: _uuid.v4(),
      clinicId: clinicId,
      patientId: patientId,
      doctorId: doctorId,
      assignedTo: assignedTo,
      scheduledAt: scheduledAt,
      status: AppointmentStatus.scheduled,
      notes: notes?.trim(),
      createdBy: currentUser!.id,
    );
    appointments = [...appointments, appt];
    _commit();
    return appt;
  }

  void setAppointmentStatus(String id, AppointmentStatus status) {
    if (!canSchedule) throw const AppException('Appointments are not enabled.');
    appointments = [
      for (final a in appointments)
        if (a.id == id && a.clinicId == currentUser!.clinicId) a.copyWith(status: status) else a,
    ];
    _commit();
  }

  InventoryItem addInventory({
    required String name,
    required InventoryCategory category,
    required String sku,
    required int quantity,
    required int minStock,
    required String unit,
    required double price,
    DateTime? expiryDate,
  }) {
    if (!canManageInventory) {
      throw const AppException('Inventory is not enabled for this clinic.');
    }
    final clinicId = currentUser!.clinicId!;
    if (inventory.any((i) => i.clinicId == clinicId && i.sku.toLowerCase() == sku.trim().toLowerCase())) {
      throw const AppException('SKU already exists in this clinic.');
    }
    final item = InventoryItem(
      id: _uuid.v4(),
      clinicId: clinicId,
      name: name.trim(),
      category: category,
      sku: sku.trim(),
      quantity: quantity,
      minStock: minStock,
      unit: unit.trim(),
      price: price,
      expiryDate: expiryDate,
    );
    inventory = [...inventory, item];
    _commit();
    return item;
  }

  void restock(String itemId, int addQty) {
    if (!canManageInventory) throw const AppException('Inventory is not enabled.');
    if (addQty <= 0) throw const AppException('Quantity must be positive.');
    inventory = [
      for (final i in inventory)
        if (i.id == itemId && i.clinicId == currentUser!.clinicId)
          i.copyWith(quantity: i.quantity + addQty)
        else
          i,
    ];
    _commit();
  }

  Diagnosis diagnose({
    required String patientId,
    required String disease,
    required String remedies,
    String? notes,
    required List<PrescriptionLine> lines,
  }) {
    if (!canDiagnose) {
      throw const AppException('Only a doctor can diagnose and prescribe in this clinic.');
    }
    final clinicId = currentUser!.clinicId!;
    if (!flags.prescriptions) {
      throw const AppException('Prescriptions are not enabled for this clinic.');
    }
    final patient = patientById(patientId);
    if (patient == null || patient.clinicId != clinicId) {
      throw const AppException('Patient not found.');
    }
    for (final line in lines) {
      if (line.source == PrescriptionSource.inventory) {
        if (!flags.inventory) {
          throw const AppException('Inventory is off. Prescribe from a medical store.');
        }
        final item = line.inventoryItemId == null ? null : itemById(line.inventoryItemId!);
        if (item == null || item.clinicId != clinicId) {
          throw AppException('Inventory item not found for ${line.medicineName}.');
        }
        if (item.isOut || item.quantity < line.quantity) {
          throw AppException(
            '${item.name} is out of stock or below the prescribed quantity. Use a medical store or restock first.',
          );
        }
      }
    }

    var nextInventory = [...inventory];
    for (final line in lines) {
      if (line.source == PrescriptionSource.inventory && line.inventoryItemId != null) {
        nextInventory = [
          for (final i in nextInventory)
            if (i.id == line.inventoryItemId) i.copyWith(quantity: i.quantity - line.quantity) else i,
        ];
      }
    }
    inventory = nextInventory;

    final diagnosis = Diagnosis(
      id: _uuid.v4(),
      clinicId: clinicId,
      patientId: patientId,
      doctorId: currentUser!.id,
      disease: disease.trim(),
      remedies: remedies.trim(),
      notes: notes?.trim(),
      lines: lines,
      createdAt: DateTime.now(),
    );
    diagnoses = [...diagnoses, diagnosis];
    _commit();
    return diagnosis;
  }

  void _requireSuperAdmin() {
    if (currentUser?.role != UserRole.superAdmin) {
      throw const AppException('Only SuperAdmin can do this.');
    }
  }

  String _generatedPassword(String clinicName) {
    final token = _uuid.v4().replaceAll('-', '').substring(0, 6);
    final slug = clinicName.split(RegExp(r'\s+')).first.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    return '${slug.isEmpty ? 'Clinic' : slug}-Adm-$token';
  }

  Map<String, dynamic> _toJson() => {
        'sessionUserId': sessionUserId,
        'clinics': clinics.map((e) => e.toJson()).toList(),
        'users': users.map((e) => e.toJson()).toList(),
        'patients': patients.map((e) => e.toJson()).toList(),
        'appointments': appointments.map((e) => e.toJson()).toList(),
        'inventory': inventory.map((e) => e.toJson()).toList(),
        'diagnoses': diagnoses.map((e) => e.toJson()).toList(),
      };

  void _fromJson(Map<String, dynamic> json) {
    sessionUserId = json['sessionUserId'] as String?;
    clinics = (json['clinics'] as List<dynamic>).map((e) => Clinic.fromJson(e as Map<String, dynamic>)).toList();
    users = (json['users'] as List<dynamic>).map((e) => AppUser.fromJson(e as Map<String, dynamic>)).toList();
    patients = (json['patients'] as List<dynamic>).map((e) => Patient.fromJson(e as Map<String, dynamic>)).toList();
    appointments =
        (json['appointments'] as List<dynamic>).map((e) => Appointment.fromJson(e as Map<String, dynamic>)).toList();
    inventory =
        (json['inventory'] as List<dynamic>).map((e) => InventoryItem.fromJson(e as Map<String, dynamic>)).toList();
    diagnoses = (json['diagnoses'] as List<dynamic>).map((e) => Diagnosis.fromJson(e as Map<String, dynamic>)).toList();
  }

  void _seed() {
    final now = DateTime.now();
    const superId = 'user-super';
    const sunriseId = 'clinic-sunrise';
    const harborId = 'clinic-harbor';
    const adminId = 'user-sunrise-admin';
    const doctorId = 'user-sunrise-doctor';
    const assistantId = 'user-sunrise-assistant';
    const compounderId = 'user-sunrise-compounder';
    const p1 = 'pat-anita';
    const p2 = 'pat-rahul';
    const p3 = 'pat-kavita';

    clinics = [
      Clinic(
        id: sunriseId,
        name: 'Sunrise Clinic',
        registrationNumber: 'MH-PUN-20418',
        phone: '02024451234',
        email: 'hello@sunrise.clinic',
        address: '12 FC Road',
        city: 'Pune',
        state: 'Maharashtra',
        pincode: '411005',
        status: ClinicStatus.active,
        features: const FeatureFlags(),
        createdAt: now.subtract(const Duration(days: 40)),
      ),
      Clinic(
        id: harborId,
        name: 'Harbor Dental',
        registrationNumber: 'MH-MUM-88112',
        phone: '02222881212',
        email: 'desk@harbordental.in',
        address: '88 Marine Drive',
        city: 'Mumbai',
        state: 'Maharashtra',
        pincode: '400002',
        status: ClinicStatus.inactive,
        features: const FeatureFlags(inventory: false, prescriptions: true),
        createdAt: now.subtract(const Duration(days: 12)),
      ),
    ];

    users = [
      AppUser(
        id: superId,
        name: 'Platform SuperAdmin',
        email: 'superadmin@clinicos.app',
        phone: '9999999999',
        password: 'SuperAdmin@123',
        role: UserRole.superAdmin,
        isActive: true,
        createdAt: now.subtract(const Duration(days: 60)),
      ),
      AppUser(
        id: adminId,
        clinicId: sunriseId,
        name: 'Priya Kulkarni',
        email: 'admin@sunrise.clinic',
        phone: '9811111111',
        password: 'Admin@123',
        role: UserRole.clinicAdmin,
        isActive: true,
        createdAt: now.subtract(const Duration(days: 40)),
        createdBy: superId,
      ),
      AppUser(
        id: doctorId,
        clinicId: sunriseId,
        name: 'Dr. Amit Deshmukh',
        email: 'doctor@sunrise.clinic',
        phone: '9822222222',
        password: 'Doctor@123',
        role: UserRole.doctor,
        isActive: true,
        createdAt: now.subtract(const Duration(days: 39)),
        createdBy: adminId,
      ),
      AppUser(
        id: assistantId,
        clinicId: sunriseId,
        name: 'Dr. Sneha Joshi',
        email: 'assistant@sunrise.clinic',
        phone: '9833333333',
        password: 'Staff@123',
        role: UserRole.assistantDoctor,
        isActive: true,
        createdAt: now.subtract(const Duration(days: 20)),
        createdBy: doctorId,
      ),
      AppUser(
        id: compounderId,
        clinicId: sunriseId,
        name: 'Ramesh Patil',
        email: 'compounder@sunrise.clinic',
        phone: '9844444444',
        password: 'Staff@123',
        role: UserRole.compounder,
        isActive: true,
        createdAt: now.subtract(const Duration(days: 20)),
        createdBy: doctorId,
      ),
      AppUser(
        id: 'user-harbor-admin',
        clinicId: harborId,
        name: 'Neha Shah',
        email: 'admin@harbordental.in',
        phone: '9855555555',
        password: 'Admin@123',
        role: UserRole.clinicAdmin,
        isActive: true,
        createdAt: now.subtract(const Duration(days: 12)),
        createdBy: superId,
      ),
    ];

    patients = [
      Patient(
        id: p1,
        clinicId: sunriseId,
        name: 'Anita Sharma',
        mobile: '9876543210',
        age: 42,
        gender: Gender.female,
        address: 'Kothrud, Pune',
        bloodGroup: 'B+',
        registeredBy: compounderId,
        createdAt: now.subtract(const Duration(days: 18)),
      ),
      Patient(
        id: p2,
        clinicId: sunriseId,
        name: 'Rahul Mehta',
        mobile: '9123456780',
        age: 35,
        gender: Gender.male,
        address: 'Shivaji Nagar, Pune',
        bloodGroup: 'O+',
        registeredBy: compounderId,
        createdAt: now.subtract(const Duration(days: 8)),
      ),
      Patient(
        id: p3,
        clinicId: sunriseId,
        name: 'Kavita Jadhav',
        mobile: '9988776655',
        age: 58,
        gender: Gender.female,
        address: 'Aundh, Pune',
        bloodGroup: 'A+',
        registeredBy: assistantId,
        createdAt: now.subtract(const Duration(days: 3)),
      ),
    ];

    appointments = [
      Appointment(
        id: 'apt-1',
        clinicId: sunriseId,
        patientId: p1,
        doctorId: doctorId,
        assignedTo: compounderId,
        scheduledAt: DateTime(now.year, now.month, now.day, 10, 30),
        status: AppointmentStatus.scheduled,
        notes: 'Follow-up for viral fever',
        createdBy: compounderId,
      ),
      Appointment(
        id: 'apt-2',
        clinicId: sunriseId,
        patientId: p2,
        doctorId: doctorId,
        assignedTo: assistantId,
        scheduledAt: DateTime(now.year, now.month, now.day, 16, 0),
        status: AppointmentStatus.scheduled,
        notes: 'New complaint — cough',
        createdBy: assistantId,
      ),
      Appointment(
        id: 'apt-3',
        clinicId: sunriseId,
        patientId: p3,
        doctorId: doctorId,
        scheduledAt: now.add(const Duration(days: 1, hours: 3)),
        status: AppointmentStatus.scheduled,
        createdBy: compounderId,
      ),
    ];

    inventory = [
      InventoryItem(
        id: 'inv-para',
        clinicId: sunriseId,
        name: 'Paracetamol 500mg',
        category: InventoryCategory.medicine,
        sku: 'MED-PARA-500',
        quantity: 12,
        minStock: 20,
        unit: 'strips',
        price: 18,
        expiryDate: now.add(const Duration(days: 400)),
      ),
      InventoryItem(
        id: 'inv-amox',
        clinicId: sunriseId,
        name: 'Amoxicillin 250mg',
        category: InventoryCategory.medicine,
        sku: 'MED-AMOX-250',
        quantity: 80,
        minStock: 15,
        unit: 'strips',
        price: 64,
        expiryDate: now.add(const Duration(days: 500)),
      ),
      const InventoryItem(
        id: 'inv-thermo',
        clinicId: sunriseId,
        name: 'Digital thermometer',
        category: InventoryCategory.equipment,
        sku: 'EQP-THM-01',
        quantity: 3,
        minStock: 5,
        unit: 'pcs',
        price: 220,
      ),
      const InventoryItem(
        id: 'inv-ors',
        clinicId: sunriseId,
        name: 'ORS sachets',
        category: InventoryCategory.medicine,
        sku: 'MED-ORS-01',
        quantity: 100,
        minStock: 20,
        unit: 'sachets',
        price: 12,
      ),
      InventoryItem(
        id: 'inv-ibu',
        clinicId: sunriseId,
        name: 'Ibuprofen 400mg',
        category: InventoryCategory.medicine,
        sku: 'MED-IBU-400',
        quantity: 0,
        minStock: 10,
        unit: 'strips',
        price: 32,
        expiryDate: now.add(const Duration(days: 200)),
      ),
    ];

    diagnoses = [
      Diagnosis(
        id: 'dx-1',
        clinicId: sunriseId,
        patientId: p1,
        doctorId: doctorId,
        disease: 'Viral fever',
        remedies: 'Rest, hydration, lukewarm sponge if temperature above 101°F.',
        notes: 'Review if fever persists beyond 3 days.',
        lines: const [
          PrescriptionLine(
            medicineName: 'Paracetamol 500mg',
            dosage: '1 tablet 8-hourly',
            duration: '3 days',
            quantity: 9,
            source: PrescriptionSource.inventory,
            inventoryItemId: 'inv-para',
          ),
        ],
        createdAt: now.subtract(const Duration(days: 2)),
      ),
    ];

    sessionUserId = null;
  }
}
