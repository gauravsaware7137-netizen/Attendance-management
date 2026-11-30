import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:attendance_admin/models/employee.dart';
import 'package:attendance_admin/providers/admin_provider.dart';
import 'package:attendance_admin/services/firebase_attendance_service.dart';
import 'package:attendance_admin/theme/app_theme.dart';
import 'package:attendance_admin/widgets/give_advance_sheet.dart';

void main() {
  testWidgets(
      'Give Advance dialog shows only the dropdown without pre-selecting Harshal Khond',
      (WidgetTester tester) async {
    final service = FirebaseAttendanceService();
    final provider = AdminProvider(service);

    final emp1 = Employee(
      id: 'emp-101',
      name: 'Harshal Khond',
      employeeId: 'EMP-1001',
      phone: '9876543210',
      email: 'harshal@test.com',
      department: 'Engineering',
      designation: 'Tech Lead',
      shift: '09:00 AM - 05:30 PM',
      avatarInitials: 'HK',
      createdAt: DateTime.now(),
    );

    final emp2 = Employee(
      id: 'emp-102',
      name: 'Sarthak Don',
      employeeId: 'EMP-1002',
      phone: '9876543211',
      email: 'sarthak@test.com',
      department: 'Operations',
      designation: 'Manager',
      shift: '10:00 AM - 06:30 PM',
      avatarInitials: 'SD',
      createdAt: DateTime.now(),
    );

    await provider.enrollEmployee(emp1);
    await provider.enrollEmployee(emp2);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () => showGiveAdvanceDialog(ctx, provider),
                child: const Text('Open Advance'),
              ),
            ),
          ),
        ),
      ),
    );

    // Tap to open sheet
    await tester.tap(find.text('Open Advance'));
    await tester.pumpAndSettle();

    // Verify sheet header
    expect(find.text('Give Advance Payment'), findsOneWidget);

    // Verify "Harshal Khond" is NOT pre-selected in the dropdown
    // Instead, the hint "Select staff member..." is shown
    expect(find.text('Select staff member...'), findsOneWidget);

    // Verify the balance banner is NOT shown when no employee is selected
    expect(find.text('Current Advance Balance:'), findsNothing);

    // Tap the dropdown to open employee list
    await tester.tap(find.byType(DropdownButton<Employee>), warnIfMissed: false);
    await tester.pumpAndSettle();

    // Verify both employees are in the dropdown list
    expect(find.text('Harshal Khond (EMP-1001)'), findsOneWidget);
    expect(find.text('Sarthak Don (EMP-1002)'), findsOneWidget);

    // Select Harshal Khond
    await tester.tap(find.text('Harshal Khond (EMP-1001)'));
    await tester.pumpAndSettle();

    // Now Harshal Khond is selected and the balance banner appears
    expect(find.text('Harshal Khond (EMP-1001)'), findsOneWidget);
    expect(find.text('Current Advance Balance:'), findsOneWidget);
  });
}
