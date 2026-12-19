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
  String? sessionClinicId;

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
    final id = sessionClinicId;
    if (id == null) return null;
    return clinicById(id);
  }

  List<Clinic> get myClinics {
    final me = currentUser;
    if (me == null) return const [];
    return [
      for (final id in me.clinicIds)
        if (clinicById(id) != null) clinicById(id)!,
    ];
  }

  bool get canAddLocation => currentUser?.role == UserRole.doctor;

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
      if (p.id == id) return _visibleInSession(p.clinicId) ? p : null;
    }
    return null;
  }

  InventoryItem? itemById(String id) {
    for (final i in inventory) {
      if (i.id == id) return _visibleInSession(i.clinicId) ? i : null;
    }
    return null;
  }

  List<AppUser> staffOf(String clinicId) =>
      users.where((u) => u.belongsToClinic(clinicId) && u.role != UserRole.superAdmin).toList();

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
      diagnoses.where((d) => d.patientId == patientId && _visibleInSession(d.clinicId)).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<Appointment> appointmentsForPatient(String patientId) =>
      appointments.where((a) => a.patientId == patientId && _visibleInSession(a.clinicId)).toList()
        ..sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));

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
    sessionClinicId = null;
    _seed();
    await _commit();
  }

  void login(String identifier, String password) {
    final match = _userByLogin(identifier);
    if (match == null || match.password != password) {
      throw const AppException('Email, phone, or password is incorrect.');
    }
    if (!match.isActive) {
      throw const AppException('This account is deactivated. Contact SuperAdmin or your clinic admin.');
    }
    final activeIds = _activeClinicIds(match);
    if (match.clinicIds.isNotEmpty && activeIds.isEmpty) {
      throw const AppException('This clinic is deactivated. Contact SuperAdmin.');
    }
    sessionUserId = match.id;
    sessionClinicId = activeIds.isEmpty ? null : activeIds.first;
    _commit();
  }

  void logout() {
    sessionUserId = null;
    sessionClinicId = null;
    _commit();
  }

  void selectClinic(String clinicId) {
    final me = currentUser;
    if (me == null || !me.belongsToClinic(clinicId)) {
      throw const AppException('You cannot open this clinic.');
    }
    final clinic = clinicById(clinicId);
    if (clinic == null || !clinic.isActive) {
      throw const AppException('This clinic is deactivated. Contact SuperAdmin.');
    }
    sessionClinicId = clinicId;
    _commit();
  }

  Clinic addDoctorLocation({
    required String name,
    required String registrationNumber,
    required String phone,
    required String email,
    required String address,
    required String city,
    required String state,
    required String pincode,
  }) {
    final me = currentUser;
    if (me == null || me.role != UserRole.doctor) {
      throw const AppException('Only a doctor can add another clinic location.');
    }
    if (clinics.any((c) => c.email.toLowerCase() == email.trim().toLowerCase())) {
      throw const AppException('A clinic with this email already exists.');
    }
    final clinicId = _uuid.v4();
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
      features: currentClinic?.features ?? const FeatureFlags(),
      createdAt: DateTime.now(),
      ownerDoctorId: me.id,
    );
    clinics = [...clinics, clinic];
    users = [
      for (final u in users)
        if (u.id == me.id) u.copyWith(clinicIds: [...u.clinicIds, clinicId]) else u,
    ];
    sessionClinicId = clinicId;
    _commit();
    return clinic;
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
    required String adminPassword,
    required FeatureFlags features,
  }) {
    _requireSuperAdmin();
    final loginEmail = adminEmail.trim().toLowerCase();
    final loginPhone = _digits(adminPhone);
    _requireLoginIdentity(email: loginEmail, phone: loginPhone);
    _requirePassword(adminPassword);
    if (clinics.any((c) => c.email.toLowerCase() == email.trim().toLowerCase())) {
      throw const AppException('A clinic with this email already exists.');
    }
    _assertLoginAvailable(email: loginEmail, phone: loginPhone);
    final clinicId = _uuid.v4();
    final password = adminPassword.trim();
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
      clinicIds: [clinicId],
      name: adminName.trim(),
      email: loginEmail,
      phone: loginPhone,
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
    if (!active && sessionClinicId == clinicId) {
      _ensureSessionClinic();
      if (sessionClinicId == clinicId || sessionClinicId == null) {
        sessionUserId = null;
        sessionClinicId = null;
      }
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
      final clinicId = _requireClinicId();
      if (!target.belongsToClinic(clinicId)) {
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

  bool canEditCredentials(AppUser target) {
    final me = currentUser;
    if (me == null) return false;
    if (target.role == UserRole.superAdmin) return false;
    if (me.role == UserRole.superAdmin) {
      return target.role == UserRole.clinicAdmin;
    }
    final clinicId = sessionClinicId;
    if (clinicId == null || !target.belongsToClinic(clinicId)) return false;
    if (me.role == UserRole.clinicAdmin) return true;
    if (me.role == UserRole.doctor) {
      return target.createdBy == me.id || target.id == me.id;
    }
    return false;
  }

  AppUser updateCredentials({
    required String userId,
    String? name,
    required String email,
    required String phone,
    String? password,
  }) {
    final target = userById(userId);
    if (target == null) throw const AppException('User not found.');
    if (!canEditCredentials(target)) {
      throw const AppException('You cannot change this account.');
    }
    final loginEmail = email.trim().toLowerCase();
    final loginPhone = _digits(phone);
    _requireLoginIdentity(email: loginEmail, phone: loginPhone);
    if (password != null && password.trim().isNotEmpty) {
      _requirePassword(password);
    }
    _assertLoginAvailable(email: loginEmail, phone: loginPhone, exceptUserId: userId);
    final nextPassword =
        (password == null || password.trim().isEmpty) ? target.password : password.trim();
    users = [
      for (final u in users)
        if (u.id == userId)
          u.copyWith(
            name: (name == null || name.trim().isEmpty) ? u.name : name.trim(),
            email: loginEmail,
            phone: loginPhone,
            password: nextPassword,
          )
        else
          u,
    ];
    _commit();
    return userById(userId)!;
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
    final loginEmail = email.trim().toLowerCase();
    final loginPhone = _digits(phone);
    _requireLoginIdentity(email: loginEmail, phone: loginPhone);
    _requirePassword(password);
    _assertLoginAvailable(email: loginEmail, phone: loginPhone);
    final user = AppUser(
      id: _uuid.v4(),
      clinicIds: [_requireClinicId()],
      name: name.trim(),
      email: loginEmail,
      phone: loginPhone,
      password: password.trim(),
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
    final clinicId = _requireClinicId();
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
    final clinicId = _requireClinicId();
    final patient = patientById(patientId);
    if (patient == null || patient.clinicId != clinicId) {
      throw const AppException('Patient not found.');
    }
    final doctor = userById(doctorId);
    if (doctor == null || !doctor.belongsToClinic(clinicId)) {
      throw const AppException('Doctor not found at this clinic.');
    }
    if (assignedTo != null && assignedTo.isNotEmpty) {
      final assignee = userById(assignedTo);
      if (assignee == null || !assignee.belongsToClinic(clinicId)) {
        throw const AppException('Assigned employee is not at this clinic.');
      }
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
        if (a.id == id && a.clinicId == _requireClinicId()) a.copyWith(status: status) else a,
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
    final clinicId = _requireClinicId();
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
        if (i.id == itemId && i.clinicId == _requireClinicId())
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
    final clinicId = _requireClinicId();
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

  bool _visibleInSession(String clinicId) {
    final sid = sessionClinicId;
    if (sid == null) return true;
    return clinicId == sid;
  }

  String _requireClinicId() {
    final me = currentUser;
    final id = sessionClinicId;
    if (me == null || id == null || !me.belongsToClinic(id)) {
      throw const AppException('Select a clinic location first.');
    }
    final clinic = clinicById(id);
    if (clinic == null || !clinic.isActive) {
      throw const AppException('This clinic is deactivated. Contact SuperAdmin.');
    }
    return id;
  }

  List<String> _activeClinicIds(AppUser user) {
    return [
      for (final id in user.clinicIds)
        if (clinicById(id)?.isActive == true) id,
    ];
  }

  void _ensureSessionClinic() {
    final me = currentUser;
    if (me == null) {
      sessionClinicId = null;
      return;
    }
    final active = _activeClinicIds(me);
    if (sessionClinicId != null && active.contains(sessionClinicId)) return;
    sessionClinicId = active.isEmpty ? null : active.first;
  }

  String _digits(String raw) => raw.replaceAll(RegExp(r'\D'), '');

  String _phoneKey(String raw) {
    final d = _digits(raw);
    if (d.length >= 10) return d.substring(d.length - 10);
    return d;
  }

  AppUser? _userByLogin(String identifier) {
    final raw = identifier.trim();
    if (raw.isEmpty) return null;
    if (raw.contains('@')) {
      final email = raw.toLowerCase();
      for (final u in users) {
        if (u.email.isNotEmpty && u.email.toLowerCase() == email) return u;
      }
      return null;
    }
    final key = _phoneKey(raw);
    if (key.length != 10) return null;
    for (final u in users) {
      if (u.phone.isNotEmpty && _phoneKey(u.phone) == key) return u;
    }
    return null;
  }

  void _requireLoginIdentity({required String email, required String phone}) {
    if (email.isEmpty && phone.isEmpty) {
      throw const AppException('Enter a login email or a 10-digit phone number.');
    }
    if (email.isNotEmpty && !email.contains('@')) {
      throw const AppException('Enter a valid login email.');
    }
    if (phone.isNotEmpty && _phoneKey(phone).length != 10) {
      throw const AppException('Enter a 10-digit login phone number.');
    }
  }

  void _requirePassword(String password) {
    if (password.trim().isEmpty) {
      throw const AppException('Password is required.');
    }
    if (password.trim().length < 8) {
      throw const AppException('Password must be at least 8 characters.');
    }
  }

  void _assertLoginAvailable({required String email, required String phone, String? exceptUserId}) {
    if (email.isNotEmpty &&
        users.any((u) => u.id != exceptUserId && u.email.isNotEmpty && u.email.toLowerCase() == email)) {
      throw const AppException('An account with this email already exists.');
    }
    if (phone.isNotEmpty) {
      final key = _phoneKey(phone);
      if (users.any((u) => u.id != exceptUserId && u.phone.isNotEmpty && _phoneKey(u.phone) == key)) {
        throw const AppException('An account with this phone number already exists.');
      }
    }
  }

  Map<String, dynamic> _toJson() => {
        'sessionUserId': sessionUserId,
        'sessionClinicId': sessionClinicId,
        'clinics': clinics.map((e) => e.toJson()).toList(),
        'users': users.map((e) => e.toJson()).toList(),
        'patients': patients.map((e) => e.toJson()).toList(),
        'appointments': appointments.map((e) => e.toJson()).toList(),
        'inventory': inventory.map((e) => e.toJson()).toList(),
        'diagnoses': diagnoses.map((e) => e.toJson()).toList(),
      };

  void _fromJson(Map<String, dynamic> json) {
    sessionUserId = json['sessionUserId'] as String?;
    sessionClinicId = json['sessionClinicId'] as String?;
    clinics = (json['clinics'] as List<dynamic>).map((e) => Clinic.fromJson(e as Map<String, dynamic>)).toList();
    users = (json['users'] as List<dynamic>).map((e) => AppUser.fromJson(e as Map<String, dynamic>)).toList();
    patients = (json['patients'] as List<dynamic>).map((e) => Patient.fromJson(e as Map<String, dynamic>)).toList();
    appointments =
        (json['appointments'] as List<dynamic>).map((e) => Appointment.fromJson(e as Map<String, dynamic>)).toList();
    inventory =
        (json['inventory'] as List<dynamic>).map((e) => InventoryItem.fromJson(e as Map<String, dynamic>)).toList();
    diagnoses = (json['diagnoses'] as List<dynamic>).map((e) => Diagnosis.fromJson(e as Map<String, dynamic>)).toList();
    _ensureSessionClinic();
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
        ownerDoctorId: doctorId,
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
        clinicIds: const [sunriseId],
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
        clinicIds: const [sunriseId],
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
        clinicIds: const [sunriseId],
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
        clinicIds: const [sunriseId],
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
        clinicIds: const [harborId],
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
    sessionClinicId = null;
  }
}
