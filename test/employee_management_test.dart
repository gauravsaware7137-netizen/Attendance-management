import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:attendance_admin/models/employee.dart';
import 'package:attendance_admin/providers/admin_provider.dart';
import 'package:attendance_admin/screens/admin_main_screen.dart';
import 'package:attendance_admin/services/firebase_attendance_service.dart';
import 'package:attendance_admin/theme/app_theme.dart';

void main() {
  group('EmployeeManagementScreen Consolidated Hub Tests', () {
    testWidgets('Displays all 4 sub-tabs and allows seamless switching between them',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final service = FirebaseAttendanceService();
      final provider = AdminProvider(service);

      final emp = Employee(
        id: 'emp-mgr-1',
        name: 'Rohan Sharma',
        employeeId: 'EMP-7701',
        phone: '9876543210',
        email: 'rohan@example.com',
        shift: '09:00 AM - 05:30 PM',
        avatarInitials: 'RS',
        department: 'Operations',
        createdAt: DateTime.now(),
      );
      await provider.enrollEmployee(emp);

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

      // Navigate to Employee Management (index 1)
      provider.navigateToEmployeeManagement(0);
      await tester.pumpAndSettle();

      // Verify Header Title & All 4 Sub-Tabs
      expect(find.text('Employee Management'), findsOneWidget);
      expect(find.text('Staff'), findsOneWidget);
      expect(find.text('Attendance'), findsOneWidget);
      expect(find.text('Salary & Advances'), findsOneWidget);
      expect(find.text('Reports'), findsOneWidget);

      // Verify Staff sub-tab is active (shows Rohan Sharma & exactly one Enroll Staff button)
      expect(find.text('Rohan Sharma'), findsOneWidget);
      expect(find.text('Enroll Staff'), findsOneWidget);

      // Tap "Attendance" sub-tab
      await tester.tap(find.text('Attendance').first);
      await tester.pumpAndSettle();

      // Verify Attendance tab is active (shows Mark All button & download button)
      expect(find.text('Mark All'), findsOneWidget);
      expect(find.byTooltip('Download Monthly Attendance (CSV / Excel)'),
          findsOneWidget);

      // Tap "Salary & Advances" sub-tab
      await tester.tap(find.text('Salary & Advances'));
      await tester.pumpAndSettle();

      // Verify Salary & Advances tab is active (shows Give Advance action)
      expect(find.byTooltip('Give Advance'), findsOneWidget);
      expect(find.text('Outstanding Due'), findsOneWidget);

      // Tap "Reports" sub-tab
      await tester.tap(find.text('Reports'));
      await tester.pumpAndSettle();

      // Verify Reports tab is active (shows Executive Analytics)
      expect(find.textContaining('Executive Analytics'), findsOneWidget);
    });

    testWidgets('Dashboard quick action shortcuts navigate directly to correct sub-tabs',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final service = FirebaseAttendanceService();
      final provider = AdminProvider(service);

      final emp = Employee(
        id: 'emp-mgr-2',
        name: 'Neha Gupta',
        employeeId: 'EMP-7702',
        phone: '9876543211',
        email: 'neha@example.com',
        shift: '09:00 AM - 05:30 PM',
        avatarInitials: 'NG',
        department: 'Finance',
        createdAt: DateTime.now(),
      );
      await provider.enrollEmployee(emp);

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

      // Verify on Dashboard
      expect(find.text('Dashboard'), findsWidgets);

      // Tap "Active Employees" KPI card shortcut on Dashboard
      final activeEmployeesCard = find.text('Active Employees').first;
      expect(find.text('Active Employees'), findsWidgets);
      await tester.tap(activeEmployeesCard);
      await tester.pumpAndSettle();

      // Should land on Employee Management, Attendance sub-tab (1)
      expect(provider.mainTabIndex, equals(1));
      expect(provider.employeeSubTabIndex, equals(1));
      expect(find.text('Employee Management'), findsOneWidget);
      expect(find.text('Mark All'), findsOneWidget);

      // Return to Dashboard via bottom bar
      provider.setMainTabIndex(0);
      await tester.pumpAndSettle();

      // Tap "Total Employees" KPI card on Dashboard
      final totalEmployeesCard = find.text('Total Employees').first;
      expect(find.text('Total Employees'), findsWidgets);
      await tester.tap(totalEmployeesCard);
      await tester.pumpAndSettle();

      // Should land on Employee Management, Staff sub-tab (0)
      expect(provider.mainTabIndex, equals(1));
      expect(provider.employeeSubTabIndex, equals(0));
      expect(find.text('Enroll Staff'), findsOneWidget);
    });
  });
}
