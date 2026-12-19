enum UserRole {
  superAdmin,
  clinicAdmin,
  doctor,
  assistantDoctor,
  compounder,
  staff,
}

enum ClinicStatus { active, inactive }

enum AppointmentStatus { scheduled, completed, cancelled }

enum InventoryCategory { medicine, equipment }

enum PrescriptionSource { inventory, medicalStore }

enum Gender { female, male, other }

class AppException implements Exception {
  const AppException(this.message);
  final String message;
  @override
  String toString() => message;
}

class FeatureFlags {
  const FeatureFlags({
    this.inventory = true,
    this.appointments = true,
    this.prescriptions = true,
    this.patientHistory = true,
    this.staffManagement = true,
  });

  final bool inventory;
  final bool appointments;
  final bool prescriptions;
  final bool patientHistory;
  final bool staffManagement;

  FeatureFlags copyWith({
    bool? inventory,
    bool? appointments,
    bool? prescriptions,
    bool? patientHistory,
    bool? staffManagement,
  }) {
    return FeatureFlags(
      inventory: inventory ?? this.inventory,
      appointments: appointments ?? this.appointments,
      prescriptions: prescriptions ?? this.prescriptions,
      patientHistory: patientHistory ?? this.patientHistory,
      staffManagement: staffManagement ?? this.staffManagement,
    );
  }

  Map<String, dynamic> toJson() => {
        'inventory': inventory,
        'appointments': appointments,
        'prescriptions': prescriptions,
        'patientHistory': patientHistory,
        'staffManagement': staffManagement,
      };

  factory FeatureFlags.fromJson(Map<String, dynamic> json) => FeatureFlags(
        inventory: json['inventory'] as bool? ?? true,
        appointments: json['appointments'] as bool? ?? true,
        prescriptions: json['prescriptions'] as bool? ?? true,
        patientHistory: json['patientHistory'] as bool? ?? true,
        staffManagement: json['staffManagement'] as bool? ?? true,
      );
}

class Clinic {
  const Clinic({
    required this.id,
    required this.name,
    required this.registrationNumber,
    required this.phone,
    required this.email,
    required this.address,
    required this.city,
    required this.state,
    required this.pincode,
    required this.status,
    required this.features,
    required this.createdAt,
    this.ownerDoctorId,
  });

  final String id;
  final String name;
  final String registrationNumber;
  final String phone;
  final String email;
  final String address;
  final String city;
  final String state;
  final String pincode;
  final ClinicStatus status;
  final FeatureFlags features;
  final DateTime createdAt;
  final String? ownerDoctorId;

  bool get isActive => status == ClinicStatus.active;

  Clinic copyWith({
    String? name,
    String? registrationNumber,
    String? phone,
    String? email,
    String? address,
    String? city,
    String? state,
    String? pincode,
    ClinicStatus? status,
    FeatureFlags? features,
    String? ownerDoctorId,
  }) {
    return Clinic(
      id: id,
      name: name ?? this.name,
      registrationNumber: registrationNumber ?? this.registrationNumber,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      address: address ?? this.address,
      city: city ?? this.city,
      state: state ?? this.state,
      pincode: pincode ?? this.pincode,
      status: status ?? this.status,
      features: features ?? this.features,
      createdAt: createdAt,
      ownerDoctorId: ownerDoctorId ?? this.ownerDoctorId,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'registrationNumber': registrationNumber,
        'phone': phone,
        'email': email,
        'address': address,
        'city': city,
        'state': state,
        'pincode': pincode,
        'status': status.name,
        'features': features.toJson(),
        'createdAt': createdAt.toIso8601String(),
        'ownerDoctorId': ownerDoctorId,
      };

  factory Clinic.fromJson(Map<String, dynamic> json) => Clinic(
        id: json['id'] as String,
        name: json['name'] as String,
        registrationNumber: json['registrationNumber'] as String,
        phone: json['phone'] as String,
        email: json['email'] as String,
        address: json['address'] as String,
        city: json['city'] as String,
        state: json['state'] as String,
        pincode: json['pincode'] as String,
        status: ClinicStatus.values.byName(json['status'] as String),
        features: FeatureFlags.fromJson(json['features'] as Map<String, dynamic>),
        createdAt: DateTime.parse(json['createdAt'] as String),
        ownerDoctorId: json['ownerDoctorId'] as String?,
      );
}

class AppUser {
  const AppUser({
    required this.id,
    this.clinicIds = const [],
    required this.name,
    required this.email,
    required this.phone,
    required this.password,
    required this.role,
    required this.isActive,
    required this.createdAt,
    this.createdBy,
  });

