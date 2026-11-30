import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:attendance_admin/providers/admin_provider.dart';
import 'package:attendance_admin/screens/admin_main_screen.dart';
import 'package:attendance_admin/services/firebase_attendance_service.dart';
import 'package:attendance_admin/theme/app_theme.dart';

void main() {
  testWidgets('App opens directly to Dashboard and supports optional lock',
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

    // Initial pump - directly shows Dashboard (no PIN barrier by default)
    await tester.pumpAndSettle();

    expect(find.text('Dashboard'), findsWidgets);
    expect(find.text('Welcome back,'), findsNothing);

    // Verify side drawer is completely removed
    expect(find.byType(Drawer), findsNothing);
    expect(find.byIcon(Icons.menu_rounded), findsNothing);

    // Verify navigation works via bottom navigation bar
    expect(find.text('Employees'), findsOneWidget);
    expect(find.text('Stock Management'), findsOneWidget);

    // Verify lockApp puts the app into lock screen
    provider.lockApp();
    await tester.pumpAndSettle();

    expect(find.text('Attendance Admin'), findsOneWidget);
    expect(
      find.text('Enter 4-digit PIN to access enterprise management console'),
      findsOneWidget,
    );

    // Enter PIN: 1, 2, 3, 4 to unlock
    await tester.tap(find.text('1'));
    await tester.pump();
    await tester.tap(find.text('2'));
    await tester.pump();
    await tester.tap(find.text('3'));
    await tester.pump();
    await tester.tap(find.text('4'));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pumpAndSettle();

    // Verify back on Dashboard
    expect(find.text('Dashboard'), findsWidgets);
  });
}
