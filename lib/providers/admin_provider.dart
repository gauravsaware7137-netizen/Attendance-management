import 'dart:async';
import 'package:flutter/material.dart';
import '../models/advance_payment.dart';
import '../models/attendance_record.dart';
import '../models/employee.dart';
import '../models/inventory_item.dart';
import '../services/biometric_service.dart';
import '../services/firebase_attendance_service.dart';
import '../utils/date_utils.dart';

class AdminProvider extends ChangeNotifier {
  final FirebaseAttendanceService _service;
  final BiometricService _biometricService;

  // Staff State & O(1) Maps
  List<Employee> _employees = [];
  final Map<String, Employee> _employeesById = {};
  final Map<String, Employee> _employeesByCode = {};

  // Attendance State & O(1) Maps
  List<AttendanceRecord> _dailyRecords = [];
  final Map<String, AttendanceRecord> _dailyRecordsByEmpId = {};

  // Advances State & O(1) Maps
  List<AdvancePayment> _advances = [];
  final Map<String, List<AdvancePayment>> _advancesByEmployeeId = {};
  final Map<String, double> _outstandingBalanceByEmpId = {};

  // Inventory State & O(1) Maps
  List<InventoryItem> _inventoryItems = [];
  final Map<String, InventoryItem> _inventoryItemsById = {};
  List<InventoryTransaction> _inventoryTransactions = [];
  String _inventoryCategoryFilter = 'All';
  String _inventorySearchQuery = '';
  List<InventoryItem>? _cachedFilteredInventory;
  InventoryItem? _cachedStockItem;

  int _mainTabIndex = 0;
  int _employeeSubTabIndex = 0;
  DateTime _selectedDate = DateTime.now();
  String? _selectedDepartment;
  String _searchQuery = '';
  bool _isLoading = true;

  // Memoized getters
  List<Employee>? _cachedFilteredEmployees;
  List<String>? _cachedDepartments;
  Map<String, int>? _cachedDepartmentCounts;

  // Cached Attendance KPI Counters
  int _presentCount = 0;
  int _lateCount = 0;
  int _onLeaveCount = 0;
  int _halfDayCount = 0;
  int _absentCount = 0;

  // Cached Advance KPI Counters
  double _totalOutstandingAdvances = 0.0;
  double _totalAdvancesDisbursedThisMonth = 0.0;
  int _activeBorrowersCount = 0;

  // Security & App Lock State (Unlocked by default for easy, normal usage)
  bool _isLocked = false;
  String _adminPin = '1234';
  bool _requirePin = false;
  bool _isBiometricsAvailable = false;
  bool _isBiometricsEnabled = false;
  String _companyName = 'ATTENDANCE MANAGEMENT SYSTEM';
  String _companyAddress = 'Executive Office • Corporate Headquarters';

  StreamSubscription<List<Employee>>? _empSubscription;
  StreamSubscription<List<AttendanceRecord>>? _attSubscription;
  StreamSubscription<List<AdvancePayment>>? _advSubscription;
  StreamSubscription<List<InventoryItem>>? _invSubscription;
  StreamSubscription<List<InventoryTransaction>>? _txSubscription;

  final Completer<void> _initCompleter = Completer<void>();
  Future<void> get initialized => _initCompleter.future;

  AdminProvider(this._service, {BiometricService? biometricService})
      : _biometricService = biometricService ?? BiometricService() {
    _init();
  }

  bool get isLoading => _isLoading;
  int get mainTabIndex => _mainTabIndex;
  int get employeeSubTabIndex => _employeeSubTabIndex;

  void setEmployeeSubTabIndex(int subIndex) {
    if (_employeeSubTabIndex != subIndex) {
      _employeeSubTabIndex = subIndex;
      notifyListeners();
    }
  }

  void navigateToEmployeeManagement([int subTab = 0]) {
    _mainTabIndex = 1;
    _employeeSubTabIndex = subTab;
    notifyListeners();
  }

  void navigateToInventory() {
    _mainTabIndex = 2;
    notifyListeners();
  }

  void setMainTabIndex(int index) {
    if (index == 0) {
      _mainTabIndex = 0;
      goToToday();
    } else if (index == 1) {
      // Index 1 routes to EmployeeManagement (screen 1). If called via legacy Attendance, subTab 1:
      _mainTabIndex = 1;
      _employeeSubTabIndex = 1;
    } else if (index == 2) {
      // Legacy index 2 was Staff Directory -> EmployeeManagement, subTab 0
      _mainTabIndex = 1;
      _employeeSubTabIndex = 0;
    } else if (index == 3) {
      // Legacy index 3 was Advances -> EmployeeManagement, subTab 2
      _mainTabIndex = 1;
      _employeeSubTabIndex = 2;
    } else if (index == 4) {
      // Inventory (screen 2 in unified 3-screen suite)
      _mainTabIndex = 2;
    } else if (index == 5) {
      // Legacy index 5 was Reports -> EmployeeManagement, subTab 3
      _mainTabIndex = 1;
      _employeeSubTabIndex = 3;
    } else {
      _mainTabIndex = index;
    }
    notifyListeners();
  }

  List<Employee> get employees => _employees;
  List<AttendanceRecord> get dailyRecords => _dailyRecords;
  List<AdvancePayment> get advances => _advances;
  DateTime get selectedDate => _selectedDate;
  String? get selectedDepartment => _selectedDepartment;
  String get searchQuery => _searchQuery;

  // Advance KPI getters
  double get totalOutstandingAdvances => _totalOutstandingAdvances;
  double get totalAdvancesDisbursedThisMonth => _totalAdvancesDisbursedThisMonth;
  int get activeBorrowersCount => _activeBorrowersCount;

  // Inventory State Getters
  List<InventoryItem> get inventoryItems => _inventoryItems;
  List<InventoryTransaction> get inventoryTransactions => _inventoryTransactions;
  String get inventoryCategoryFilter => _inventoryCategoryFilter;
  String get inventorySearchQuery => _inventorySearchQuery;
  int get totalInventoryItemsCount => _inventoryItems.length;
  int get lowStockItemsCount => _inventoryItems.where((i) => i.isLowStock || i.isOutOfStock).length;

  /// Checks whether today's staff attendance has pending / unmarked records.
  bool get isAttendancePendingToday {
    if (totalEmployeesCount == 0) return false;
    final now = DateTime.now();
    final isToday = AppDateUtils.isSameDay(_selectedDate, now);
    final count = isToday
        ? _dailyRecords.length
        : _service.getLocalRecordsForDate(now).length;
    return count < totalEmployeesCount;
  }

