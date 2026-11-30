import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:attendance_admin/providers/admin_provider.dart';
import 'package:attendance_admin/screens/admin_main_screen.dart';
import 'package:attendance_admin/services/firebase_attendance_service.dart';
import 'package:attendance_admin/theme/app_theme.dart';

void main() {
  testWidgets('App starts with 0 employees and enrolling Sarthak Joshi works properly',
      (WidgetTester tester) async {
    final service = FirebaseAttendanceService();
    final provider = AdminProvider(service);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const AdminMainScreen(),
        ),
      ),
    );

    // Initial pump - directly on Dashboard
    await tester.pumpAndSettle();
    expect(find.text('Dashboard'), findsWidgets);
    expect(provider.totalEmployeesCount, equals(0));

    // Navigate to Staff tab
    provider.setMainTabIndex(2);
    await tester.pumpAndSettle();

    // Verify empty state is displayed cleanly
    expect(find.text('No Staff Enrolled'), findsOneWidget);
    expect(find.text('Enroll Employee'), findsOneWidget);

    // Tap "Enroll Employee" button
    await tester.tap(find.text('Enroll Employee'));
    await tester.pumpAndSettle();

    // Verify Enroll New Employee bottom sheet is open
    expect(find.text('Enroll New Employee'), findsOneWidget);
    expect(find.text('Full Name *'), findsOneWidget);

    // Enter Full Name: Sarthak Joshi
    await tester.enterText(
      find.widgetWithText(TextField, 'Enter staff name'),
      'Sarthak Joshi',
    );
    await tester.pump();

    // Verify initials preview is SJ
    expect(find.text('SJ'), findsOneWidget);

    // Enter Monthly Salary: 35000
    await tester.enterText(
      find.ancestor(
        of: find.byIcon(Icons.currency_rupee_rounded),
        matching: find.byType(TextField),
      ),
      '35000',
    );
    await tester.pump();

    // Tap ENROLL EMPLOYEE submit button
    await tester.tap(find.text('ENROLL EMPLOYEE'));
    await tester.pumpAndSettle();

    // Verify dialog closed and Sarthak Joshi is displayed in Staff list with salary!
    expect(find.text('Sarthak Joshi'), findsOneWidget);
    expect(provider.totalEmployeesCount, equals(1));
    expect(provider.employees.first.salary, equals(35000.0));
    expect(find.text('Staff • General • ₹35000/mo'), findsOneWidget);
  });
}
