import 'package:flutter_test/flutter_test.dart';
import 'package:attendance_admin/models/employee.dart';
import 'package:attendance_admin/providers/admin_provider.dart';
import 'package:attendance_admin/services/firebase_attendance_service.dart';

void main() {
  group('Employee Enrollment Tests', () {
    test('Provider starts clean with 0 employees', () async {
      final service = FirebaseAttendanceService();
      final provider = AdminProvider(service);

      await Future<void>.delayed(const Duration(milliseconds: 60));

      expect(provider.totalEmployeesCount, equals(0));
      expect(provider.employees, isEmpty);
    });

    test('Enrolling an employee adds to list and indexes properly', () async {
      final service = FirebaseAttendanceService();
      final provider = AdminProvider(service);

      await Future<void>.delayed(const Duration(milliseconds: 60));

      final emp = Employee(
        id: 'emp-101',
        name: 'Sarthak Joshi',
        employeeId: 'EMP-1001',
        department: 'General',
        designation: 'Staff',
        phone: '9876543210',
        email: 'sarthak@example.com',
        shift: '09:00 AM - 05:30 PM',
        avatarInitials: 'SJ',
        createdAt: DateTime.now(),
      );

      await provider.enrollEmployee(emp);

      expect(provider.totalEmployeesCount, equals(1));
      expect(provider.getEmployeeById('emp-101')?.name, equals('Sarthak Joshi'));
      expect(provider.getEmployeeById('EMP-1001')?.name, equals('Sarthak Joshi'));

      final updated = emp.copyWith(designation: 'Manager');
      await provider.updateEmployee(updated);

      expect(provider.getEmployeeById('emp-101')?.designation, equals('Manager'));
    });
  });
}