  final String id;
  final List<String> clinicIds;
  final String name;
  final String email;
  final String phone;
  final String password;
  final UserRole role;
  final bool isActive;
  final DateTime createdAt;
  final String? createdBy;

  String? get clinicId => clinicIds.isEmpty ? null : clinicIds.first;

  bool belongsToClinic(String id) => clinicIds.contains(id);

  AppUser copyWith({
    bool? isActive,
    String? password,
    String? name,
    String? phone,
    String? email,
    List<String>? clinicIds,
  }) {
    return AppUser(
      id: id,
      clinicIds: clinicIds ?? this.clinicIds,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      password: password ?? this.password,
      role: role,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      createdBy: createdBy,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'clinicIds': clinicIds,
        'clinicId': clinicId,
        'name': name,
        'email': email,
        'phone': phone,
        'password': password,
        'role': role.name,
        'isActive': isActive,
        'createdAt': createdAt.toIso8601String(),
        'createdBy': createdBy,
      };

  factory AppUser.fromJson(Map<String, dynamic> json) {
    final ids = <String>[];
    final rawIds = json['clinicIds'];
    if (rawIds is List) {
      ids.addAll(rawIds.map((e) => e.toString()));
    }
    final legacy = json['clinicId'] as String?;
    if (legacy != null && legacy.isNotEmpty && !ids.contains(legacy)) {
      ids.insert(0, legacy);
    }
    return AppUser(
      id: json['id'] as String,
      clinicIds: ids,
      name: json['name'] as String,
      email: json['email'] as String,
      phone: json['phone'] as String,
      password: json['password'] as String,
      role: UserRole.values.byName(json['role'] as String),
      isActive: json['isActive'] as bool,
      createdAt: DateTime.parse(json['createdAt'] as String),
      createdBy: json['createdBy'] as String?,
    );
  }
}

class Patient {
  const Patient({
    required this.id,
    required this.clinicId,
    required this.name,
    required this.mobile,
    required this.age,
    required this.gender,
    required this.address,
    this.bloodGroup,
    required this.registeredBy,
    required this.createdAt,
  });