  /// Total active alert count for the notification bell (Low stock alerts + daily attendance reminder)
  int get totalAlertsCount =>
      lowStockItemsCount + (isAttendancePendingToday ? 1 : 0);
  int get totalAssignedItemsCount => _inventoryItems.fold<int>(0, (sum, i) => sum + i.assignedCount);
  double get totalInventoryStockValue => _inventoryItems.fold<double>(0.0, (sum, i) => sum + i.totalStockValue);
  List<InventoryItem> get lowStockItems => _inventoryItems.where((i) => i.isLowStock || i.isOutOfStock).toList();
  InventoryItem? getInventoryItemById(String id) => _inventoryItemsById[id];

  List<String> get inventoryCategories {
    final set = <String>{'All'};
    for (final item in _inventoryItems) {
      if (item.category.trim().isNotEmpty) {
        set.add(item.category.trim());
      }
    }
    return set.toList();
  }

  List<InventoryItem> get filteredInventoryItems {
    if (_cachedFilteredInventory != null) return _cachedFilteredInventory!;

    final query = _inventorySearchQuery.trim().toLowerCase();
    final cat = _inventoryCategoryFilter.trim();
    final hasCatFilter = cat.isNotEmpty && cat != 'All';

    final result = _inventoryItems.where((item) {
      if (hasCatFilter && item.category.toLowerCase() != cat.toLowerCase()) {
        return false;
      }
      if (query.isEmpty) return true;
      return item.name.toLowerCase().contains(query) ||
          item.itemCode.toLowerCase().contains(query) ||
          item.location.toLowerCase().contains(query);
    }).toList();

    _cachedFilteredInventory = result;
    return result;
  }

  void setInventoryCategoryFilter(String category) {
    if (_inventoryCategoryFilter != category) {
      _inventoryCategoryFilter = category;
      _cachedFilteredInventory = null;
      notifyListeners();
    }
  }

  void setInventorySearchQuery(String query) {
    _inventorySearchQuery = query;
    _cachedFilteredInventory = null;
    notifyListeners();
  }

  // Security getters
  bool get isLocked => _isLocked;
  bool get requirePin => _requirePin;
  String get adminPin => _adminPin;
  bool get isBiometricsAvailable => _isBiometricsAvailable;
  bool get isBiometricsEnabled => _isBiometricsEnabled;
  String get companyName => _companyName;
  String get companyAddress => _companyAddress;

  Future<void> updateCompanyProfile({
    required String name,
    required String address,
  }) async {
    _companyName = name.trim().isEmpty ? 'ATTENDANCE MANAGEMENT SYSTEM' : name.trim();
    _companyAddress = address.trim().isEmpty ? 'Executive Office • Corporate Headquarters' : address.trim();
    await _service.localStorage.setCompanyName(_companyName);
    await _service.localStorage.setCompanyAddress(_companyAddress);
    notifyListeners();
  }

  Future<void> setBiometricsEnabled(bool enabled) async {
    _isBiometricsEnabled = enabled;
    await _service.localStorage.setBiometricsEnabled(enabled);
    notifyListeners();
  }

  Future<bool> unlockWithBiometrics() async {
    final success = await _biometricService.authenticate();
    if (success) {
      _isLocked = false;
      notifyListeners();
      return true;
    }
    return false;
  }

  void lockApp() {
    _isLocked = true;
    _requirePin = true;
    notifyListeners();
  }

