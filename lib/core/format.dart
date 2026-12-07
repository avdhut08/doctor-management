import 'package:intl/intl.dart';

import '../models.dart';

final _inr = NumberFormat.currency(locale: 'en_IN', symbol: '₹');
final _date = DateFormat('d MMM y');
final _dateTime = DateFormat('d MMM y, h:mm a');
final _time = DateFormat('h:mm a');

String inr(num value) => _inr.format(value);
String date(DateTime value) => _date.format(value);
String dateTime(DateTime value) => _dateTime.format(value);
String timeOf(DateTime value) => _time.format(value);

String roleLabel(UserRole role) {
  switch (role) {
    case UserRole.superAdmin:
      return 'SuperAdmin';
    case UserRole.clinicAdmin:
      return 'Clinic Admin';
    case UserRole.doctor:
      return 'Doctor';
    case UserRole.assistantDoctor:
      return 'Assistant Doctor';
    case UserRole.compounder:
      return 'Compounder';
    case UserRole.staff:
      return 'Staff';
  }
}

String genderLabel(Gender gender) {
  switch (gender) {
    case Gender.female:
      return 'Female';
    case Gender.male:
      return 'Male';
    case Gender.other:
      return 'Other';
  }
}

String categoryLabel(InventoryCategory category) {
  switch (category) {
    case InventoryCategory.medicine:
      return 'Medicine';
    case InventoryCategory.equipment:
      return 'Equipment';
  }
}

String appointmentLabel(AppointmentStatus status) {
  switch (status) {
    case AppointmentStatus.scheduled:
      return 'Scheduled';
    case AppointmentStatus.completed:
      return 'Completed';
    case AppointmentStatus.cancelled:
      return 'Cancelled';
  }
}

String sourceLabel(PrescriptionSource source) {
  switch (source) {
    case PrescriptionSource.inventory:
      return 'Clinic inventory';
    case PrescriptionSource.medicalStore:
      return 'Medical store';
  }
}

String loginIds(AppUser user) {
  final parts = <String>[
    if (user.email.isNotEmpty) user.email,
    if (user.phone.isNotEmpty) user.phone,
  ];
  return parts.isEmpty ? 'No login' : parts.join(' · ');
}

String shareCredentials(AppUser user, {String? password}) {
  final buf = StringBuffer();
  if (user.email.isNotEmpty) buf.writeln('Email: ${user.email}');
  if (user.phone.isNotEmpty) buf.writeln('Phone: ${user.phone}');
  buf.writeln('Password: ${password ?? user.password}');
  return buf.toString().trim();
}

String initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return (parts.first.substring(0, 1) + parts.last.substring(0, 1)).toUpperCase();
}
