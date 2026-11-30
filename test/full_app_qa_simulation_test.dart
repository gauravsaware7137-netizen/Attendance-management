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
  testWidgets('E2E QA & User Journey: Zero-state, Enrollment, Attendance, Advance Settlement, Export, and Security',
      (WidgetTester tester) async {
    final service = FirebaseAttendanceService();
    final provider = AdminProvider(service);

    tester.view.physicalSize = const Size(393, 852) * 2.0;
    tester.view.devicePixelRatio = 2.0;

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

    // -------------------------------------------------------------------------
    // 1. FIRST LAUNCH & EMPTY STATES (User: Business Owner)
    // -------------------------------------------------------------------------
    expect(find.text('Dashboard'), findsWidgets);
    expect(find.text('Enroll Staff'), findsOneWidget);

    // -------------------------------------------------------------------------
    // 2. ENROLL EMPLOYEES (User & QA Validation)
    // -------------------------------------------------------------------------
    final emp1 = Employee(
      id: 'emp-001',
      name: 'Rohan Sharma',
      employeeId: 'EMP-001',
      department: 'Kitchen',
      designation: 'Head Chef',
      phone: '9876543210',
      email: 'rohan@restaurant.com',
      shift: '09:00 AM - 05:30 PM',
      avatarInitials: 'RS',
      createdAt: DateTime.now(),
    );

    final emp2 = Employee(
      id: 'emp-002',
      name: 'Pooja Verma',
      employeeId: 'EMP-002',
      department: 'Service',
      designation: 'Floor Supervisor',
      phone: '9876543211',
      email: 'pooja@restaurant.com',
      shift: '10:00 AM - 06:30 PM',
      avatarInitials: 'PV',
      createdAt: DateTime.now(),
    );

    await provider.enrollEmployee(emp1);
    await provider.enrollEmployee(emp2);
    await tester.pumpAndSettle();

    // Verify enrolled staff count appears in KPI grid on Dashboard
    expect(find.text('Total Employees'), findsWidgets);
    expect(find.text('2'), findsWidgets);

    // -------------------------------------------------------------------------
    // 3. DAILY ATTENDANCE WORKFLOW (User: Morning Attendance)
    // -------------------------------------------------------------------------
    provider.setMainTabIndex(1);
    await tester.pumpAndSettle();
    expect(find.text('Attendance'), findsWidgets);

    // 1-Tap "Mark All" Present
    await tester.tap(find.text('Mark All'));
    await tester.pumpAndSettle();
    expect(find.text('Mark All Present'), findsOneWidget);
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();

    expect(find.text('2 of 2 Present'), findsOneWidget);

    // Now change Pooja Verma to Late
    final poojaTile = find.ancestor(
      of: find.text('Pooja Verma'),
      matching: find.byType(Container),
    ).first;
    expect(poojaTile, findsOneWidget);

    await provider.markAttendance(employee: emp2, status: AttendanceStatus.late);
    await tester.pumpAndSettle();
    expect(find.text('1 of 2 Present'), findsOneWidget);

    // -------------------------------------------------------------------------
    // 4. ADVANCE PAYMENT & RECEIPT & SETTLEMENT (Financial QA)
    // -------------------------------------------------------------------------
    provider.setMainTabIndex(3);
    await tester.pumpAndSettle();

    // Record an advance payment of ₹5,000 for Rohan Sharma
    final adv = await provider.recordAdvancePayment(
      employee: emp1,
      amount: 5000,
      paymentMode: PaymentMode.cash,
      notes: 'Festival advance',
    );
    await tester.pumpAndSettle();

    expect(find.text('₹5000'), findsWidgets);
    expect(find.text('Rohan Sharma'), findsWidgets);

    // Partial settlement of ₹2,000
    await provider.settleAdvancePayment(advanceId: adv.id, deductAmount: 2000);
    await tester.pumpAndSettle();

    final updatedAdv = provider.advances.firstWhere((a) => a.id == adv.id);
    expect(updatedAdv.remainingAmount, 3000);
    expect(updatedAdv.isFullySettled, isFalse);

    // Settle remaining ₹3,000
    await provider.settleAdvancePayment(advanceId: adv.id, deductAmount: 3000);
    await tester.pumpAndSettle();

    final fullySettledAdv = provider.advances.firstWhere((a) => a.id == adv.id);
    expect(fullySettledAdv.remainingAmount, 0);
    expect(fullySettledAdv.isFullySettled, isTrue);

    // -------------------------------------------------------------------------
    // 5. MONTHLY REPORTS & PAYROLL CSV EXPORT (User: Month-End Payroll)
    // -------------------------------------------------------------------------
    provider.setMainTabIndex(5);
    await tester.pumpAndSettle();

    // Verify Overview donut and KPI metrics
    expect(find.text('Overview'), findsOneWidget);
    expect(find.text('Daily Attendance Trend'), findsOneWidget);

    // Open Monthly Export Sheet via AppBar button
    await tester.tap(find.byTooltip('Export Payroll Report'));
    await tester.pumpAndSettle();

    expect(find.text('Export Attendance & Payroll'), findsOneWidget);
    expect(find.text('Monthly Summary'), findsOneWidget);
    expect(find.text('Daily Punch Log'), findsOneWidget);
    expect(find.text('COPY CSV TO CLIPBOARD'), findsOneWidget);

    // Generate CSV and verify content structure
    final now = DateTime.now();
    final monthRecords = await provider.getMonthlyAttendanceForAll(
      year: now.year,
      month: now.month,
    );
    final summaryCsv = provider.generateMonthlyReportCsv(
      year: now.year,
      month: now.month,
      monthRecords: monthRecords,
      isDetailedDaily: false,
    );
    expect(summaryCsv.contains('Employee ID,Full Name,Department,Designation'), isTrue);
    expect(summaryCsv.contains('Rohan Sharma'), isTrue);
    expect(summaryCsv.contains('Pooja Verma'), isTrue);

    // Close export sheet
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    // -------------------------------------------------------------------------
    // 6. SECURITY & PIN LOCK (Security QA)
    // -------------------------------------------------------------------------
    provider.setMainTabIndex(0);
    await tester.pumpAndSettle();

    // Open settings menu and lock app
    await tester.tap(find.byTooltip('Admin Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Lock App'), findsOneWidget);
    await tester.tap(find.text('Lock App'));
    await tester.pumpAndSettle();

    // Verify Lock Screen is displayed
    expect(find.text('Enter 4-digit PIN to access enterprise management console'), findsOneWidget);

    // Enter correct PIN '1234'
    await tester.tap(find.text('1'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('2'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('3'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('4'));
    await tester.pumpAndSettle();

    // App should be unlocked back to Dashboard
    expect(find.text('Dashboard'), findsWidgets);

    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  });
}