  bool unlockApp(String pin) {
    if (pin.trim() == _adminPin.trim()) {
      _isLocked = false;
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<void> setAdminPin(String newPin) async {
    final cleanPin = newPin.trim();
    if (cleanPin.length != 4) {
      throw ArgumentError('PIN must be exactly 4 digits');
    }
    _adminPin = cleanPin;
    notifyListeners();
    await _service.saveAdminPin(cleanPin);
  }

  void toggleRequirePin(bool value) {
    _requirePin = value;
    if (!value) {
      _isLocked = false;
    }
    notifyListeners();
  }

  // Filtered employees list (Memoized for zero redundant loops during rebuilds)
  List<Employee> get filteredEmployees {
    if (_cachedFilteredEmployees != null) {
      return _cachedFilteredEmployees!;
    }

    final query = _searchQuery.trim().toLowerCase();
    final dept = _selectedDepartment;
    final hasDeptFilter = dept != null && dept.isNotEmpty && dept != 'All';

    if (query.isEmpty && !hasDeptFilter) {
      _cachedFilteredEmployees = _employees;
      return _employees;
    }

    final result = _employees.where((e) {
      if (hasDeptFilter && e.department.toLowerCase() != dept.toLowerCase()) return false;
      if (query.isEmpty) return true;
      return e.name.toLowerCase().contains(query) ||
          e.employeeId.toLowerCase().contains(query);
    }).toList();

    _cachedFilteredEmployees = result;
    return result;
  }

  /// Filters a list of employees by their attendance status for the selected date.
  /// Consistent with KPI counters (unmarked records are accounted for under absent).
  List<Employee> filterByStatus(List<Employee> list, String statusFilter) {
    if (statusFilter == 'All') return list;
    return list.where((emp) {
      final rec = getRecordForEmployee(emp.id);
      switch (statusFilter) {
        case 'Present':
          return rec?.status == AttendanceStatus.present;
        case 'Late':
          return rec?.status == AttendanceStatus.late;
        case 'Absent':
          return rec == null || rec.status == AttendanceStatus.absent;
        case 'Leave':
          return rec?.status == AttendanceStatus.onLeave;
        case 'Half Day':
          return rec?.status == AttendanceStatus.halfDay;
        default:
          return true;
      }
    }).toList();
  }

  // Get all unique departments (Memoized)
  List<String> get departments {
    if (_cachedDepartments != null) {
      return _cachedDepartments!;
    }
    final depts = _employees.map((e) => e.department).toSet().toList();
    depts.sort();
    _cachedDepartments = ['All', ...depts];
    return _cachedDepartments!;
  }

  // Memoized O(1) department employee count map
  Map<String, int> get departmentCounts {
    if (_cachedDepartmentCounts != null) {
      return _cachedDepartmentCounts!;
    }
    final counts = <String, int>{'All': _employees.length};
    for (final e in _employees) {
      final d = e.department.trim();
      final key = d.isEmpty ? 'General' : d;
      counts[key] = (counts[key] ?? 0) + 1;
    }
    _cachedDepartmentCounts = counts;
    return counts;
  }

  // Fast O(1) lookup of staff count in a specific department
  int getDepartmentCount(String dept) {
    if (dept.toLowerCase() == 'all') return _employees.length;
    final counts = departmentCounts;
    for (final entry in counts.entries) {
      if (entry.key.toLowerCase() == dept.toLowerCase()) {
        return entry.value;
      }
    }
    return 0;
  }

  // O(1) Constant Time Employee Lookup by ID or Code
  Employee? getEmployeeById(String id) {
    return _employeesById[id] ?? _employeesByCode[id];
  }

  // O(1) Constant Time Attendance Record Lookup by Employee ID
  AttendanceRecord? getRecordForEmployee(String employeeId) {
    return _dailyRecordsByEmpId[employeeId];
  }

  // O(1) Outstanding Advance Balance for an Employee
  double getEmployeeOutstandingAdvance(String employeeId) {
    return _outstandingBalanceByEmpId[employeeId] ?? 0.0;
  }

  // Advances for a specific employee
  List<AdvancePayment> getAdvancesForEmployee(String employeeId) {
    return _advancesByEmployeeId[employeeId] ?? const [];
  }

  /// Calculates attendance rate (0.0 to 1.0) for a specific date
  double getAttendanceRateForDate(DateTime date) {
    final total = totalEmployeesCount;
    if (total == 0) return 0.0;
    if (AppDateUtils.isSameDay(date, _selectedDate)) {
      return (_presentCount / total).clamp(0.0, 1.0);
    }
    final records = _service.getLocalRecordsForDate(date);
    if (records.isEmpty) return 0.0;
    final attended = records.where((r) =>
        r.status == AttendanceStatus.present ||
        r.status == AttendanceStatus.late ||
        r.status == AttendanceStatus.halfDay).length;
    return (attended / total).clamp(0.0, 1.0);
  }

  // --- KPI STATS ---
  int get totalEmployeesCount => _employees.length;
  int get presentCount => _presentCount;
  int get lateCount => _lateCount;
  int get onLeaveCount => _onLeaveCount;
  int get halfDayCount => _halfDayCount;
  int get absentCount => _absentCount;

  void _recalculateKpis() {
    int p = 0;
    int l = 0;
    int ol = 0;
    int hd = 0;
    int ab = 0;

    for (final r in _dailyRecords) {
      switch (r.status) {
        case AttendanceStatus.present:
          p++;
          break;
        case AttendanceStatus.late:
          l++;
          break;
        case AttendanceStatus.onLeave:
          ol++;
          break;
        case AttendanceStatus.halfDay:
          hd++;
          break;
        case AttendanceStatus.absent:
          ab++;
          break;
      }
    }

    _presentCount = p;
    _lateCount = l;
    _onLeaveCount = ol;
    _halfDayCount = hd;

    final unmarked = totalEmployeesCount - _dailyRecords.length;
    _absentCount = (unmarked > 0 ? unmarked : 0) + ab;
  }

  void _updateEmployeesInternal(List<Employee> list) {
    final seen = <String>{};
    final deduped = <Employee>[];
    for (final e in list) {
      final key = e.id.isNotEmpty ? e.id : e.employeeId.toUpperCase();
      if (seen.add(key)) {
        deduped.add(e);
      }
    }

    _employees = deduped;
    _employeesById.clear();
    _employeesByCode.clear();
    for (final e in deduped) {
      _employeesById[e.id] = e;
      _employeesByCode[e.employeeId] = e;
    }
    _cachedFilteredEmployees = null;
    _cachedDepartments = null;
    _cachedDepartmentCounts = null;
    _recalculateKpis();
  }

  void _recalculateAdvancesInternal(List<AdvancePayment> list) {
    // Deduplicate advances by ID to prevent duplicate items from stream & local race conditions
    final seen = <String>{};
    final deduped = <AdvancePayment>[];
    for (final adv in list) {
      if (adv.id.isNotEmpty && seen.add(adv.id)) {
        deduped.add(adv);
      } else if (adv.id.isEmpty) {
        deduped.add(adv);
      }
    }

    _advances = deduped;
    _advancesByEmployeeId.clear();
    _outstandingBalanceByEmpId.clear();

    double totalOut = 0.0;
    double disbursedThisMonth = 0.0;
    final now = DateTime.now();

    for (final adv in deduped) {
      // Group by employee
      _advancesByEmployeeId.putIfAbsent(adv.employeeId, () => []).add(adv);

      // Aggregate outstanding
      if (adv.isOutstanding) {
        final current = _outstandingBalanceByEmpId[adv.employeeId] ?? 0.0;
        _outstandingBalanceByEmpId[adv.employeeId] = current + adv.remainingAmount;
        totalOut += adv.remainingAmount;
      }

      // Disbursed in current calendar month
      if (adv.date.year == now.year && adv.date.month == now.month && adv.status != AdvanceStatus.cancelled) {
        disbursedThisMonth += adv.amount;
      }
    }

    _totalOutstandingAdvances = totalOut;
    _totalAdvancesDisbursedThisMonth = disbursedThisMonth;
    int activeBorrowers = 0;
    for (final bal in _outstandingBalanceByEmpId.values) {
      if (bal > 0.001) activeBorrowers++;
    }
    _activeBorrowersCount = activeBorrowers;
  }

  void _updateDailyRecordsInternal(List<AttendanceRecord> records) {
    _dailyRecords = records;
    _dailyRecordsByEmpId.clear();
    for (final r in records) {
      _dailyRecordsByEmpId[r.employeeId] = r;
    }
    _recalculateKpis();
  }

  // --- ACTIONS ---

  void setSelectedDate(DateTime date) {
    if (AppDateUtils.isSameDay(_selectedDate, date)) return;
    _selectedDate = date;
    _subscribeToAttendance(date);
    notifyListeners();
  }

  void previousDay() {
    setSelectedDate(_selectedDate.subtract(const Duration(days: 1)));
  }

  void nextDay() {
    setSelectedDate(_selectedDate.add(const Duration(days: 1)));
  }

  void goToToday() {
    setSelectedDate(DateTime.now());
  }

  Future<void> refreshDashboard() async {
    goToToday();
    final records = await _service.getAttendanceForDate(_selectedDate);
    _updateDailyRecordsInternal(records);
    notifyListeners();
  }

  bool verifyPin(String pin) {
    return pin.trim() == _adminPin.trim();
  }

  Future<void> clearAllData() async {
    await _service.clearAllData();
    _updateEmployeesInternal([]);
    _updateDailyRecordsInternal([]);
    _recalculateAdvancesInternal([]);
    _updateInventoryInternal([]);
    _inventoryTransactions = [];
    _cachedStockItem = null;
    notifyListeners();
  }

  Future<bool> clearAllDataWithPin(String pin) async {
    if (!verifyPin(pin)) {
      return false;
    }
    await clearAllData();
    return true;
  }

  void setDepartmentFilter(String? dept) {
    if (_selectedDepartment == dept) return;
    _selectedDepartment = dept;
    _cachedFilteredEmployees = null;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    _cachedFilteredEmployees = null;
    notifyListeners();
  }

  Future<void> enrollEmployee(Employee emp) async {
    final cleanName = emp.name.trim();
    if (cleanName.isEmpty) {
      throw ArgumentError('Employee name cannot be blank');
    }
    final sanitizedEmp = emp.copyWith(name: cleanName);
    final saved = await _service.addEmployee(sanitizedEmp);
    final existingIdx = _employees.indexWhere((e) => e.id == saved.id || e.employeeId == saved.employeeId);
    final updatedList = List<Employee>.from(_employees);
    if (existingIdx >= 0) {
      updatedList[existingIdx] = saved;
    } else {
      updatedList.add(saved);
    }
    _updateEmployeesInternal(updatedList);
    notifyListeners();
  }

  Future<void> updateEmployee(Employee emp) async {
    await _service.updateEmployee(emp);
    final idx = _employees.indexWhere((e) => e.id == emp.id);
    if (idx >= 0) {
      final updatedList = List<Employee>.from(_employees);
      updatedList[idx] = emp;
      _updateEmployeesInternal(updatedList);
      notifyListeners();
    }
  }

  Future<void> deleteEmployee(String id) async {
    await _service.deleteEmployee(id);
    final updatedList = _employees.where((e) => e.id != id).toList();
    _updateEmployeesInternal(updatedList);
    notifyListeners();
  }

  Future<void> markAttendance({
    required Employee employee,
    required AttendanceStatus status,
    DateTime? checkIn,
    DateTime? checkOut,
    String? mode,
    String? notes,
  }) async {
    final docId = '${employee.id}_${_service.formatDateKey(_selectedDate)}';
    final existing = _dailyRecordsByEmpId[employee.id];
    final now = DateTime.now();

    final resolvedCheckIn = checkIn ??
        existing?.checkInTime ??
        (status == AttendanceStatus.present || status == AttendanceStatus.late
            ? now
            : null);
    final resolvedCheckOut = checkOut ?? existing?.checkOutTime;
    final resolvedMode = mode ?? existing?.mode ?? 'Office';
    final resolvedNotes = notes ?? existing?.notes;

    final record = AttendanceRecord(
      id: docId,
      employeeId: employee.id,
      employeeName: employee.name,
      department: employee.department,
      date: _service.normalizeDate(_selectedDate),
      status: status,
      checkInTime: resolvedCheckIn,
      checkOutTime: resolvedCheckOut,
      mode: resolvedMode,
      notes: resolvedNotes,
    );

    // Optimistic local update
    _dailyRecordsByEmpId[employee.id] = record;
    final existingIdx = _dailyRecords.indexWhere((r) => r.employeeId == employee.id);
    if (existingIdx >= 0) {
      _dailyRecords[existingIdx] = record;
    } else {
      _dailyRecords.add(record);
    }
    _recalculateKpis();
    notifyListeners();

    await _service.markAttendance(record);
  }

  Future<void> saveAttendanceRecord(AttendanceRecord record) async {
    _dailyRecordsByEmpId[record.employeeId] = record;
    final existingIdx = _dailyRecords.indexWhere((r) => r.employeeId == record.employeeId);
    if (existingIdx >= 0) {
      _dailyRecords[existingIdx] = record;
    } else {
      _dailyRecords.add(record);
    }
    _recalculateKpis();
    notifyListeners();

    await _service.markAttendance(record);
  }

  Future<void> markAllPresent() async {
    await _service.bulkMarkPresent(_employees, _selectedDate);
    final updated = await _service.getAttendanceForDate(_selectedDate);
    _updateDailyRecordsInternal(updated);
    notifyListeners();
  }

  Future<List<AttendanceRecord>> getMonthlyAttendanceForEmployee({
    required String employeeId,
    required int year,
    required int month,
  }) async {
    return _service.getMonthlyAttendanceForEmployee(
      employeeId: employeeId,
      year: year,
      month: month,
    );
  }

  Future<List<AttendanceRecord>> getMonthlyAttendanceForAll({
    required int year,
    required int month,
  }) async {
    return _service.getMonthlyAttendanceForAll(
      year: year,
      month: month,
    );
  }

  double getMonthlyAdvancesForEmployee(String employeeId, int year, int month) {
    final empAdvances = _advancesByEmployeeId[employeeId];
    if (empAdvances == null || empAdvances.isEmpty) return 0.0;
    return empAdvances
        .where((a) =>
            a.date.year == year &&
            a.date.month == month &&
            a.status != AdvanceStatus.cancelled)
        .fold(0.0, (sum, a) => sum + a.amount);
  }

  double getTotalMonthlyAdvances(int year, int month) {
    return _advances
        .where((a) =>
            a.date.year == year &&
            a.date.month == month &&
            a.status != AdvanceStatus.cancelled)
        .fold(0.0, (sum, a) => sum + a.amount);
  }

  String generateMonthlyReportCsv({
    required int year,
    required int month,
    required List<AttendanceRecord> monthRecords,
    bool isDetailedDaily = false,
  }) {
    final buffer = StringBuffer();
    final monthName = AppDateUtils.getMonthName(month);
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final generatedOn = AppDateUtils.formatDateKey(DateTime.now());

    final recordsByEmpId = <String, List<AttendanceRecord>>{};
    for (final r in monthRecords) {
      recordsByEmpId.putIfAbsent(r.employeeId, () => []).add(r);
    }

    if (!isDetailedDaily) {
      final totalAdv = getTotalMonthlyAdvances(year, month);
      buffer.writeln('# Monthly Staff Attendance & Payroll Summary');
      buffer.writeln('# Month: $monthName $year | Total Days: $daysInMonth | Generated: $generatedOn');
      buffer.writeln('# Total Employees: $totalEmployeesCount | Advances in Month: ₹${totalAdv.toStringAsFixed(0)} | Total Outstanding Due: ₹${totalOutstandingAdvances.toStringAsFixed(0)}');
      buffer.writeln('Employee ID,Full Name,Department,Designation,Phone,Monthly Base Salary (₹),Present (Days),Late (Days),Half Day (Days),Absent (Days),Leave (Days),Total Worked (Days),Compliance (%),Advance in Month (₹),Outstanding Due (₹),Estimated Net Payable (₹)');

      for (final emp in _employees) {
        final empRecords = recordsByEmpId[emp.id] ?? [];
        int presentCount = 0;
        int lateCount = 0;
        int halfDayCount = 0;
        int absentCount = 0;
        int onLeaveCount = 0;

        for (final r in empRecords) {
          switch (r.status) {
            case AttendanceStatus.present:
              presentCount++;
              break;
            case AttendanceStatus.late:
              lateCount++;
              break;
            case AttendanceStatus.halfDay:
              halfDayCount++;
              break;
            case AttendanceStatus.absent:
              absentCount++;
              break;
            case AttendanceStatus.onLeave:
              onLeaveCount++;
              break;
          }
        }

        final totalWorked = presentCount + lateCount + halfDayCount;
        final compliance = daysInMonth > 0 ? ((totalWorked / daysInMonth) * 100).toStringAsFixed(1) : '0.0';
        final advInMonth = getMonthlyAdvancesForEmployee(emp.id, year, month);
        final outDue = getEmployeeOutstandingAdvance(emp.id);
        final salaryStr = emp.salary > 0 ? '₹${emp.salary.toStringAsFixed(0)}' : 'Not Set';
        final netPayable = emp.salary > 0 ? (emp.salary - outDue).clamp(0.0, double.infinity) : 0.0;
        final netPayableStr = emp.salary > 0 ? '₹${netPayable.toStringAsFixed(0)}' : '-';

        buffer.writeln(
          '${emp.employeeId},${_escapeCsv(emp.name)},${_escapeCsv(emp.department)},${_escapeCsv(emp.designation)},${_escapeCsv(emp.phone)},$salaryStr,$presentCount,$lateCount,$halfDayCount,$absentCount,$onLeaveCount,$totalWorked,$compliance%,₹${advInMonth.toStringAsFixed(0)},₹${outDue.toStringAsFixed(0)},$netPayableStr',
        );
      }
    } else {
      buffer.writeln('# Detailed Daily Attendance Log');
      buffer.writeln('# Month: $monthName $year | Generated: $generatedOn');
      buffer.writeln('Date,Employee ID,Full Name,Department,Status,Check-In,Check-Out,Work Mode,Notes');

      final sorted = List<AttendanceRecord>.from(monthRecords)
        ..sort((a, b) => a.date.compareTo(b.date));

      for (final r in sorted) {
        final dateKey = AppDateUtils.formatDateKey(r.date);
        final inTime = AppDateUtils.formatTimeOrFallback(r.checkInTime, '-');
        final outTime = AppDateUtils.formatTimeOrFallback(r.checkOutTime, '-');
        final mode = r.mode;
        final notes = _escapeCsv(r.notes ?? '');

        buffer.writeln(
          '$dateKey,${r.employeeId},${_escapeCsv(r.employeeName)},${_escapeCsv(r.department)},${r.status.name.toUpperCase()},$inTime,$outTime,$mode,$notes',
        );
      }
    }

    return buffer.toString();
  }

  /// Generates full month attendance CSV for a single specific employee
  String generateSingleEmployeeMonthlyCsv({
    required Employee employee,
    required int year,
    required int month,
    required List<AttendanceRecord> monthRecords,
  }) {
    final buffer = StringBuffer();
    final monthName = AppDateUtils.getMonthName(month);
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final generatedOn = AppDateUtils.formatDateKey(DateTime.now());

    final recordsByDay = <int, AttendanceRecord>{};
    int presentCount = 0;
    int lateCount = 0;
    int halfDayCount = 0;
    int absentCount = 0;
    int onLeaveCount = 0;

    for (final r in monthRecords) {
      if (r.employeeId == employee.id || r.employeeId == employee.employeeId) {
        recordsByDay[r.date.day] = r;
        switch (r.status) {
          case AttendanceStatus.present:
            presentCount++;
            break;
          case AttendanceStatus.late:
            lateCount++;
            break;
          case AttendanceStatus.halfDay:
            halfDayCount++;
            break;
          case AttendanceStatus.absent:
            absentCount++;
            break;
          case AttendanceStatus.onLeave:
            onLeaveCount++;
            break;
        }
      }
    }

    final totalWorked = presentCount + lateCount + halfDayCount;
    final advInMonth = getMonthlyAdvancesForEmployee(employee.id, year, month);
    final outDue = getEmployeeOutstandingAdvance(employee.id);
    final netPayable = employee.salary > 0 ? (employee.salary - outDue).clamp(0.0, double.infinity) : 0.0;
    final compliance = daysInMonth > 0 ? ((totalWorked / daysInMonth) * 100).toStringAsFixed(1) : '0.0';

    buffer.writeln('# -------------------------------------------------------------');
    buffer.writeln('# MONTHLY EMPLOYEE ATTENDANCE & PAYROLL REPORT');
    buffer.writeln('# -------------------------------------------------------------');
    buffer.writeln('# Employee Name       : ${employee.name}');
    buffer.writeln('# Employee ID         : ${employee.employeeId}');
    buffer.writeln('# Department          : ${employee.department}');
    buffer.writeln('# Designation         : ${employee.designation}');
    buffer.writeln('# Phone               : ${employee.phone}');
    buffer.writeln('# Shift               : ${employee.shift}');
    buffer.writeln('# Month & Year        : $monthName $year');
    buffer.writeln('# Total Calendar Days : $daysInMonth');
    buffer.writeln('# Report Generated On : $generatedOn');
    buffer.writeln('# -------------------------------------------------------------');
    buffer.writeln('# MONTHLY SUMMARY & PAYROLL CALCULATION');
    buffer.writeln('# Present Days        : $presentCount');
    buffer.writeln('# Late Days           : $lateCount');
    buffer.writeln('# Half Days           : $halfDayCount');
    buffer.writeln('# Absent Days         : $absentCount');
    buffer.writeln('# Leave Days          : $onLeaveCount');
    buffer.writeln('# Total Worked Days   : $totalWorked');
    buffer.writeln('# Attendance Rate     : $compliance%');
    buffer.writeln('# Monthly Base Salary : ₹${employee.salary.toStringAsFixed(0)}');
    buffer.writeln('# Advances in Month   : ₹${advInMonth.toStringAsFixed(0)}');
    buffer.writeln('# Outstanding Advance : ₹${outDue.toStringAsFixed(0)}');
    buffer.writeln('# Estimated Net Payout: ₹${netPayable.toStringAsFixed(0)}');
    buffer.writeln('# -------------------------------------------------------------');
    buffer.writeln('Day,Date,Day of Week,Status,Punch In,Punch Out,Duration,Work Mode,Notes');

    const dayNames = [
      'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'
    ];

    for (int d = 1; d <= daysInMonth; d++) {
      final curDate = DateTime(year, month, d);
      final dateKey = '$year-${month.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}';
      final dayOfWeek = dayNames[curDate.weekday - 1];
      final r = recordsByDay[d];

      String status = 'ABSENT';
      String inTime = '-';
      String outTime = '-';
      String durationStr = '-';
      String mode = 'Office';
      String notes = '';

      if (r != null) {
        status = r.status.name.toUpperCase();
        inTime = AppDateUtils.formatTimeOrFallback(r.checkInTime, '-');
        outTime = AppDateUtils.formatTimeOrFallback(r.checkOutTime, '-');
        if (r.workingDuration != null) {
          final hrs = r.workingDuration!.inHours;
          final mins = r.workingDuration!.inMinutes % 60;
          durationStr = '${hrs}h ${mins}m';
        }
        mode = r.mode;
        notes = _escapeCsv(r.notes ?? '');
      } else if (curDate.isAfter(DateTime.now())) {
        status = 'UPCOMING';
      }

      buffer.writeln('$d,$dateKey,$dayOfWeek,$status,$inTime,$outTime,$durationStr,$mode,$notes');
    }

    return buffer.toString();
  }

  // --- ADVANCE PAYMENT ACTIONS ---

  Future<AdvancePayment> recordAdvancePayment({
    required Employee employee,
    required double amount,
    required PaymentMode paymentMode,
    DateTime? date,
    String? notes,
    String disbursedBy = 'Admin',
  }) async {
    if (amount <= 0) {
      throw ArgumentError('Advance amount must be strictly greater than zero');
    }
    final now = DateTime.now();
    final payment = AdvancePayment(
      id: '',
      employeeId: employee.id,
      employeeName: employee.name,
      amount: amount,
      remainingAmount: amount,
      date: date ?? now,
      paymentMode: paymentMode,
      status: AdvanceStatus.disbursed,
      disbursedBy: disbursedBy,
      notes: notes,
      createdAt: now,
    );

    final saved = await _service.addAdvancePayment(payment);
    final existingIdx = _advances.indexWhere((a) => a.id == saved.id);
    final updatedList = List<AdvancePayment>.from(_advances);
    if (existingIdx >= 0) {
      updatedList[existingIdx] = saved;
    } else {
      updatedList.insert(0, saved);
    }
    _recalculateAdvancesInternal(updatedList);
    notifyListeners();
    return saved;
  }

  Future<void> settleAdvancePayment({
    required String advanceId,
    required double deductAmount,
    String? notes,
    String? payrollMonth,
  }) async {
    if (deductAmount <= 0) {
      throw ArgumentError('Deduction amount must be strictly greater than zero');
    }
    await _service.settleAdvancePayment(
      advanceId,
      deductAmount,
      notes: notes,
      payrollMonth: payrollMonth,
    );
    final list = await _service.getAdvancePayments();
    _recalculateAdvancesInternal(list);
    notifyListeners();
  }

  Future<void> deleteAdvancePayment(String advanceId) async {
    await _service.deleteAdvancePayment(advanceId);
    final updatedList = _advances.where((a) => a.id != advanceId).toList();
    _recalculateAdvancesInternal(updatedList);
    notifyListeners();
  }

  static String _escapeCsv(dynamic val) {
    if (val == null) return '""';
    final str = val.toString();
    return '"${str.replaceAll('"', '""')}"';
  }

  /// Generates Stock Report CSV for a specified range: 'month', '6month', or 'year'
  String generateStockReportCsv({
    required String rangeType, // 'month', '6month', 'year'
    DateTime? selectedMonth,
  }) {
    final now = DateTime.now();
    DateTime startDate;
    DateTime endDate = DateTime(now.year, now.month, now.day, 23, 59, 59);
    String periodTitle;
    final item = stockItem;

    if (rangeType == '6month') {
      startDate = DateTime(now.year, now.month - 5, 1);
      final startMonth = AppDateUtils.getMonthName(startDate.month);
      final endMonth = AppDateUtils.getMonthName(now.month);
      periodTitle =
          'Last 6 Months ($startMonth ${startDate.year} - $endMonth ${now.year})';
    } else if (rangeType == 'year') {
      startDate = DateTime(now.year, 1, 1);
      periodTitle = 'Full Year ${now.year}';
    } else {
      // Month
      final target = selectedMonth ?? now;
      startDate = DateTime(target.year, target.month, 1);
      final lastDay = DateTime(target.year, target.month + 1, 0).day;
      endDate = DateTime(target.year, target.month, lastDay, 23, 59, 59);
      final monthName = AppDateUtils.getMonthName(target.month);
      periodTitle = '$monthName ${target.year}';
    }

    final filteredTx = _inventoryTransactions.where((tx) {
      return !tx.date.isBefore(startDate) && !tx.date.isAfter(endDate);
    }).toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    int totalAdded = 0;
    int totalReduced = 0;

    for (final tx in filteredTx) {
      if (tx.type == InventoryTransactionType.restock ||
          (tx.type == InventoryTransactionType.adjustment && tx.quantity > 0) ||
          tx.type == InventoryTransactionType.returnItem) {
        totalAdded += tx.quantity.abs();
      } else {
        totalReduced += tx.quantity.abs();
      }
    }

    final netChange = totalAdded - totalReduced;
    final generatedOn =
        '${AppDateUtils.formatDayMonthYear(now)} ${AppDateUtils.formatTime12(now)}';

    final buffer = StringBuffer();
    buffer.writeln(
        '# =========================================================================');
    buffer.writeln('# STOCK INVENTORY & TRANSACTION REPORT');
    buffer.writeln(
        '# =========================================================================');
    buffer.writeln('# Stock Item Name        : ${item.name}');
    buffer.writeln('# Item Code              : ${item.itemCode}');
    buffer.writeln('# Unit                   : ${item.unit}');
    buffer.writeln('# Reporting Period       : $periodTitle');
    buffer.writeln('# Report Generated On    : $generatedOn');
    buffer.writeln('# Current In-Stock Qty   : ${item.quantity} ${item.unit}');
    buffer.writeln('# Total Added in Period  : +$totalAdded ${item.unit}');
    buffer.writeln('# Total Reduced / Sold   : -$totalReduced ${item.unit}');
    buffer.writeln(
        '# Net Period Change      : ${netChange >= 0 ? "+" : ""}$netChange ${item.unit}');
    buffer.writeln('# Total Transactions Log : ${filteredTx.length}');
    buffer.writeln(
        '# =========================================================================');
    buffer.writeln(
        'Date,Time,Transaction Type,Bundles Added,Bundles Reduced,Party / Customer Name,Notes,Recorded By');

    for (final tx in filteredTx) {
      final dateStr = AppDateUtils.formatDayMonthYear(tx.date);
      final timeStr = AppDateUtils.formatTime12(tx.date);

      String typeLabel;
      String addedCol = '-';
      String reducedCol = '-';

      switch (tx.type) {
        case InventoryTransactionType.restock:
          typeLabel = 'Stock Added';
          addedCol = '+${tx.quantity}';
          break;
        case InventoryTransactionType.issue:
          typeLabel = tx.employeeName != null && tx.employeeName!.isNotEmpty
              ? 'Sold to Customer'
              : 'Stock Reduced';
          reducedCol = '-${tx.quantity}';
          break;
        case InventoryTransactionType.returnItem:
          typeLabel = 'Stock Returned';
          addedCol = '+${tx.quantity}';
          break;
        case InventoryTransactionType.damaged:
          typeLabel = 'Damaged / Discarded';
          reducedCol = '-${tx.quantity}';
          break;
        case InventoryTransactionType.adjustment:
          typeLabel = 'Adjustment';
          if (tx.quantity >= 0) {
            addedCol = '+${tx.quantity}';
          } else {
            reducedCol = '${tx.quantity}';
          }
          break;
      }

      final party = _escapeCsv(tx.employeeName ?? '-');
      final notes = _escapeCsv(tx.notes ?? '');
      final recordedBy = _escapeCsv(tx.recordedBy);

      buffer.writeln(
          '$dateStr,$timeStr,$typeLabel,$addedCol,$reducedCol,$party,$notes,$recordedBy');
    }

    return buffer.toString();
  }

  // Generate CSV text for Payroll / Accounting Export with Advance Deductions
  String generatePayrollCsv(String periodName) {
    final buffer = StringBuffer();
    final dateStr = AppDateUtils.formatDateKey(_selectedDate);

    buffer.writeln('# Attendance & Payroll Ledger Export');
    buffer.writeln('# Period: $periodName | Report Date: $dateStr');
    buffer.writeln(
      '# Total Employees: $totalEmployeesCount | Present: $presentCount | '
      'Late: $lateCount | Absent: $absentCount | Leave: $onLeaveCount | '
      'Total Outstanding Advances: ₹${totalOutstandingAdvances.toStringAsFixed(0)}',
    );
    buffer.writeln('Employee ID,Full Name,Phone,Email,Status,Check-In,Check-Out,Work Mode,Outstanding Advance (₹),Notes');

    for (final emp in _employees) {
      final rec = _dailyRecordsByEmpId[emp.id];
      final statusStr = rec?.status.name.toUpperCase() ?? 'NOT MARKED';
      final inStr = AppDateUtils.formatTimeOrFallback(rec?.checkInTime, '-');
      final outStr = AppDateUtils.formatTimeOrFallback(rec?.checkOutTime, '-');
      final modeStr = rec?.mode ?? 'Office';
      final advanceBal = getEmployeeOutstandingAdvance(emp.id);
      final advanceStr = advanceBal > 0 ? '₹${advanceBal.toStringAsFixed(0)}' : '₹0';
      final notesStr = _escapeCsv(rec?.notes ?? '');

      buffer.writeln(
        '${emp.employeeId},${_escapeCsv(emp.name)},${_escapeCsv(emp.phone)},${_escapeCsv(emp.email)},$statusStr,$inStr,$outStr,$modeStr,$advanceStr,$notesStr',
      );
    }

    return buffer.toString();
  }

  // --- INVENTORY ACTIONS ---

  void _updateInventoryInternal(List<InventoryItem> list) {
    _inventoryItems = List.from(list);
    _inventoryItemsById.clear();
    for (final item in list) {
      _inventoryItemsById[item.id] = item;
    }
    _cachedFilteredInventory = null;
    _cachedStockItem = null;
  }

  Future<InventoryItem> addInventoryItem(InventoryItem item) async {
    final saved = await _service.addInventoryItem(item);
    _inventoryItems.add(saved);
    _inventoryItemsById[saved.id] = saved;
    _cachedFilteredInventory = null;
    _cachedStockItem = null;
    notifyListeners();
    return saved;
  }

  Future<void> updateInventoryItem(InventoryItem item) async {
    await _service.updateInventoryItem(item);
    final idx = _inventoryItems.indexWhere((i) => i.id == item.id);
    if (idx >= 0) {
      _inventoryItems[idx] = item;
      _inventoryItemsById[item.id] = item;
      _cachedFilteredInventory = null;
      _cachedStockItem = null;
      notifyListeners();
    }
  }

  Future<void> deleteInventoryItem(String id) async {
    await _service.deleteInventoryItem(id);
    _inventoryItems.removeWhere((i) => i.id == id);
    _inventoryItemsById.remove(id);
    _cachedFilteredInventory = null;
    _cachedStockItem = null;
    notifyListeners();
  }

  Future<void> restockInventoryItem({
    required String itemId,
    required int quantity,
    String? notes,
  }) async {
    await _service.restockItem(
      itemId: itemId,
      quantity: quantity,
      notes: notes,
    );
    final list = await _service.getInventoryItems();
    _updateInventoryInternal(list);
    _inventoryTransactions = await _service.getInventoryTransactions();
    notifyListeners();
  }

  /// Primary stock item for single-product stock management (O(1) Memoized)
  InventoryItem get stockItem {
    if (_cachedStockItem != null) return _cachedStockItem!;
    final match = _inventoryItems.firstWhere(
      (i) {
        final lower = i.name.toLowerCase();
        return lower == 'stock' ||
            lower.contains('stock') ||
            lower.contains('kurkure') ||
            i.itemCode == 'STK-001';
      },
      orElse: () => InventoryItem(
        id: 'stock_bundle_main',
        name: 'Stock',
        itemCode: 'STK-001',
        category: 'General',
        quantity: 0,
        unit: 'Bundles',
        minStockAlert: 0,
        unitPrice: 0.0,
        location: 'Main Storage',
        createdAt: DateTime.fromMillisecondsSinceEpoch(0),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(0),
      ),
    );
    _cachedStockItem = match;
    return match;
  }

  /// Backward-compatible alias
  InventoryItem get kurkureItem => stockItem;

  Future<void> reduceStockItem({
    required String itemId,
    required int quantity,
    String? customerName,
    String? notes,
  }) async {
    await _service.reduceStockItem(
      itemId: itemId,
      quantity: quantity,
      customerName: customerName,
      notes: notes,
    );
    final list = await _service.getInventoryItems();
    _updateInventoryInternal(list);
    _inventoryTransactions = await _service.getInventoryTransactions();
    notifyListeners();
  }

  /// Direct adjustment for Stock (positive to add, negative to reduce)
  Future<void> adjustStock(int delta, {String? customerName, String? notes}) async {
    InventoryItem target = stockItem;
    if (!_inventoryItems.any((i) => i.id == target.id)) {
      target = await addInventoryItem(InventoryItem(
        id: target.id,
        name: target.name,
        itemCode: target.itemCode,
        category: target.category,
        quantity: target.quantity,
        unit: target.unit,
        minStockAlert: target.minStockAlert,
        unitPrice: target.unitPrice,
        location: target.location,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ));
    }
    if (delta > 0) {
      await restockInventoryItem(
        itemId: target.id,
        quantity: delta,
        notes: notes ?? 'Added $delta bundles to stock',
      );
    } else if (delta < 0) {
      await reduceStockItem(
        itemId: target.id,
        quantity: delta.abs(),
        customerName: customerName,
        notes: notes ??
            (customerName != null && customerName.isNotEmpty
                ? 'Sold to $customerName (${delta.abs()} bundles)'
                : 'Sold / reduced ${delta.abs()} bundles'),
      );
    }
  }

  /// Backward-compatible alias
  Future<void> adjustKurkureStock(int delta, {String? customerName, String? notes}) =>
      adjustStock(delta, customerName: customerName, notes: notes);

  Future<void> issueInventoryItem({
    required String itemId,
    required String employeeId,
    required String employeeName,
    required int quantity,
    String? notes,
  }) async {
    await _service.issueItemToEmployee(
      itemId: itemId,
      employeeId: employeeId,
      employeeName: employeeName,
      quantity: quantity,
      notes: notes,
    );
    final list = await _service.getInventoryItems();
    _updateInventoryInternal(list);
    notifyListeners();
  }

  Future<void> returnInventoryItem({
    required String itemId,
    required String employeeId,
    required String employeeName,
    required int quantity,
    String? notes,
  }) async {
    await _service.returnItemFromEmployee(
      itemId: itemId,
      employeeId: employeeId,
      employeeName: employeeName,
      quantity: quantity,
      notes: notes,
    );
    final list = await _service.getInventoryItems();
    _updateInventoryInternal(list);
    notifyListeners();
  }

  // Initialize service & subscriptions with concurrent initialization
  Future<void> _init() async {
    _isLoading = true;
    notifyListeners();

    // Concurrent initialization of local cache pre-fill, settings, and initial records
    final initFuture = _service.init();
    final pinFuture = _service.getAdminPin();
    final attFuture = _service.getAttendanceForDate(_selectedDate);

    final results = await Future.wait([
      initFuture,
      pinFuture,
      attFuture,
    ]);

    final savedPin = results[1] as String?;
    if (savedPin != null && savedPin.length == 4) {
      _adminPin = savedPin;
    }

    final initialRecords = results[2] as List<AttendanceRecord>;
    if (_dailyRecords.isEmpty) {
      _updateDailyRecordsInternal(initialRecords);
    } else {
      final recMap = <String, AttendanceRecord>{};
      for (final r in initialRecords) {
        recMap[r.employeeId] = r;
      }
      for (final r in _dailyRecords) {
        recMap[r.employeeId] = r;
      }
      _updateDailyRecordsInternal(recMap.values.toList());
    }

    // Populate from fast in-memory cache pre-filled by _service.init()
    final fetchedEmps = _service.cachedEmployees;
    final empMap = <String, Employee>{};
    for (final e in fetchedEmps) {
      empMap[e.id.isNotEmpty ? e.id : e.employeeId] = e;
    }
    for (final e in _employees) {
      empMap[e.id.isNotEmpty ? e.id : e.employeeId] = e;
    }
    _updateEmployeesInternal(empMap.values.toList());

    // Merge cached advances
    final fetchedAdvances = _service.cachedAdvances;
    final advMap = <String, AdvancePayment>{};
    for (final a in fetchedAdvances) {
      if (a.id.isNotEmpty) advMap[a.id] = a;
    }
    for (final a in _advances) {
      if (a.id.isNotEmpty) advMap[a.id] = a;
    }
    _recalculateAdvancesInternal(advMap.values.toList());

    _empSubscription = _service.streamEmployees().listen((list) {
      _updateEmployeesInternal(list);
      notifyListeners();
    });

    _advSubscription = _service.streamAdvancePayments().listen((list) {
      _recalculateAdvancesInternal(list);
      notifyListeners();
    });

    // Load and subscribe to Inventory from memory cache, stream catches real-time
    final initialInv = _service.cachedInventory;
    _updateInventoryInternal(initialInv);

    _invSubscription = _service.streamInventoryItems().listen((list) {
      _updateInventoryInternal(list);
      notifyListeners();
    });

    _inventoryTransactions = _service.cachedTransactions;
    _txSubscription = _service.streamInventoryTransactions().listen((list) {
      _inventoryTransactions = List.from(list);
      notifyListeners();
    });

    _subscribeToAttendance(_selectedDate);

    _companyName = _service.localStorage.getCompanyName();
    _companyAddress = _service.localStorage.getCompanyAddress();

    _biometricService.isBiometricsSupported().then((supported) {
      _isBiometricsAvailable = supported;
      _isBiometricsEnabled = _service.localStorage.isBiometricsEnabled();
      notifyListeners();
    }).catchError((_) {});

    _isLoading = false;
    if (!_initCompleter.isCompleted) {
      _initCompleter.complete();
    }
    notifyListeners();
  }

  void _subscribeToAttendance(DateTime date) {
    _attSubscription?.cancel();
    _attSubscription = _service.streamDailyAttendance(date).listen((list) {
      _updateDailyRecordsInternal(list);
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _empSubscription?.cancel();
    _attSubscription?.cancel();
    _advSubscription?.cancel();
    _invSubscription?.cancel();
    _txSubscription?.cancel();
    super.dispose();
  }
}
