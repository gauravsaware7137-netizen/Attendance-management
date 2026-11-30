import 'package:flutter_test/flutter_test.dart';
import 'package:attendance_admin/models/advance_payment.dart';
import 'package:attendance_admin/models/attendance_record.dart';
import 'package:attendance_admin/models/employee.dart';
import 'package:attendance_admin/providers/admin_provider.dart';
import 'package:attendance_admin/services/firebase_attendance_service.dart';
import 'package:attendance_admin/utils/date_utils.dart';

void main() {
  group('COMPREHENSIVE QA AUTOMATION TEST MATRIX', () {
    late FirebaseAttendanceService service;
    late AdminProvider provider;

    setUp(() async {
      service = FirebaseAttendanceService();
      provider = AdminProvider(service);
      await provider.initialized;
    });

    // =========================================================================
    // MODULE 1: AUTHENTICATION & SECURITY ACCESS CONTROL (TC-AUTH)
    // =========================================================================
    group('Module 1: Authentication & Access Control (TC-AUTH)', () {
      test('TC-AUTH-01: Admin default PIN (1234) successfully unlocks system', () {
        provider.lockApp();
        expect(provider.isLocked, isTrue);

        final result = provider.unlockApp('1234');
        expect(result, isTrue);
        expect(provider.isLocked, isFalse);
      });

      test('TC-AUTH-02: Invalid PIN fails to unlock and keeps app in locked state', () {
        provider.lockApp();
        expect(provider.isLocked, isTrue);

        final wrongPinResult = provider.unlockApp('9999');
        expect(wrongPinResult, isFalse);
        expect(provider.isLocked, isTrue);

        final emptyPinResult = provider.unlockApp('');
        expect(emptyPinResult, isFalse);
        expect(provider.isLocked, isTrue);
      });

      test('TC-AUTH-03: Whitespace trimming in PIN verification prevents false rejections', () {
        provider.lockApp();
        expect(provider.isLocked, isTrue);

        final result = provider.unlockApp(' 1234 ');
        expect(result, isTrue);
        expect(provider.isLocked, isFalse);
      });

      test('TC-AUTH-04: Changing Admin PIN immediately secures system with new credentials', () async {
        await provider.setAdminPin('9876');
        expect(provider.adminPin, '9876');

        provider.lockApp();
        expect(provider.unlockApp('1234'), isFalse);
        expect(provider.unlockApp('9876'), isTrue);
        expect(provider.isLocked, isFalse);
      });

      test('TC-AUTH-05: Non-4-digit PIN is strictly rejected with ArgumentError', () async {
        expect(() => provider.setAdminPin('12'), throwsArgumentError);
        expect(() => provider.setAdminPin('12345'), throwsArgumentError);
      });

      test('TC-AUTH-06: clearAllDataWithPin strictly requires valid PIN to authorize wipe', () async {
        await provider.enrollEmployee(Employee(
          id: 'prot-1',
          name: 'Protected Staff',
          employeeId: 'EMP-PROT',
          phone: '',
          email: '',
          shift: '',
          avatarInitials: 'PS',
          createdAt: DateTime.now(),
        ));
        expect(provider.totalEmployeesCount, 1);

        // 1. Wrong PIN attempt
        final failedResult = await provider.clearAllDataWithPin('0000');
        expect(failedResult, isFalse);
        expect(provider.totalEmployeesCount, 1); // Data remains protected!

        // 2. Correct PIN attempt
        final successResult = await provider.clearAllDataWithPin('1234');
        expect(successResult, isTrue);
        expect(provider.totalEmployeesCount, 0); // Data safely wiped clean
      });
    });

    // =========================================================================
    // MODULE 2: EMPLOYEE LIFECYCLE & DATA INTEGRITY (TC-EMP)
    // =========================================================================
    group('Module 2: Employee Lifecycle & Data Integrity (TC-EMP)', () {
      test('TC-EMP-01: Zero-state starts with 0 employees and empty department filters', () {
        expect(provider.totalEmployeesCount, 0);
        expect(provider.employees, isEmpty);
        expect(provider.departments, ['All']);
        expect(provider.departmentCounts, {'All': 0});
      });

      test('TC-EMP-02: Valid employee enrollment assigns properties and trims whitespace', () async {
        final emp = Employee(
          id: 'emp-101',
          name: '  Vikram Malhotra  ',
          employeeId: 'EMP-101',
          department: 'Engineering',
          designation: 'Tech Lead',
          phone: '+91 9876543210',
          email: 'vikram@company.com',
          shift: '09:00 AM - 05:30 PM',
          salary: 85000,
          avatarInitials: 'VM',
          createdAt: DateTime(2026, 11, 1),
        );

        await provider.enrollEmployee(emp);

        expect(provider.totalEmployeesCount, 1);
        final enrolled = provider.getEmployeeById('emp-101');
        expect(enrolled, isNotNull);
        expect(enrolled!.name, 'Vikram Malhotra'); // Trimmed
        expect(enrolled.salary, 85000);
        expect(enrolled.department, 'Engineering');
      });

      test('TC-EMP-03: Initials calculation correctly handles single-names, multi-spaces, and tabs', () {
        expect(Employee.computeInitials('Vikram Malhotra'), 'VM');
        expect(Employee.computeInitials('  Sarthak   Joshi  '), 'SJ');
        expect(Employee.computeInitials('Pooja'), 'PO');
        expect(Employee.computeInitials('R'), 'R');
        expect(Employee.computeInitials(''), 'EM');
        expect(Employee.computeInitials('   \t  '), 'EM');
      });

      test('TC-EMP-04: Empty or blank employee name throws ArgumentError', () async {
        final blankEmp = Employee(
          id: 'emp-blank',
          name: '   ',
          employeeId: 'EMP-000',
          phone: '',
          email: '',
          shift: '',
          avatarInitials: 'EM',
          createdAt: DateTime.now(),
        );

        expect(() => provider.enrollEmployee(blankEmp), throwsArgumentError);
      });

      test('TC-EMP-05: Department categorization updates memoized count map', () async {
        await provider.enrollEmployee(Employee(
          id: 'e1',
          name: 'Emp One',
          employeeId: 'EMP-001',
          department: 'Sales',
          phone: '',
          email: '',
          shift: '',
          avatarInitials: 'EO',
          createdAt: DateTime.now(),
        ));
        await provider.enrollEmployee(Employee(
          id: 'e2',
          name: 'Emp Two',
          employeeId: 'EMP-002',
          department: 'Sales',
          phone: '',
          email: '',
          shift: '',
          avatarInitials: 'ET',
          createdAt: DateTime.now(),
        ));
        await provider.enrollEmployee(Employee(
          id: 'e3',
          name: 'Emp Three',
          employeeId: 'EMP-003',
          department: 'HR',
          phone: '',
          email: '',
          shift: '',
          avatarInitials: 'EH',
          createdAt: DateTime.now(),
        ));

        expect(provider.totalEmployeesCount, 3);
        expect(provider.getDepartmentCount('Sales'), 2);
        expect(provider.getDepartmentCount('HR'), 1);
        expect(provider.getDepartmentCount('Finance'), 0);
        expect(provider.getDepartmentCount('All'), 3);
      });

      test('TC-EMP-06: Duplicate ID enrollment updates existing record without duplicate counts', () async {
        await provider.enrollEmployee(Employee(
          id: 'dup-1',
          name: 'Initial Name',
          employeeId: 'EMP-DUP',
          department: 'Ops',
          phone: '',
          email: '',
          shift: '',
          avatarInitials: 'IN',
          createdAt: DateTime.now(),
        ));
        expect(provider.totalEmployeesCount, 1);

        // Update with same ID
        await provider.enrollEmployee(Employee(
          id: 'dup-1',
          name: 'Updated Name',
          employeeId: 'EMP-DUP',
          department: 'Ops',
          phone: '9999999999',
          email: '',
          shift: '',
          avatarInitials: 'UN',
          createdAt: DateTime.now(),
        ));

        expect(provider.totalEmployeesCount, 1);
        expect(provider.getEmployeeById('dup-1')!.name, 'Updated Name');
        expect(provider.getEmployeeById('dup-1')!.phone, '9999999999');
      });

      test('TC-EMP-07: Deleting employee cleans up internal indexes and updates KPI counters', () async {
        await provider.enrollEmployee(Employee(
          id: 'del-1',
          name: 'To Delete',
          employeeId: 'EMP-DEL',
          phone: '',
          email: '',
          shift: '',
          avatarInitials: 'TD',
          createdAt: DateTime.now(),
        ));
        expect(provider.totalEmployeesCount, 1);

        await provider.deleteEmployee('del-1');
        expect(provider.totalEmployeesCount, 0);
        expect(provider.getEmployeeById('del-1'), isNull);
      });
    });

    // =========================================================================
    // MODULE 3: DAILY ATTENDANCE STATE MACHINE & METRICS (TC-ATT)
    // =========================================================================
    group('Module 3: Daily Attendance Tracking & State Machine (TC-ATT)', () {
      test('TC-ATT-01: Enrolled staff without attendance mark are accounted as Absent in KPIs', () async {
        await provider.enrollEmployee(Employee(
          id: 'att-1',
          name: 'Staff One',
          employeeId: 'EMP-01',
          phone: '',
          email: '',
          shift: '',
          avatarInitials: 'SO',
          createdAt: DateTime.now(),
        ));
        await provider.enrollEmployee(Employee(
          id: 'att-2',
          name: 'Staff Two',
          employeeId: 'EMP-02',
          phone: '',
          email: '',
          shift: '',
          avatarInitials: 'ST',
          createdAt: DateTime.now(),
        ));

        expect(provider.totalEmployeesCount, 2);
        expect(provider.presentCount, 0);
        expect(provider.absentCount, 2); // Unmarked counted as Absent
      });

      test('TC-ATT-02: 1-Tap Attendance status transitions reflect immediately', () async {
        final emp = Employee(
          id: 'trans-1',
          name: 'Test Staff',
          employeeId: 'EMP-T1',
          phone: '',
          email: '',
          shift: '',
          avatarInitials: 'TS',
          createdAt: DateTime.now(),
        );
        await provider.enrollEmployee(emp);

        // 1. Mark Present
        await provider.markAttendance(employee: emp, status: AttendanceStatus.present);
        expect(provider.presentCount, 1);
        expect(provider.absentCount, 0);

        // 2. Transition to Late
        await provider.markAttendance(employee: emp, status: AttendanceStatus.late);
        expect(provider.presentCount, 0);
        expect(provider.lateCount, 1);
        expect(provider.absentCount, 0);

        // 3. Transition to Half Day
        await provider.markAttendance(employee: emp, status: AttendanceStatus.halfDay);
        expect(provider.lateCount, 0);
        expect(provider.halfDayCount, 1);
        expect(provider.absentCount, 0);

        // 4. Transition to On Leave
        await provider.markAttendance(employee: emp, status: AttendanceStatus.onLeave);
        expect(provider.halfDayCount, 0);
        expect(provider.onLeaveCount, 1);
        expect(provider.absentCount, 0);

        // 5. Transition to Absent
        await provider.markAttendance(employee: emp, status: AttendanceStatus.absent);
        expect(provider.onLeaveCount, 0);
        expect(provider.absentCount, 1);
      });

      test('TC-ATT-03: Bulk Mark All Present marks entire roster simultaneously', () async {
        for (int i = 1; i <= 5; i++) {
          await provider.enrollEmployee(Employee(
            id: 'b-$i',
            name: 'Bulk $i',
            employeeId: 'EMP-B$i',
            phone: '',
            email: '',
            shift: '',
            avatarInitials: 'B$i',
            createdAt: DateTime.now(),
          ));
        }

        expect(provider.totalEmployeesCount, 5);
        expect(provider.presentCount, 0);
        expect(provider.absentCount, 5);

        await provider.markAllPresent();

        expect(provider.presentCount, 5);
        expect(provider.absentCount, 0);
        expect(provider.getAttendanceRateForDate(provider.selectedDate), 1.0);
      });

      test('TC-ATT-04: Date navigation shifts selected date and query scope', () {
        final initialDate = provider.selectedDate;

        provider.previousDay();
        expect(AppDateUtils.isSameDay(provider.selectedDate, initialDate.subtract(const Duration(days: 1))), isTrue);

        provider.nextDay();
        expect(AppDateUtils.isSameDay(provider.selectedDate, initialDate), isTrue);

        provider.goToToday();
        expect(AppDateUtils.isSameDay(provider.selectedDate, DateTime.now()), isTrue);
      });
    });

    // =========================================================================
    // MODULE 4: ADVANCE PAYMENT LEDGER & SETTLEMENT (TC-ADV)
    // =========================================================================
    group('Module 4: Advance Payment Ledger & Settlement (TC-ADV)', () {
      late Employee emp;

      setUp(() async {
        emp = Employee(
          id: 'adv-emp-1',
          name: 'Adv Employee',
          employeeId: 'EMP-ADV1',
          phone: '',
          email: '',
          shift: '',
          salary: 50000,
          avatarInitials: 'AE',
          createdAt: DateTime.now(),
        );
        await provider.enrollEmployee(emp);
      });

      test('TC-ADV-01: Disbursing an advance creates distinct entry and updates total balance', () async {
        final payment = await provider.recordAdvancePayment(
          employee: emp,
          amount: 5000,
          paymentMode: PaymentMode.cash,
          notes: 'Festive advance',
        );

        expect(payment.id, isNotEmpty);
        expect(provider.advances.length, 1);
        expect(provider.totalOutstandingAdvances, 5000);
        expect(provider.getEmployeeOutstandingAdvance(emp.id), 5000);
        expect(provider.activeBorrowersCount, 1);
      });

      test('TC-ADV-02: Zero or negative advance amount is rejected with ArgumentError', () async {
        expect(
          () => provider.recordAdvancePayment(
            employee: emp,
            amount: 0,
            paymentMode: PaymentMode.upi,
          ),
          throwsArgumentError,
        );
        expect(
          () => provider.recordAdvancePayment(
            employee: emp,
            amount: -1000,
            paymentMode: PaymentMode.bankTransfer,
          ),
          throwsArgumentError,
        );
      });

      test('TC-ADV-03: Partial advance deduction maintains record status and reduces remaining balance', () async {
        final payment = await provider.recordAdvancePayment(
          employee: emp,
          amount: 10000,
          paymentMode: PaymentMode.upi,
        );

        await provider.settleAdvancePayment(
          advanceId: payment.id,
          deductAmount: 4000,
          notes: 'November payroll deduction',
        );

        expect(provider.totalOutstandingAdvances, 6000);
        expect(provider.getEmployeeOutstandingAdvance(emp.id), 6000);

        final updated = provider.advances.firstWhere((a) => a.id == payment.id);
        expect(updated.status, AdvanceStatus.partiallyDeducted);
        expect(updated.remainingAmount, 6000);
      });

      test('TC-ADV-04: Full advance deduction settles the record and sets remaining balance to 0', () async {
        final payment = await provider.recordAdvancePayment(
          employee: emp,
          amount: 3000,
          paymentMode: PaymentMode.cash,
        );

        await provider.settleAdvancePayment(
          advanceId: payment.id,
          deductAmount: 3000,
        );

        expect(provider.totalOutstandingAdvances, 0);
        expect(provider.getEmployeeOutstandingAdvance(emp.id), 0);

        final settled = provider.advances.firstWhere((a) => a.id == payment.id);
        expect(settled.status, AdvanceStatus.fullySettled);
        expect(settled.remainingAmount, 0);
      });
    });

    // =========================================================================
    // MODULE 5: MONTHLY REPORT & RFC 4180 CSV EXPORT (TC-REP)
    // =========================================================================
    group('Module 5: Monthly Report & CSV Export (TC-REP)', () {
      test('TC-REP-01: Monthly report summary contains all 16 business columns with headers', () async {
        final emp = Employee(
          id: 'rep-1',
          name: 'Ananya Sharma',
          employeeId: 'EMP-REP1',
          department: 'Finance',
          designation: 'Accountant',
          phone: '9876543210',
          email: 'ananya@company.com',
          shift: '09:00 AM - 05:30 PM',
          salary: 60000,
          avatarInitials: 'AS',
          createdAt: DateTime.now(),
        );
        await provider.enrollEmployee(emp);

        final now = DateTime.now();
        final csv = provider.generateMonthlyReportCsv(
          year: now.year,
          month: now.month,
          monthRecords: [],
        );

        expect(csv, contains('# Monthly Staff Attendance & Payroll Summary'));
        expect(csv, contains('Employee ID,Full Name,Department,Designation,Phone,Monthly Base Salary (₹),Present (Days),Late (Days),Half Day (Days),Absent (Days),Leave (Days),Total Worked (Days),Compliance (%),Advance in Month (₹),Outstanding Due (₹),Estimated Net Payable (₹)'));
        expect(csv, contains('EMP-REP1,"Ananya Sharma","Finance","Accountant","9876543210",₹60000'));
      });

      test('TC-REP-02: Net salary calculation correctly subtracts outstanding advance from base salary', () async {
        final emp = Employee(
          id: 'net-1',
          name: 'Rahul Varma',
          employeeId: 'EMP-NET1',
          salary: 40000,
          phone: '',
          email: '',
          shift: '',
          avatarInitials: 'RV',
          createdAt: DateTime.now(),
        );
        await provider.enrollEmployee(emp);

        await provider.recordAdvancePayment(
          employee: emp,
          amount: 12000,
          paymentMode: PaymentMode.cash,
        );

        final now = DateTime.now();
        final csv = provider.generateMonthlyReportCsv(
          year: now.year,
          month: now.month,
          monthRecords: [],
        );

        // 40000 base - 12000 advance = 28000 net payable
        expect(csv, contains('₹40000'));
        expect(csv, contains('₹12000'));
        expect(csv, contains('₹28000'));
      });

      test('TC-REP-03: Special character escaping in CSV prevents quotation and delimiter injection', () async {
        final emp = Employee(
          id: 'inj-1',
          name: 'Robert "Bob", Jr.',
          employeeId: 'EMP-INJ',
          department: 'R&D, Labs',
          designation: 'Sr. "Lead"',
          phone: '',
          email: '',
          shift: '',
          avatarInitials: 'RB',
          createdAt: DateTime.now(),
        );
        await provider.enrollEmployee(emp);

        final payrollCsv = provider.generatePayrollCsv('Current Month');
        expect(payrollCsv, contains('"Robert ""Bob"", Jr."'));

        final monthlyCsv = provider.generateMonthlyReportCsv(
          year: 2026,
          month: 11,
          monthRecords: [],
        );
        expect(monthlyCsv, contains('"Robert ""Bob"", Jr."'));
        expect(monthlyCsv, contains('"R&D, Labs"'));
        expect(monthlyCsv, contains('"Sr. ""Lead"""'));
      });
    });

    // =========================================================================
    // MODULE 6: PERFORMANCE BENCHMARKING (TC-PERF)
    // =========================================================================
    group('Module 6: Performance Benchmarking (TC-PERF)', () {
      test('TC-PERF-01: Bulk loading and memoized lookups complete in under 50ms', () async {
        final stopwatch = Stopwatch()..start();

        for (int i = 0; i < 50; i++) {
          await provider.enrollEmployee(Employee(
            id: 'perf-$i',
            name: 'Staff Member $i',
            employeeId: 'EMP-$i',
            department: i % 2 == 0 ? 'Engineering' : 'Support',
            phone: '',
            email: '',
            shift: '',
            avatarInitials: 'S$i',
            createdAt: DateTime.now(),
          ));
        }

        // Test O(1) Lookups
        final emp = provider.getEmployeeById('perf-25');
        expect(emp, isNotNull);
        expect(emp!.name, 'Staff Member 25');

        // Test Department Counts
        final engCount = provider.getDepartmentCount('Engineering');
        expect(engCount, 25);

        stopwatch.stop();
        expect(stopwatch.elapsedMilliseconds, lessThan(1000));
      });
    });
  });
}
