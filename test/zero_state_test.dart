import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:attendance_admin/providers/admin_provider.dart';
import 'package:attendance_admin/screens/admin_main_screen.dart';
import 'package:attendance_admin/services/firebase_attendance_service.dart';
import 'package:attendance_admin/theme/app_theme.dart';

void main() {
  group('Zero State Clean Start Verification', () {
    testWidgets('App starts with 0 data and cleanly renders all zero-state views',
        (WidgetTester tester) async {
      final service = FirebaseAttendanceService();
      final provider = AdminProvider(service);
      await provider.initialized;

      // 1. Verify clean initial state in provider
      expect(provider.totalEmployeesCount, 0);
      expect(provider.presentCount, 0);
      expect(provider.lateCount, 0);
      expect(provider.absentCount, 0);
      expect(provider.onLeaveCount, 0);
      expect(provider.advances.length, 0);
      expect(provider.inventoryItems.length, 0);
      expect(provider.inventoryTransactions.length, 0);
      expect(provider.stockItem.quantity, 0);

      // 2. Pump AdminMainScreen
      await tester.pumpWidget(
        ChangeNotifierProvider<AdminProvider>.value(
          value: provider,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const AdminMainScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Dashboard zero-state checks
      expect(find.text('Dashboard'), findsWidgets);
      expect(find.text('Total Employees'), findsWidgets);
      expect(find.text('0'), findsWidgets); // 0 employees, 0 stock
      expect(find.text('No employees yet'), findsOneWidget);

      // 3. Test Staff Directory zero-state
      await tester.tap(find.text('Employees'));
      await tester.pumpAndSettle();

      expect(find.text('No Staff Enrolled'), findsOneWidget);
      expect(
        find.text('Add your first team member to start managing attendance.'),
        findsOneWidget,
      );
      expect(find.widgetWithText(ElevatedButton, 'Enroll Employee'), findsOneWidget);

      // 4. Test Daily Attendance zero-state
      provider.navigateToEmployeeManagement(1); // Attendance sub-tab
      await tester.pumpAndSettle();

      expect(find.text('No Staff Enrolled Yet'), findsOneWidget);

      // 5. Test Advances zero-state
      provider.navigateToEmployeeManagement(2); // Advances sub-tab
      await tester.pumpAndSettle();

      expect(find.text('No Advances Found'), findsOneWidget);

      // 6. Test Stock Management zero-state
      await tester.tap(find.text('Stock Management'));
      await tester.pumpAndSettle();

      expect(find.text('Stock'), findsWidgets);
      expect(find.text('0'), findsWidgets); // 0 bundles
      expect(find.text('No Stock History Yet'), findsOneWidget);

      // 7. Verify clearAllData cleanly wipes everything
      await provider.clearAllData();
      expect(provider.totalEmployeesCount, 0);
      expect(provider.inventoryItems.length, 0);
      expect(provider.inventoryTransactions.length, 0);
    });
  });
}
