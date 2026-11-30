import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:attendance_admin/models/employee.dart';
import 'package:attendance_admin/providers/admin_provider.dart';
import 'package:attendance_admin/screens/employee_enrollment_screen.dart';

class MockAdminProvider extends ChangeNotifier implements AdminProvider {
  final List<Employee> _employees = [
    Employee(
      id: 'emp_1',
      employeeId: 'EMP-1001',
      name: 'Harshal Khond',
      department: 'Engineering',
      designation: 'Tech Lead',
      phone: '9876543210',
      email: 'harshal@company.com',
      avatarInitials: 'HK',
      shift: '09:00 AM - 05:30 PM',
      createdAt: DateTime.now(),
    ),
    Employee(
      id: 'emp_2',
      employeeId: 'EMP-1002',
      name: 'Sarthak Don',
      department: 'Operations',
      designation: 'Manager',
      phone: '9876543211',
      email: 'sarthak@company.com',
      avatarInitials: 'SD',
      shift: '10:00 AM - 06:30 PM',
      createdAt: DateTime.now(),
    ),
  ];

  String _search = '';

  @override
  List<Employee> get employees => _employees;

  @override
  List<Employee> get filteredEmployees {
    if (_search.isEmpty) return _employees;
    return _employees.where((e) => e.name.toLowerCase().contains(_search.toLowerCase())).toList();
  }

  @override
  int get totalEmployeesCount => _employees.length;

  @override
  int get presentCount => 1;

  @override
  double get totalOutstandingAdvances => 3000.0;

  @override
  double getEmployeeOutstandingAdvance(String employeeId) {
    if (employeeId == 'emp_1') return 3000.0;
    return 0.0;
  }

  @override
  getRecordForEmployee(String employeeId) => null;

  @override
  String get searchQuery => _search;

  @override
  void setSearchQuery(String q) {
    _search = q;
    notifyListeners();
  }

  @override
  List<String> get departments {
    final set = _employees.map((e) => e.department).toSet();
    return ['All', ...set];
  }

  @override
  int getDepartmentCount(String dept) {
    if (dept.toLowerCase() == 'all') return _employees.length;
    return _employees.where((e) => e.department.toLowerCase() == dept.toLowerCase()).length;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('EmployeeEnrollmentScreen renders KPI cards, search, and staff cards with proper UI',
      (WidgetTester tester) async {
    final mockProvider = MockAdminProvider();

    await tester.pumpWidget(
      MaterialApp(
        home: ChangeNotifierProvider<AdminProvider>.value(
          value: mockProvider,
          child: const EmployeeEnrollmentScreen(),
        ),
      ),
    );

    // Verify AppBar
    expect(find.text('Staff (2)'), findsOneWidget);

    // Verify Top KPI tiles
    expect(find.text('Total Staff'), findsOneWidget);
    expect(find.text('Present Today'), findsOneWidget);
    expect(find.text('Advances Due'), findsOneWidget);
    expect(find.text('₹3000'), findsOneWidget);

    // Verify Employee Cards
    expect(find.text('Harshal Khond'), findsOneWidget);
    expect(find.text('Sarthak Don'), findsOneWidget);
    expect(find.text('EMP-1001'), findsOneWidget);
    expect(find.text('EMP-1002'), findsOneWidget);

    // Verify Advance Due Pill
    expect(find.text('₹3000 Adv'), findsOneWidget);

    // Verify FloatingActionButton Enroll Staff is removed
    expect(find.byType(FloatingActionButton), findsNothing);
  });
}
