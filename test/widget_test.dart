import 'package:clinic_os/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _launch(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  await tester.binding.setSurfaceSize(const Size(1280, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(const ProviderScope(child: ClinicOsApp()));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 200));
}

Future<void> _signIn(WidgetTester tester, String email, String password) async {
  await tester.enterText(find.byType(TextField).at(0), email);
  await tester.enterText(find.byType(TextField).at(1), password);
  await tester.tap(find.text('Continue'));
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('login screen has no published credentials', (tester) async {
    await _launch(tester);
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Email or phone number'), findsOneWidget);
    expect(find.text('Demo credentials'), findsNothing);
    expect(find.text('SuperAdmin'), findsNothing);
    expect(find.textContaining('@sunrise.clinic'), findsNothing);
  });

  testWidgets('SuperAdmin sees clinics and can open a clinic', (tester) async {
    await _launch(tester);
    await _signIn(tester, 'superadmin@clinicos.app', 'SuperAdmin@123');
    expect(find.text('Platform overview'), findsOneWidget);
    expect(find.text('Sunrise Clinic'), findsOneWidget);
    expect(find.text('Harbor Dental'), findsOneWidget);
    await tester.tap(find.text('Sunrise Clinic'));
    await tester.pumpAndSettle();
    expect(find.text('Features'), findsOneWidget);
    expect(find.text('Share admin credentials'), findsOneWidget);
    expect(find.text('admin@sunrise.clinic'), findsWidgets);
  });

  testWidgets('Doctor can sign in with phone number', (tester) async {
    await _launch(tester);
    await _signIn(tester, '9822222222', 'Doctor@123');
    expect(find.textContaining('Sunrise Clinic'), findsWidgets);
    expect(find.text('Select clinic'), findsWidgets);
    expect(find.byType(DropdownButton<String>), findsWidgets);
    expect(find.text('Diagnose & prescribe'), findsOneWidget);
    expect(find.text('Add location'), findsOneWidget);
  });

  testWidgets('Doctor sees low-stock alert and diagnose action', (tester) async {
    await _launch(tester);
    await _signIn(tester, 'doctor@sunrise.clinic', 'Doctor@123');
    expect(find.textContaining('Sunrise Clinic'), findsWidgets);
    expect(find.textContaining('low stock'), findsWidgets);
    expect(find.text('Diagnose & prescribe'), findsOneWidget);
    await tester.tap(find.text('Inventory'));
    await tester.pumpAndSettle();
    expect(find.text('Out of stock'), findsOneWidget);
    expect(find.textContaining('Paracetamol 500mg'), findsOneWidget);
  });

  testWidgets('Compounder can open patient registration', (tester) async {
    await _launch(tester);
    await _signIn(tester, 'compounder@sunrise.clinic', 'Staff@123');
    expect(find.text('Register patient'), findsOneWidget);
    await tester.tap(find.text('Register patient'));
    await tester.pumpAndSettle();
    expect(find.text('Mobile number is unique per clinic.'), findsOneWidget);
    expect(find.text('Save patient'), findsOneWidget);
  });
}
