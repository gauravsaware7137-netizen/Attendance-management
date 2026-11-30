import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:attendance_admin/models/employee.dart';
import 'package:attendance_admin/models/attendance_record.dart';
import 'package:attendance_admin/providers/admin_provider.dart';
import 'package:attendance_admin/screens/reports_analytics_screen.dart';
import 'package:attendance_admin/services/firebase_attendance_service.dart';
import 'package:attendance_admin/theme/app_theme.dart';

void main() {
  testWidgets('Export Attendance & Payroll modal supports month selection and format toggling',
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
      createdAt: DateTime(2026, 1, 1),
    );

    await provider.enrollEmployee(emp1);

    // Record attendance for October 2026
    final octRecord = AttendanceRecord(
      id: 'emp-101_2026-10-15',
      employeeId: 'emp-101',
      employeeName: 'Harshal Khond',
      department: 'Engineering',
      date: DateTime(2026, 10, 15),
      status: AttendanceStatus.present,
    );
    await service.markAttendance(octRecord);

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const ReportsAnalyticsScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify Reports screen is open
    expect(find.text('Attendance Report'), findsOneWidget);

    // Tap Export button in AppBar
    await tester.tap(find.byIcon(Icons.file_download_outlined));
    await tester.pumpAndSettle();

    // Verify Export modal is visible
    expect(find.text('Export Attendance & Payroll'), findsOneWidget);
    expect(find.text('Select Month to Export *'), findsOneWidget);
    expect(find.text('Report Format'), findsOneWidget);
    expect(find.text('Monthly Summary'), findsOneWidget);
    expect(find.text('Daily Punch Log'), findsOneWidget);

    // Verify Copy button is present
    expect(find.text('COPY CSV TO CLIPBOARD'), findsOneWidget);

    // Toggle to Daily Punch Log
    await tester.tap(find.text('Daily Punch Log'));
    await tester.pumpAndSettle();

    // Toggle back to Monthly Summary
    await tester.tap(find.text('Monthly Summary'));
    await tester.pumpAndSettle();

    // Close the sheet
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Export Attendance & Payroll'), findsNothing);
  });
}
