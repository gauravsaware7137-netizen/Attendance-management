import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:attendance_admin/providers/admin_provider.dart';
import 'package:attendance_admin/screens/admin_main_screen.dart';
import 'package:attendance_admin/services/firebase_attendance_service.dart';
import 'package:attendance_admin/theme/app_theme.dart';

void main() {
  testWidgets(
      'Dashboard has proper Enroll Staff button and no Today Attendance card',
      (WidgetTester tester) async {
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

    // 1. Initial State: Shows Dashboard header, KPI cards, Enroll Staff button
    expect(find.text('Dashboard'), findsWidgets);
    expect(find.text('Welcome back,'), findsNothing);
    expect(find.text('Sarthak!'), findsNothing);
    expect(find.widgetWithText(ElevatedButton, 'Enroll Staff'), findsOneWidget);

    // 4 KPI Cards
    expect(find.text('Total Employees'), findsWidgets);
    expect(find.text('Active Employees'), findsWidgets);
    expect(find.text('Total Stock Items'), findsOneWidget);
    expect(find.text('Low Stock Items'), findsOneWidget);

    // Charts & Overview
    expect(find.text('Employee Overview'), findsOneWidget);
    expect(find.text('Stock Management Overview'), findsOneWidget);
    expect(find.text('Recent Employees'), findsOneWidget);
    expect(find.text('Recent Activity'), findsOneWidget);

    // Bottom Navigation Bar tabs
    expect(find.text('Employees'), findsOneWidget);
    expect(find.text('Stock Management'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);

    // Verify Today's Attendance, Mark Attendance, Give Advance, and Staff Members cards are NOT on Dashboard
    expect(find.text("Today's Attendance"), findsNothing);
    expect(find.text('Mark Attendance'), findsNothing);
    expect(find.text('Give Advance'), findsNothing);
    expect(find.text('Staff Members (0)'), findsNothing);

    // 2. Tap the "Enroll Staff" button
    await tester.tap(find.widgetWithText(ElevatedButton, 'Enroll Staff'));
    await tester.pumpAndSettle();

    // Bottom sheet is opened
    expect(find.text('Enroll New Employee'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Enter staff name'),
      'Rohan Sharma',
    );
    await tester.pump();

    // Tap Enroll submit button
    await tester.tap(find.text('ENROLL EMPLOYEE'));
    await tester.pumpAndSettle();

    // 3. Active State: Shows executive KPI grid, Enroll Staff button
    expect(find.text('Total Employees'), findsWidgets);
    expect(find.widgetWithText(ElevatedButton, 'Enroll Staff'), findsOneWidget);
    expect(find.text('Active Employees'), findsWidgets);
    expect(find.text('Total Stock Items'), findsOneWidget);
    expect(find.text('Low Stock Items'), findsOneWidget);

    // Roster and quick action shortcuts are NOT on dashboard
    expect(find.text("Today's Attendance"), findsNothing);
    expect(find.text('Mark Attendance'), findsNothing);
    expect(find.text('Give Advance'), findsNothing);
    expect(find.text('Staff Members (1)'), findsNothing);
  });

  testWidgets(
      'Dashboard page is movable from up down with elastic drag and pull-to-refresh',
      (WidgetTester tester) async {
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

    // Verify RefreshIndicator and AlwaysScrollableScrollPhysics are active
    expect(find.byType(RefreshIndicator), findsOneWidget);
    final scrollable =
        tester.widget<SingleChildScrollView>(find.byType(SingleChildScrollView));
    expect(scrollable.physics, isA<AlwaysScrollableScrollPhysics>());

    // Drag down to trigger pull-to-refresh movement
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, 300));
    await tester.pump(const Duration(milliseconds: 100));

    // Drag up to move page back up
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -300));
    await tester.pumpAndSettle();

    expect(find.text('Dashboard'), findsWidgets);
  });
}
