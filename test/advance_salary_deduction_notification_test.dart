import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:attendance_admin/models/employee.dart';
import 'package:attendance_admin/providers/admin_provider.dart';
import 'package:attendance_admin/screens/advance_payments_screen.dart';
import 'package:attendance_admin/services/firebase_attendance_service.dart';
import 'package:attendance_admin/theme/app_theme.dart';
import 'package:attendance_admin/widgets/advance_receipt_dialog.dart';
import 'package:attendance_admin/widgets/give_advance_sheet.dart';
import 'package:attendance_admin/widgets/employee_monthly_attendance_sheet.dart';

void main() {
  testWidgets(
    'Admin receives live calculation and notification when employee with ₹25,000 salary takes ₹2,000 advance leaving ₹23,000',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final service = FirebaseAttendanceService();
      final provider = AdminProvider(service);

      // 1. Enroll employee with ₹25,000 monthly salary
      final employee = Employee(
        id: 'emp-25k',
        name: 'Rahul Sharma',
        employeeId: 'EMP-2500',
        phone: '9876500000',
        email: 'rahul@company.com',
        department: 'Operations',
        designation: 'Executive',
        shift: '09:00 AM - 05:30 PM',
        salary: 25000,
        avatarInitials: 'RS',
        createdAt: DateTime(2026, 1, 1),
      );

      await provider.enrollEmployee(employee);

      // Verify receipt formatter directly
      final receiptMsg = AdvanceReceiptHelper.formatAdvanceMessage(
        employeeName: employee.name,
        employeeId: employee.employeeId,
        amount: 2000,
        remainingBalance: 2000,
        date: DateTime(2026, 11, 18),
        paymentMode: 'Cash',
        baseSalary: employee.salary,
      );

      expect(receiptMsg.contains('• Monthly Base Salary: ₹25000'), isTrue);
      expect(receiptMsg.contains('• Advance Deduction: -₹2000'), isTrue);
      expect(receiptMsg.contains('• Next Upcoming Payment: ₹23000'), isTrue);

      // 2. Open Give Advance Sheet
      await tester.pumpWidget(
        ChangeNotifierProvider<AdminProvider>.value(
          value: provider,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: Builder(
                builder: (ctx) => ElevatedButton(
                  onPressed: () => showGiveAdvanceDialog(
                    ctx,
                    provider,
                    preselectedEmployee: employee,
                  ),
                  child: const Text('Open Advance Dialog'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Advance Dialog'));
      await tester.pumpAndSettle();

      // Verify Upcoming Salary Adjustment Notice card appears
      expect(find.text('Upcoming Salary Adjustment Notice'), findsOneWidget);
      expect(find.text('Base Salary'), findsOneWidget);
      expect(find.text('₹25000'), findsWidgets);

      // Type 2000 into Advance Amount
      final amountField = find.byType(TextField).first;
      await tester.enterText(amountField, '2000');
      await tester.pumpAndSettle();

      // Verify live calculation displays Next Payment: ₹23000
      expect(find.text('Next Payment'), findsOneWidget);
      expect(find.text('₹23000'), findsOneWidget);
      expect(find.text('Live Calculation'), findsOneWidget);
      expect(
        find.text(
          'Taking ₹2000 advance against Rahul Sharma\'s ₹25000 salary will leave ₹23000 payable in the next upcoming salary payment.',
        ),
        findsOneWidget,
      );

      // 3. Confirm and Disburse Advance
      await tester.tap(find.text('RECORD ADVANCE PAYMENT'));
      await tester.pumpAndSettle();

      // Verify SnackBar notification to admin
      expect(
        find.text(
          'Advance of ₹2000 recorded. Next upcoming salary payable for Rahul Sharma is ₹23000 (₹25000 - ₹2000).',
        ),
        findsOneWidget,
      );

      // Verify Advance Receipt Dialog displays Upcoming Salary Payment ₹23000
      expect(find.text('Upcoming Salary Payment'), findsOneWidget);
      expect(
        find.text(
          'Base salary ₹25000 − advance ₹2000 = ₹23000 payable in next upcoming payment.',
        ),
        findsOneWidget,
      );

      // Close the receipt dialog
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      // 4. Test Advance Payments Screen shows upcoming salary payout
      await tester.pumpWidget(
        ChangeNotifierProvider<AdminProvider>.value(
          value: provider,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const AdvancePaymentsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Upcoming salary payout: ₹23000'), findsOneWidget);

      // 5. Test Employee Monthly Attendance Sheet shows upcoming salary
      await tester.pumpWidget(
        ChangeNotifierProvider<AdminProvider>.value(
          value: provider,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: Builder(
                builder: (ctx) => ElevatedButton(
                  onPressed: () => showEmployeeMonthlyAttendanceSheet(
                    ctx,
                    employee,
                    initialMonth: DateTime(2026, 11, 1),
                  ),
                  child: const Text('Open Monthly Sheet'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Monthly Sheet'));
      await tester.pumpAndSettle();

      expect(
        find.text('Upcoming salary: ₹23000 (Base ₹25000 − ₹2000 advance)'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Admin receives warning when advance exceeds base salary',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final service = FirebaseAttendanceService();
      final provider = AdminProvider(service);

      final employee = Employee(
        id: 'emp-excess',
        name: 'Amit Patel',
        employeeId: 'EMP-999',
        phone: '9876543299',
        email: 'amit@company.com',
        shift: '09:00 AM - 05:30 PM',
        salary: 10000,
        avatarInitials: 'AP',
        createdAt: DateTime(2026, 1, 1),
      );
      await provider.enrollEmployee(employee);

      await tester.pumpWidget(
        ChangeNotifierProvider<AdminProvider>.value(
          value: provider,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: Builder(
                builder: (ctx) => ElevatedButton(
                  onPressed: () => showGiveAdvanceDialog(
                    ctx,
                    provider,
                    preselectedEmployee: employee,
                  ),
                  child: const Text('Open Advance Dialog'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Advance Dialog'));
      await tester.pumpAndSettle();

      // Enter 12000 (exceeding 10000)
      final amountField = find.byType(TextField).first;
      await tester.enterText(amountField, '12000');
      await tester.pumpAndSettle();

      expect(find.text('Next Payment'), findsOneWidget);
      expect(find.text('₹0'), findsNWidgets(2)); // Current advance balance + Next upcoming payment
      expect(
        find.text(
          'Total advance ₹12000 exceeds monthly salary ₹10000. Next upcoming salary payout will be ₹0, and remaining ₹2000 will carry over to future months.',
        ),
        findsOneWidget,
      );
    },
  );
}
