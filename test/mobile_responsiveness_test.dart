import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:attendance_admin/models/advance_payment.dart';
import 'package:attendance_admin/models/employee.dart';
import 'package:attendance_admin/models/attendance_record.dart';
import 'package:attendance_admin/providers/admin_provider.dart';
import 'package:attendance_admin/screens/admin_main_screen.dart';
import 'package:attendance_admin/services/firebase_attendance_service.dart';
import 'package:attendance_admin/theme/app_theme.dart';

void main() {
  testWidgets('App renders cleanly on narrow (320dp), standard (390dp), and with 1.3x accessibility text scaling',
      (WidgetTester tester) async {
    final service = FirebaseAttendanceService();
    final provider = AdminProvider(service);

    // Enroll realistic staff
    final emp1 = Employee(
      id: 'emp-101',
      name: 'Harshal Khond With Long Name',
      employeeId: 'EMP-1001',
      phone: '9876543210',
      email: 'harshal@test.com',
      department: 'Engineering Department',
      designation: 'Principal Tech Lead',
      shift: '09:00 AM - 05:30 PM',
      avatarInitials: 'HK',
      createdAt: DateTime.now(),
    );

    final emp2 = Employee(
      id: 'emp-102',
      name: 'Sarthak Don Super Star',
      employeeId: 'EMP-1002',
      phone: '9876543211',
      email: 'sarthak@test.com',
      department: 'Operations Directorate',
      designation: 'Operations General Manager',
      shift: '10:00 AM - 06:30 PM',
      avatarInitials: 'SD',
      createdAt: DateTime.now(),
    );

    await provider.enrollEmployee(emp1);
    await provider.enrollEmployee(emp2);

    // Mark attendance with times
    await service.markAttendance(
      AttendanceRecord(
        id: 'emp-101_${DateTime.now().year}-${DateTime.now().month}-${DateTime.now().day}',
        employeeId: 'emp-101',
        employeeName: 'Harshal Khond With Long Name',
        department: 'Engineering Department',
        date: DateTime.now(),
        status: AttendanceStatus.present,
        checkInTime: DateTime.now(),
      ),
    );

    // Record advance
    await provider.recordAdvancePayment(
      employee: emp1,
      amount: 15000,
      paymentMode: PaymentMode.cash,
    );

    // Test across device screen resolutions
    final testResolutions = [
      const Size(320, 568), // Compact / budget phone (iPhone SE 1st gen)
      const Size(360, 640), // Classic Android 360dp (Galaxy A, Moto E)
      const Size(375, 667), // iPhone SE 2nd/3rd gen, iPhone 8
      const Size(393, 852), // Modern standard phone (iPhone 15, Moto G85)
      const Size(412, 915), // Large Android (Pixel 8, Galaxy S24)
      const Size(430, 932), // Large Pro Max flagship (iPhone 15 Pro Max)
    ];

    for (final size in testResolutions) {
      tester.view.physicalSize = size * 2.0;
      tester.view.devicePixelRatio = 2.0;

      provider.setMainTabIndex(0);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: provider,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            builder: (context, child) {
              final mediaQuery = MediaQuery.of(context);
              return MediaQuery(
                data: mediaQuery.copyWith(
                  textScaler: mediaQuery.textScaler.clamp(
                    minScaleFactor: 0.85,
                    maxScaleFactor: 1.30,
                  ),
                ),
                child: child ?? const SizedBox.shrink(),
              );
            },
            home: AdminMainScreen(key: ValueKey(size.toString())),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Ensure no exceptions or overflows on Dashboard (Home)
      final err0 = tester.takeException();
      if (err0 != null) debugPrint('OVERFLOW CAUGHT on Dashboard (size $size): $err0');
      expect(err0, isNull);
      expect(find.text('Dashboard'), findsWidgets);

      // Navigate to Attendance tab
      provider.setMainTabIndex(1);
      await tester.pumpAndSettle();
      final err1 = tester.takeException();
      if (err1 != null) debugPrint('OVERFLOW CAUGHT on Attendance (size $size): $err1');
      expect(err1, isNull);

      // Navigate to Staff tab (Consolidated Employee Management)
      provider.setMainTabIndex(2);
      await tester.pumpAndSettle();
      final err2 = tester.takeException();
      if (err2 != null) debugPrint('OVERFLOW CAUGHT on Staff (size $size): $err2');
      expect(err2, isNull);

      // Switch to Attendance sub-tab (1)
      provider.setEmployeeSubTabIndex(1);
      await tester.pumpAndSettle();
      final err2b = tester.takeException();
      if (err2b != null) debugPrint('OVERFLOW CAUGHT on Staff sub-tab Attendance (size $size): $err2b');
      expect(err2b, isNull);

      // Switch to Salary & Advances sub-tab (2)
      provider.setEmployeeSubTabIndex(2);
      await tester.pumpAndSettle();
      final err2c = tester.takeException();
      if (err2c != null) debugPrint('OVERFLOW CAUGHT on Staff sub-tab Salary (size $size): $err2c');
      expect(err2c, isNull);

      // Switch to Reports sub-tab (3)
      provider.setEmployeeSubTabIndex(3);
      await tester.pumpAndSettle();
      final err2d = tester.takeException();
      if (err2d != null) debugPrint('OVERFLOW CAUGHT on Staff sub-tab Reports (size $size): $err2d');
      expect(err2d, isNull);

      // Reset to Staff sub-tab (0)
      provider.setEmployeeSubTabIndex(0);
      await tester.pumpAndSettle();

      // Navigate to Advances tab
      provider.setMainTabIndex(3);
      await tester.pumpAndSettle();
      final err3 = tester.takeException();
      if (err3 != null) debugPrint('OVERFLOW CAUGHT on Advances (size $size): $err3');
      expect(err3, isNull);

      // Navigate to Reports tab
      provider.setMainTabIndex(5);
      await tester.pumpAndSettle();
      final err4 = tester.takeException();
      if (err4 != null) debugPrint('OVERFLOW CAUGHT on Reports (size $size): $err4');
      expect(err4, isNull);
    }

    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  });
}