  final String id;
  final String clinicId;
  final String name;
  final String mobile;
  final int age;
  final Gender gender;
  final String address;
  final String? bloodGroup;
  final String registeredBy;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'clinicId': clinicId,
        'name': name,
        'mobile': mobile,
        'age': age,
        'gender': gender.name,
        'address': address,
        'bloodGroup': bloodGroup,
        'registeredBy': registeredBy,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Patient.fromJson(Map<String, dynamic> json) => Patient(
        id: json['id'] as String,
        clinicId: json['clinicId'] as String,
        name: json['name'] as String,
        mobile: json['mobile'] as String,
        age: json['age'] as int,
        gender: Gender.values.byName(json['gender'] as String),
        address: json['address'] as String,
        bloodGroup: json['bloodGroup'] as String?,
        registeredBy: json['registeredBy'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}

class Appointment {
  const Appointment({
    required this.id,
    required this.clinicId,
    required this.patientId,
    required this.doctorId,
    this.assignedTo,
    required this.scheduledAt,
    required this.status,
    this.notes,
    required this.createdBy,
  });

  final String id;
  final String clinicId;
  final String patientId;
  final String doctorId;
  final String? assignedTo;
  final DateTime scheduledAt;
  final AppointmentStatus status;
  final String? notes;
  final String createdBy;

  Appointment copyWith({AppointmentStatus? status}) {
    return Appointment(
      id: id,
      clinicId: clinicId,
      patientId: patientId,
      doctorId: doctorId,
      assignedTo: assignedTo,
      scheduledAt: scheduledAt,
      status: status ?? this.status,
      notes: notes,
      createdBy: createdBy,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'clinicId': clinicId,
        'patientId': patientId,
        'doctorId': doctorId,
        'assignedTo': assignedTo,
        'scheduledAt': scheduledAt.toIso8601String(),
        'status': status.name,
        'notes': notes,
        'createdBy': createdBy,
      };

  factory Appointment.fromJson(Map<String, dynamic> json) => Appointment(
        id: json['id'] as String,
        clinicId: json['clinicId'] as String,
        patientId: json['patientId'] as String,
        doctorId: json['doctorId'] as String,
        assignedTo: json['assignedTo'] as String?,
        scheduledAt: DateTime.parse(json['scheduledAt'] as String),
        status: AppointmentStatus.values.byName(json['status'] as String),
        notes: json['notes'] as String?,
        createdBy: json['createdBy'] as String,
      );
}

class InventoryItem {
  const InventoryItem({
    required this.id,
    required this.clinicId,
    required this.name,
    required this.category,
    required this.sku,
    required this.quantity,
    required this.minStock,
    required this.unit,
    required this.price,
    this.expiryDate,
  });

  final String id;
  final String clinicId;
  final String name;
  final InventoryCategory category;
  final String sku;
  final int quantity;
  final int minStock;
  final String unit;
  final double price;
  final DateTime? expiryDate;

  bool get isLow => quantity <= minStock;
  bool get isOut => quantity <= 0;

  InventoryItem copyWith({int? quantity, int? minStock, double? price, DateTime? expiryDate}) {
    return InventoryItem(
      id: id,
      clinicId: clinicId,
      name: name,
      category: category,
      sku: sku,
      quantity: quantity ?? this.quantity,
      minStock: minStock ?? this.minStock,
      unit: unit,
      price: price ?? this.price,
      expiryDate: expiryDate ?? this.expiryDate,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'clinicId': clinicId,
        'name': name,
        'category': category.name,
        'sku': sku,
        'quantity': quantity,
        'minStock': minStock,
        'unit': unit,
        'price': price,
        'expiryDate': expiryDate?.toIso8601String(),
      };

  factory InventoryItem.fromJson(Map<String, dynamic> json) => InventoryItem(
        id: json['id'] as String,
        clinicId: json['clinicId'] as String,
        name: json['name'] as String,
        category: InventoryCategory.values.byName(json['category'] as String),
        sku: json['sku'] as String,
        quantity: json['quantity'] as int,
        minStock: json['minStock'] as int,
        unit: json['unit'] as String,
        price: (json['price'] as num).toDouble(),
        expiryDate: json['expiryDate'] == null ? null : DateTime.parse(json['expiryDate'] as String),
      );
}

class PrescriptionLine {
  const PrescriptionLine({
    required this.medicineName,
    required this.dosage,
    required this.duration,
    required this.quantity,
    required this.source,
    this.inventoryItemId,
  });

  final String medicineName;
  final String dosage;
  final String duration;
  final int quantity;
  final PrescriptionSource source;
  final String? inventoryItemId;

  Map<String, dynamic> toJson() => {
        'medicineName': medicineName,
        'dosage': dosage,
        'duration': duration,
        'quantity': quantity,
        'source': source.name,
        'inventoryItemId': inventoryItemId,
      };

  factory PrescriptionLine.fromJson(Map<String, dynamic> json) => PrescriptionLine(
        medicineName: json['medicineName'] as String,
        dosage: json['dosage'] as String,
        duration: json['duration'] as String,
        quantity: json['quantity'] as int,
        source: PrescriptionSource.values.byName(json['source'] as String),
        inventoryItemId: json['inventoryItemId'] as String?,
      );
}

class Diagnosis {
  const Diagnosis({
    required this.id,
    required this.clinicId,
    required this.patientId,
    required this.doctorId,
    required this.disease,
    required this.remedies,
    this.notes,
    required this.lines,
    required this.createdAt,
  });

  final String id;
  final String clinicId;
  final String patientId;
  final String doctorId;
  final String disease;
  final String remedies;
  final String? notes;
  final List<PrescriptionLine> lines;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'clinicId': clinicId,
        'patientId': patientId,
        'doctorId': doctorId,
        'disease': disease,
        'remedies': remedies,
        'notes': notes,
        'lines': lines.map((l) => l.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory Diagnosis.fromJson(Map<String, dynamic> json) => Diagnosis(
        id: json['id'] as String,
        clinicId: json['clinicId'] as String,
        patientId: json['patientId'] as String,
        doctorId: json['doctorId'] as String,
        disease: json['disease'] as String,
        remedies: json['remedies'] as String,
        notes: json['notes'] as String?,
        lines: (json['lines'] as List<dynamic>)
            .map((e) => PrescriptionLine.fromJson(e as Map<String, dynamic>))
            .toList(),
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}
