import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:attendance_admin/models/employee.dart';
import 'package:attendance_admin/models/inventory_item.dart';
import 'package:attendance_admin/providers/admin_provider.dart';
import 'package:attendance_admin/screens/admin_main_screen.dart';
import 'package:attendance_admin/services/firebase_attendance_service.dart';
import 'package:attendance_admin/theme/app_theme.dart';

void main() {
  group('AdminSideDrawer Navigation & Widget Tests', () {
    testWidgets(
        'Side drawer is removed and navigation works via bottom navigation bar and settings modal',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final service = FirebaseAttendanceService();
      final provider = AdminProvider(service);

      // Enroll an employee to test badges & list
      final emp = Employee(
        id: 'emp-drawer-1',
        name: 'Aarav Patel',
        employeeId: 'EMP-1111',
        phone: '9876543210',
        email: 'aarav@example.com',
        shift: '09:00 AM - 05:30 PM',
        avatarInitials: 'AP',
        department: 'Engineering',
        createdAt: DateTime.now(),
      );
      await provider.enrollEmployee(emp);

      // Add an inventory item
      final item = InventoryItem(
        id: 'item-d-1',
        name: 'Safety Vest',
        itemCode: 'VEST-01',
        category: 'Uniforms & Safety',
        quantity: 2,
        minStockAlert: 5,
        unitPrice: 350.0,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await provider.addInventoryItem(item);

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

      // Verify Drawer and hamburger menu are NOT present
      expect(find.byType(Drawer), findsNothing);
      expect(find.byIcon(Icons.menu_rounded), findsNothing);

      // Verify bottom navigation bar tabs exist
      expect(find.text('Employees'), findsOneWidget);
      expect(find.text('Stock Management'), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);

      // Tap "Stock Management" in bottom nav
      await tester.tap(find.text('Stock Management'));
      await tester.pumpAndSettle();

      // Verify switched to Inventory screen (index 2)
      expect(provider.mainTabIndex, equals(2));
      expect(find.text('Safety Vest'), findsOneWidget);

      // Tap "Employees" in bottom nav
      await tester.tap(find.text('Employees'));
      await tester.pumpAndSettle();

      // Verify switched to Employee Management screen (index 1)
      expect(provider.mainTabIndex, equals(1));
      expect(find.text('Aarav Patel'), findsOneWidget);

      // Tap "Dashboard" in bottom nav
      await tester.tap(find.text('Dashboard').last);
      await tester.pumpAndSettle();

      // Verify returned to Dashboard (index 0)
      expect(provider.mainTabIndex, equals(0));

      // Tap "Settings" in bottom nav
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();

      // Verify Settings modal sheet appears
      expect(find.text('Settings & Administration'), findsOneWidget);
      expect(find.text('Change Security PIN'), findsOneWidget);
      expect(find.text('Lock Console'), findsOneWidget);
      expect(find.text('Clear All Data'), findsOneWidget);
    });

    testWidgets('Dashboard settings menu provides Lock App functionality', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final service = FirebaseAttendanceService();
      final provider = AdminProvider(service);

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

      // Tap 3-dots settings menu on Dashboard AppBar
      await tester.tap(find.byIcon(Icons.more_vert_rounded));
      await tester.pumpAndSettle();

      // Tap "Lock App"
      expect(find.text('Lock App'), findsOneWidget);
      await tester.tap(find.text('Lock App'));
      await tester.pumpAndSettle();

      // Verify app is locked and lock screen is displayed
      expect(provider.isLocked, isTrue);
      expect(find.text('Enter 4-digit PIN to access enterprise management console'), findsOneWidget);
    });
  });
}
