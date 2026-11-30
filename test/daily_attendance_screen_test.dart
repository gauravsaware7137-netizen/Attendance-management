import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:attendance_admin/models/attendance_record.dart';
import 'package:attendance_admin/models/employee.dart';
import 'package:attendance_admin/providers/admin_provider.dart';
import 'package:attendance_admin/screens/daily_attendance_screen.dart';
import 'package:attendance_admin/services/firebase_attendance_service.dart';
import 'package:attendance_admin/theme/app_theme.dart';

void main() {
  testWidgets(
      'DailyAttendanceScreen displays KPI bar, date navigation, filter pills, and 1-tap marking',
      (WidgetTester tester) async {
    final service = FirebaseAttendanceService();
    final provider = AdminProvider(service);

    final employee = Employee(
      id: 'emp-101',
      name: 'Harshal Khond',
      employeeId: 'EMP-1002',
      department: 'Operations',
      phone: '9876543210',
      email: '',
      shift: '09:00 AM - 05:30 PM',
      avatarInitials: 'HK',
      createdAt: DateTime.now(),
    );

    await provider.enrollEmployee(employee);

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

    // 1. Verify Top KPI bar & Date navigation
    expect(find.text('Attendance'), findsOneWidget);
    expect(find.text('Mark All'), findsOneWidget);
    expect(find.text('TODAY'), findsOneWidget);
    expect(find.text('Harshal Khond'), findsOneWidget);
    expect(find.text('EMP-1002 • Operations'), findsOneWidget);

    // 2. 1-Tap Mark Present
    await tester.tap(find.widgetWithText(InkWell, 'Present').first);
    await tester.pumpAndSettle();

    // Verify record is marked Present
    final record = provider.getRecordForEmployee('emp-101');
    expect(record?.status, equals(AttendanceStatus.present));
    expect(provider.presentCount, equals(1));

    // 3. 1-Tap Mark Late
    await tester.tap(find.widgetWithText(InkWell, 'Late').first);
    await tester.pumpAndSettle();

    expect(provider.getRecordForEmployee('emp-101')?.status, equals(AttendanceStatus.late));
    expect(provider.lateCount, equals(1));

    // 4. Open Detailed Attendance Sheet by tapping edit icon
    await tester.tap(find.byIcon(Icons.edit_note_rounded));
    await tester.pumpAndSettle();

    // Verify sheet opened and Save Record button is prominently visible
    expect(find.text('Select Attendance Status'), findsOneWidget);
    expect(find.text('Check-In Time'), findsOneWidget);
    expect(find.text('Check-Out Time'), findsOneWidget);
    expect(find.text('SAVE RECORD'), findsOneWidget);

    // Tap SAVE RECORD button
    await tester.tap(find.text('SAVE RECORD'));
    await tester.pumpAndSettle();

    // Sheet dismissed
    expect(find.text('Select Attendance Status'), findsNothing);
  });
}
