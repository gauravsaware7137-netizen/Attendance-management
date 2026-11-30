import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:attendance_admin/models/employee.dart';
import 'package:attendance_admin/models/attendance_record.dart';
import 'package:attendance_admin/providers/admin_provider.dart';
import 'package:attendance_admin/screens/daily_attendance_screen.dart';
import 'package:attendance_admin/services/firebase_attendance_service.dart';
import 'package:attendance_admin/theme/app_theme.dart';

void main() {
  test('Single employee monthly CSV generation includes proper data and day-by-day punch log',
      () async {
    final service = FirebaseAttendanceService();
    final provider = AdminProvider(service);

    final emp = Employee(
      id: 'emp-201',
      name: 'Rohan Verma',
      employeeId: 'EMP-2001',
      phone: '9123456789',
      email: 'rohan@example.com',
      department: 'Operations',
      designation: 'Manager',
      shift: '09:00 AM - 05:30 PM',
      salary: 40000,
      avatarInitials: 'RV',
      createdAt: DateTime(2026, 1, 1),
    );

    await provider.enrollEmployee(emp);

    final record1 = AttendanceRecord(
      id: 'emp-201_2026-11-02',
      employeeId: 'emp-201',
      employeeName: 'Rohan Verma',
      department: 'Operations',
      date: DateTime(2026, 11, 2),
      status: AttendanceStatus.present,
      checkInTime: DateTime(2026, 11, 2, 9, 5),
      checkOutTime: DateTime(2026, 11, 2, 17, 30),
      mode: 'Office',
      notes: 'On time',
    );

    final csv = provider.generateSingleEmployeeMonthlyCsv(
      employee: emp,
      year: 2026,
      month: 11,
      monthRecords: [record1],
    );

    // Verify CSV Header & Proper Data
    expect(csv.contains('MONTHLY EMPLOYEE ATTENDANCE & PAYROLL REPORT'), isTrue);
    expect(csv.contains('Employee Name       : Rohan Verma'), isTrue);
    expect(csv.contains('Employee ID         : EMP-2001'), isTrue);
    expect(csv.contains('Department          : Operations'), isTrue);
    expect(csv.contains('Monthly Base Salary : ₹40000'), isTrue);
    expect(csv.contains('Total Calendar Days : 30'), isTrue);

    // Verify Columns
    expect(csv.contains('Day,Date,Day of Week,Status,Punch In,Punch Out,Duration,Work Mode,Notes'), isTrue);

    // Verify Day 2 Attendance Record
    expect(csv.contains('2,2026-11-02,Monday,PRESENT,09:05 AM,05:30 PM,8h 25m,Office,"On time"'), isTrue);
  });

  testWidgets('Attendance tab renders Download Month action in AppBar and opens export sheet',
      (WidgetTester tester) async {
    final service = FirebaseAttendanceService();
    final provider = AdminProvider(service);

    final emp = Employee(
      id: 'emp-201',
      name: 'Rohan Verma',
      employeeId: 'EMP-2001',
      phone: '9123456789',
      email: 'rohan@example.com',
      department: 'Operations',
      designation: 'Manager',
      shift: '09:00 AM - 05:30 PM',
      salary: 40000,
      avatarInitials: 'RV',
      createdAt: DateTime(2026, 1, 1),
    );
    await provider.enrollEmployee(emp);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const DailyAttendanceScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify Download Monthly Attendance button exists in the AppBar
    expect(find.byTooltip('Download Monthly Attendance (CSV / Excel)'), findsOneWidget);

    // Tap Download Monthly Attendance
    await tester.tap(find.byTooltip('Download Monthly Attendance (CSV / Excel)'));
    await tester.pumpAndSettle();

    // Verify Export Sheet opened
    expect(find.text('Download Monthly Attendance'), findsOneWidget);
    expect(find.text('DOWNLOAD CSV FILE'), findsOneWidget);
    expect(find.text('Copy CSV'), findsOneWidget);
  });
}
