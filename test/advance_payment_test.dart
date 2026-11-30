import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:attendance_admin/models/advance_payment.dart';
import 'package:attendance_admin/models/employee.dart';
import 'package:attendance_admin/providers/admin_provider.dart';
import 'package:attendance_admin/screens/advance_payments_screen.dart';
import 'package:attendance_admin/services/firebase_attendance_service.dart';
import 'package:attendance_admin/theme/app_theme.dart';

void main() {
  testWidgets(
      'Recording an advance displays exactly ONE entry and does not duplicate the employee name',
      (WidgetTester tester) async {
    final service = FirebaseAttendanceService();
    final provider = AdminProvider(service);

    final employee = Employee(
      id: 'emp-101',
      name: 'Sarthak Don',
      employeeId: 'EMP-1001',
      phone: '9876543210',
      email: '',
      shift: '09:00 AM - 05:30 PM',
      avatarInitials: 'SD',
      createdAt: DateTime.now(),
    );

    await provider.enrollEmployee(employee);

    // Record an advance for Sarthak Don
    await provider.recordAdvancePayment(
      employee: employee,
      amount: 3000,
      paymentMode: PaymentMode.cash,
      notes: 'Travel expense',
    );

    // Verify Provider advances has exactly 1 entry
    expect(provider.advances.length, equals(1));
    expect(provider.totalOutstandingAdvances, equals(3000.0));
    expect(provider.activeBorrowersCount, equals(1));

    // Render AdvancePaymentsScreen
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const AdvancePaymentsScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify "Sarthak Don" appears exactly ONCE in the advances list
    expect(find.text('Sarthak Don'), findsOneWidget);
    expect(find.text('₹3000'), findsNWidgets(3)); // Outstanding banner + Month banner + tile remaining
  });
}
