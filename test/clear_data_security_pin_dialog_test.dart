import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:attendance_admin/models/employee.dart';
import 'package:attendance_admin/providers/admin_provider.dart';
import 'package:attendance_admin/screens/dashboard_overview_screen.dart';
import 'package:attendance_admin/services/firebase_attendance_service.dart';
import 'package:attendance_admin/theme/app_theme.dart';

void main() {
  testWidgets('Clear All Data requires matching Admin Security PIN before wiping data',
      (WidgetTester tester) async {
    final service = FirebaseAttendanceService();
    final provider = AdminProvider(service);
    await provider.initialized;

    // 1. Enroll a staff member first
    await provider.enrollEmployee(Employee(
      id: 'emp-secure',
      name: 'Sensitive Record',
      employeeId: 'EMP-SEC1',
      phone: '9876543210',
      email: 'secure@company.com',
      shift: '09:00 AM - 05:30 PM',
      avatarInitials: 'SR',
      createdAt: DateTime.now(),
    ));

    expect(provider.totalEmployeesCount, 1);

    await tester.pumpWidget(
      ChangeNotifierProvider<AdminProvider>.value(
        value: provider,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: DashboardOverviewScreen(
            onNavigateToAttendance: () {},
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify staff count is rendered in KPI
    expect(find.text('Total Employees'), findsWidgets);
    expect(find.text('1'), findsWidgets);

    // 2. Open Settings menu
    final settingsButton = find.byTooltip('Admin Settings');
    expect(settingsButton, findsOneWidget);
    await tester.tap(settingsButton);
    await tester.pumpAndSettle();

    // Tap "Clear All Data" in PopupMenu
    final clearMenuItem = find.text('Clear All Data');
    expect(clearMenuItem, findsOneWidget);
    await tester.tap(clearMenuItem);
    await tester.pumpAndSettle();

    // 3. Verify Security Verification Dialog appears without exposing default PIN
    expect(find.text('Security Verification'), findsOneWidget);
    expect(find.text('Enter Admin PIN to Confirm'), findsOneWidget);
    expect(find.text('Default PIN is 1234'), findsNothing);

    // 4. Try WRONG PIN: "0000"
    final pinInput = find.byType(TextField);
    expect(pinInput, findsOneWidget);
    await tester.enterText(pinInput, '0000');
    await tester.pump();

    // Tap "Authorize & Clear Data"
    await tester.tap(find.widgetWithText(ElevatedButton, 'Authorize & Clear Data'));
    await tester.pumpAndSettle();

    // Verify error is shown and data was NOT cleared
    expect(find.text('Incorrect Security PIN. Data was not cleared.'), findsOneWidget);
    expect(provider.totalEmployeesCount, 1); // Record still preserved!

    // 5. Enter CORRECT PIN: "1234"
    await tester.enterText(pinInput, '1234');
    await tester.pump();

    // Tap "Authorize & Clear Data"
    await tester.tap(find.widgetWithText(ElevatedButton, 'Authorize & Clear Data'));
    await tester.pumpAndSettle();

    // Verify dialog closed and all data has been wiped
    expect(find.text('Security Verification'), findsNothing);
    expect(provider.totalEmployeesCount, 0);

    // Verify SnackBar confirmation appears
    expect(find.text('Security PIN verified. All data has been wiped clean.'), findsOneWidget);

    // Verify Dashboard transitioned back to empty state
    expect(find.text('Dashboard'), findsWidgets);
    expect(find.widgetWithText(ElevatedButton, 'Enroll Staff'), findsOneWidget);
  });
}
