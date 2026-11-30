import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:attendance_admin/models/advance_payment.dart';
import 'package:attendance_admin/models/attendance_record.dart';
import 'package:attendance_admin/models/employee.dart';
import 'package:attendance_admin/providers/admin_provider.dart';
import 'package:attendance_admin/screens/admin_main_screen.dart';
import 'package:attendance_admin/services/firebase_attendance_service.dart';
import 'package:attendance_admin/theme/app_theme.dart';

void main() {
  testWidgets(
      'Tapping employee name card opens Monthly Attendance Popup with proper UI and Advance Info',
      (WidgetTester tester) async {
    final service = FirebaseAttendanceService();
    final provider = AdminProvider(service);

    // 1. Enroll an employee
    final emp = Employee(
      id: 'emp-101',
      name: 'Harshal Khond',
      employeeId: 'EMP-1001',
      department: 'Engineering',
      designation: 'Tech Lead',
      phone: '9876543210',
      email: 'harshal@example.com',
      shift: '09:00 AM - 05:30 PM',
      avatarInitials: 'HK',
      createdAt: DateTime(2026, 11, 1),
    );
    await provider.enrollEmployee(emp);

    // 2. Mark attendance for today and yesterday
    final today = DateTime.now();
    final yesterday = today.subtract(const Duration(days: 1));

    await provider.saveAttendanceRecord(
      AttendanceRecord(
        id: '${emp.id}_${service.formatDateKey(today)}',
        employeeId: emp.id,
        employeeName: emp.name,
        department: emp.department,
        date: today,
        status: AttendanceStatus.present,
        checkInTime: DateTime(today.year, today.month, today.day, 9, 15),
        checkOutTime: DateTime(today.year, today.month, today.day, 17, 30),
      ),
    );

    await provider.saveAttendanceRecord(
      AttendanceRecord(
        id: '${emp.id}_${service.formatDateKey(yesterday)}',
        employeeId: emp.id,
        employeeName: emp.name,
        department: emp.department,
        date: yesterday,
        status: AttendanceStatus.late,
        checkInTime: DateTime(yesterday.year, yesterday.month, yesterday.day, 10, 0),
      ),
    );

    // Record an advance for this employee
    await provider.recordAdvancePayment(
      employee: emp,
      amount: 1500,
      paymentMode: PaymentMode.cash,
      date: today,
    );

    // 3. Test Provider getMonthlyAttendanceForEmployee
    final monthRecords = await provider.getMonthlyAttendanceForEmployee(
      employeeId: emp.id,
      year: today.year,
      month: today.month,
    );
    expect(monthRecords.length, 2);

    // 4. Pump MaterialApp with AdminMainScreen
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const AdminMainScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 5. Navigate to Employee Management (Staff Directory)
    provider.setMainTabIndex(1);
    await tester.pumpAndSettle();

    expect(find.text('Harshal Khond'), findsOneWidget);

    // 6. Tap on Employee name card to open Monthly Attendance Sheet
    await tester.ensureVisible(find.text('Harshal Khond'));
    await tester.tap(find.text('Harshal Khond'));
    await tester.pumpAndSettle();

    // 7. Verify Monthly Attendance Sheet opened with proper details
    expect(find.text('Daily Ledger (30 Days)'), findsOneWidget);
    expect(find.text('Present'), findsWidgets);
    expect(find.text('Late'), findsWidgets);
    expect(find.text('Absent'), findsWidgets);
    expect(find.text('Worked'), findsOneWidget);
    expect(find.text('Download Sheet'), findsOneWidget);

    // Verify Advance info appears in the popup
    expect(find.text('Advance Balance: '), findsOneWidget);
    expect(find.text('₹1500'), findsWidgets);
    expect(find.text('DUE'), findsOneWidget);

    // Verify employee subtitle inside sheet
    expect(find.textContaining('EMP-1001'), findsWidgets);

    // 8. Close the sheet
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
  });
}
