import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/advance_payment.dart';
import '../models/attendance_record.dart';
import '../models/employee.dart';
import '../models/inventory_item.dart';
import '../utils/date_utils.dart';
import 'local_storage_service.dart';

class FirebaseAttendanceService {
  final FirebaseFirestore? _customFirestore;
  final LocalStorageService _storage;
  final Uuid _uuid = const Uuid();

  // In-memory cache for offline / instant UI rendering and fallback
  final Map<String, Employee> _localEmployeesMap = {};
  final Map<String, AttendanceRecord> _localRecordsMap = {};
  final Map<String, AdvancePayment> _localAdvancesMap = {};
  final Map<String, InventoryItem> _localInventoryMap = {};
  final Map<String, InventoryTransaction> _localTransactionsMap = {};
  String? _cachedAdminPin;

  FirebaseFirestore? _cachedFirestore;
  CollectionReference<Map<String, dynamic>>? _cachedEmployeeRef;
  CollectionReference<Map<String, dynamic>>? _cachedAttendanceRef;
  CollectionReference<Map<String, dynamic>>? _cachedAdvanceRef;
  CollectionReference<Map<String, dynamic>>? _cachedInventoryRef;
  CollectionReference<Map<String, dynamic>>? _cachedInventoryTxRef;

  FirebaseAttendanceService({
    FirebaseFirestore? firestore,
    LocalStorageService? storage,
  })  : _customFirestore = firestore,
        _storage = storage ?? LocalStorageService();

  LocalStorageService get localStorage => _storage;

  FirebaseFirestore? get _firestore {
    if (_cachedFirestore != null) return _cachedFirestore;
    if (_customFirestore != null) {
      return _cachedFirestore = _customFirestore;
    }
    try {
      return _cachedFirestore = FirebaseFirestore.instance;
    } catch (_) {
      return null;
    }
  }

  CollectionReference<Map<String, dynamic>>? get _employeeRef =>
      _cachedEmployeeRef ??= _firestore?.collection('employees');

  CollectionReference<Map<String, dynamic>>? get _attendanceRef =>
      _cachedAttendanceRef ??= _firestore?.collection('attendance');

  CollectionReference<Map<String, dynamic>>? get _advanceRef =>
      _cachedAdvanceRef ??= _firestore?.collection('advance_payments');

  CollectionReference<Map<String, dynamic>>? get _inventoryRef =>
      _cachedInventoryRef ??= _firestore?.collection('inventory_items');

  CollectionReference<Map<String, dynamic>>? get _inventoryTxRef =>
      _cachedInventoryTxRef ??= _firestore?.collection('inventory_transactions');

  // Format date helper: YYYY-MM-DD
  String formatDateKey(DateTime date) => AppDateUtils.formatDateKey(date);

  DateTime normalizeDate(DateTime date) => AppDateUtils.normalizeDate(date);

  // Fast in-memory cache accessors to eliminate redundant Firestore queries
  List<Employee> get cachedEmployees => _localEmployeesMap.values.toList();
  List<AdvancePayment> get cachedAdvances => _localAdvancesMap.values.toList();
  List<InventoryItem> get cachedInventory => _localInventoryMap.values.toList();
  List<InventoryTransaction> get cachedTransactions => _localTransactionsMap.values.toList();

  // --- ADMIN SECURITY SETTINGS ---
  Future<String?> getAdminPin() async {
    if (_cachedAdminPin != null) return _cachedAdminPin;

    final localPin = _storage.loadAdminPin();
    if (localPin != null && localPin.length == 4) {
      _cachedAdminPin = localPin;
      return _cachedAdminPin;
    }

    final firestore = _firestore;
    if (firestore == null) return null;
    try {
      final doc = await firestore.collection('admin_settings').doc('security').get();
      if (doc.exists && doc.data() != null && doc.data()!['pin'] != null) {
        _cachedAdminPin = doc.data()!['pin'].toString();
        await _storage.saveAdminPin(_cachedAdminPin!);
        return _cachedAdminPin;
      }
    } catch (e) {
      debugPrint('getAdminPin error: $e');
    }
    return null;
  }

  Future<void> saveAdminPin(String pin) async {
    _cachedAdminPin = pin;
    await _storage.saveAdminPin(pin);
    final firestore = _firestore;
    if (firestore == null) return;
    try {
      await firestore.collection('admin_settings').doc('security').set({
        'pin': pin,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('saveAdminPin error: $e');
    }
  }

  // Initialize: restore offline cache immediately, then sync with Firestore concurrently
  Future<void> init() async {
    await _storage.init();

    // 1. Instant offline restore from disk cache
    final diskEmployees = _storage.loadEmployees();
    for (final emp in diskEmployees) {
      _localEmployeesMap[emp.id] = emp;
    }

    final diskAdvances = _storage.loadAdvances();
    for (final adv in diskAdvances) {
      _localAdvancesMap[adv.id] = adv;
    }

    final diskInventory = _storage.loadInventoryItems();
    for (final item in diskInventory) {
      _localInventoryMap[item.id] = item;
    }

    final diskTx = _storage.loadInventoryTransactions();
    for (final tx in diskTx) {
      _localTransactionsMap[tx.id] = tx;
    }

    final diskPin = _storage.loadAdminPin();
    if (diskPin != null && diskPin.length == 4) {
      _cachedAdminPin = diskPin;
    }

    // 2. Fetch remote changes if online
    final futures = <Future>[];

    final ref = _employeeRef;
    if (ref != null) {
      futures.add(ref.get().then((snapshot) {
        _localEmployeesMap.clear();
        for (final doc in snapshot.docs) {
          final emp = Employee.fromMap(doc.data(), doc.id);
          _localEmployeesMap[emp.id] = emp;
        }
        _storage.saveEmployees(_localEmployeesMap.values.toList());
      }).catchError((e) {
        debugPrint('Firestore init employees error: $e');
      }));
    }

    final advRef = _advanceRef;
    if (advRef != null) {
      futures.add(advRef.get().then((advSnapshot) {
        _localAdvancesMap.clear();
        for (final doc in advSnapshot.docs) {
          final adv = AdvancePayment.fromMap(doc.data(), doc.id);
          _localAdvancesMap[adv.id] = adv;
        }
        _storage.saveAdvances(_localAdvancesMap.values.toList());
      }).catchError((e) {
        debugPrint('Firestore init advances error: $e');
      }));
    }

    final invRef = _inventoryRef;
    if (invRef != null) {
      futures.add(invRef.get().then((invSnapshot) {
        _localInventoryMap.clear();
        for (final doc in invSnapshot.docs) {
          final item = InventoryItem.fromMap(doc.data(), doc.id);
          _localInventoryMap[item.id] = item;
        }
        _storage.saveInventoryItems(_localInventoryMap.values.toList());
      }).catchError((e) {
        debugPrint('Firestore init inventory items error: $e');
      }));
    }

    final txRef = _inventoryTxRef;
    if (txRef != null) {
      futures.add(txRef.orderBy('date', descending: true).limit(100).get().then((txSnapshot) {
        _localTransactionsMap.clear();
        for (final doc in txSnapshot.docs) {
          final tx = InventoryTransaction.fromMap(doc.data(), doc.id);
          _localTransactionsMap[tx.id] = tx;
        }
        _storage.saveInventoryTransactions(_localTransactionsMap.values.toList());
      }).catchError((e) {
        debugPrint('Firestore init inventory transactions error: $e');
      }));
    }

    if (futures.isNotEmpty) {
      try {
        await Future.wait(futures).timeout(const Duration(seconds: 5));
      } catch (e) {
        debugPrint('Firestore init timeout or error: $e');
      }
    }
  }

  // --- EMPLOYEE ENROLLMENT (CRUD) ---

  Stream<List<Employee>> streamEmployees() {
    final ref = _employeeRef;
    if (ref == null) {
      return Stream.value(_localEmployeesMap.values.toList());
    }

    return ref.snapshots().map((snapshot) {
      final list = <Employee>[];
      _localEmployeesMap.clear();
      for (final doc in snapshot.docs) {
        final emp = Employee.fromMap(doc.data(), doc.id);
        _localEmployeesMap[emp.id] = emp;
        list.add(emp);
      }
      return list;
    }).handleError((e) {
      debugPrint('streamEmployees error: $e');
      return _localEmployeesMap.values.toList();
    });
  }

  Future<List<Employee>> getEmployees() async {
    final ref = _employeeRef;
    if (ref == null) {
      return _localEmployeesMap.values.toList();
    }

    try {
      final snapshot = await ref.get().timeout(
        const Duration(seconds: 5),
        onTimeout: () => throw TimeoutException('getEmployees timeout'),
      );
      final list = <Employee>[];
      _localEmployeesMap.clear();
      for (final doc in snapshot.docs) {
        final emp = Employee.fromMap(doc.data(), doc.id);
        _localEmployeesMap[emp.id] = emp;
        list.add(emp);
      }
      return list;
    } catch (e) {
      debugPrint('getEmployees error: $e');
      return _localEmployeesMap.values.toList();
    }
  }

  Future<Employee> addEmployee(Employee emp) async {
    final id = emp.id.isEmpty ? _uuid.v4() : emp.id;
    final newEmp = emp.copyWith(id: id);
    _localEmployeesMap[id] = newEmp;
    _storage.saveEmployees(_localEmployeesMap.values.toList());

    final ref = _employeeRef;
    if (ref == null) return newEmp;

    try {
      await ref.doc(id).set(newEmp.toMap()).timeout(
        const Duration(seconds: 4),
        onTimeout: () {
          debugPrint('addEmployee Firestore write timed out - saved to local cache');
        },
      );
    } catch (e) {
      debugPrint('addEmployee Firestore write error: $e');
    }
    return newEmp;
  }

  Future<void> updateEmployee(Employee emp) async {
    _localEmployeesMap[emp.id] = emp;
    _storage.saveEmployees(_localEmployeesMap.values.toList());

    final ref = _employeeRef;
    if (ref == null) return;

    try {
      await ref.doc(emp.id).update(emp.toMap()).timeout(
        const Duration(seconds: 4),
        onTimeout: () {
          debugPrint('updateEmployee Firestore write timed out - saved to local cache');
        },
      );
    } catch (e) {
      debugPrint('updateEmployee Firestore error: $e');
    }
  }

  Future<void> deleteEmployee(String id) async {
    _localEmployeesMap.remove(id);
    _storage.saveEmployees(_localEmployeesMap.values.toList());

    final ref = _employeeRef;
    if (ref == null) return;

    try {
      await ref.doc(id).delete().timeout(
        const Duration(seconds: 4),
        onTimeout: () {
          debugPrint('deleteEmployee Firestore write timed out');
        },
      );
    } catch (e) {
      debugPrint('deleteEmployee Firestore error: $e');
    }
  }

  // --- ATTENDANCE MANAGEMENT (CRUD) ---

  Stream<List<AttendanceRecord>> streamDailyAttendance(DateTime date) {
    final ref = _attendanceRef;
    if (ref == null) {
      return Stream.value(_getLocalForDate(date));
    }

    final dateStr = formatDateKey(date);
    return ref
        .where('dateKey', isEqualTo: dateStr)
        .snapshots()
        .map((snapshot) {
      final list = <AttendanceRecord>[];
      for (final doc in snapshot.docs) {
        final record = AttendanceRecord.fromMap(doc.data(), doc.id);
        _localRecordsMap[record.id] = record;
        list.add(record);
      }
      return list;
    }).handleError((e) {
      debugPrint('streamDailyAttendance error: $e');
      return _getLocalForDate(date);
    });
  }

  Future<List<AttendanceRecord>> getAttendanceForDate(DateTime date) async {
    final ref = _attendanceRef;
    if (ref == null) {
      return _getLocalForDate(date);
    }

    final dateStr = formatDateKey(date);
    try {
      final snapshot = await ref.where('dateKey', isEqualTo: dateStr).get();
      final list = <AttendanceRecord>[];
      for (final doc in snapshot.docs) {
        final record = AttendanceRecord.fromMap(doc.data(), doc.id);
        _localRecordsMap[record.id] = record;
        list.add(record);
      }
      return list;
    } catch (e) {
      debugPrint('getAttendanceForDate error: $e');
      return _getLocalForDate(date);
    }
  }

  Future<List<AttendanceRecord>> getMonthlyAttendanceForEmployee({
    required String employeeId,
    required int year,
    required int month,
  }) async {
    final startKey = '$year-${month.toString().padLeft(2, '0')}-01';
    final lastDay = DateTime(year, month + 1, 0).day;
    final endKey = '$year-${month.toString().padLeft(2, '0')}-${lastDay.toString().padLeft(2, '0')}';

    final ref = _attendanceRef;
    if (ref == null) {
      return _localRecordsMap.values.where((r) {
        if (r.employeeId != employeeId) return false;
        final key = formatDateKey(r.date);
        return key.compareTo(startKey) >= 0 && key.compareTo(endKey) <= 0;
      }).toList();
    }

    try {
      final snapshot = await ref
          .where('employeeId', isEqualTo: employeeId)
          .where('dateKey', isGreaterThanOrEqualTo: startKey)
          .where('dateKey', isLessThanOrEqualTo: endKey)
          .get();

      final list = <AttendanceRecord>[];
      for (final doc in snapshot.docs) {
        final record = AttendanceRecord.fromMap(doc.data(), doc.id);
        _localRecordsMap[record.id] = record;
        list.add(record);
      }
      return list;
    } catch (e) {
      debugPrint('getMonthlyAttendanceForEmployee primary query fallback: $e');
      try {
        final snapshot = await ref.where('employeeId', isEqualTo: employeeId).get();
        final list = <AttendanceRecord>[];
        for (final doc in snapshot.docs) {
          final record = AttendanceRecord.fromMap(doc.data(), doc.id);
          _localRecordsMap[record.id] = record;
          final key = formatDateKey(record.date);
          if (key.compareTo(startKey) >= 0 && key.compareTo(endKey) <= 0) {
            list.add(record);
          }
        }
        return list;
      } catch (err) {
        debugPrint('getMonthlyAttendanceForEmployee local fallback: $err');
        return _localRecordsMap.values.where((r) {
          if (r.employeeId != employeeId) return false;
          final key = formatDateKey(r.date);
          return key.compareTo(startKey) >= 0 && key.compareTo(endKey) <= 0;
        }).toList();
      }
    }
  }

  Future<List<AttendanceRecord>> getMonthlyAttendanceForAll({
    required int year,
    required int month,
  }) async {
    final startKey = '$year-${month.toString().padLeft(2, '0')}-01';
    final lastDay = DateTime(year, month + 1, 0).day;
    final endKey = '$year-${month.toString().padLeft(2, '0')}-${lastDay.toString().padLeft(2, '0')}';

    final ref = _attendanceRef;
    if (ref == null) {
      return _localRecordsMap.values.where((r) {
        final key = formatDateKey(r.date);
        return key.compareTo(startKey) >= 0 && key.compareTo(endKey) <= 0;
      }).toList();
    }

    try {
      final snapshot = await ref
          .where('dateKey', isGreaterThanOrEqualTo: startKey)
          .where('dateKey', isLessThanOrEqualTo: endKey)
          .get();

      final list = <AttendanceRecord>[];
      for (final doc in snapshot.docs) {
        final record = AttendanceRecord.fromMap(doc.data(), doc.id);
        _localRecordsMap[record.id] = record;
        list.add(record);
      }
      return list;
    } catch (e) {
      debugPrint('getMonthlyAttendanceForAll primary query fallback: $e');
      return _localRecordsMap.values.where((r) {
        final key = formatDateKey(r.date);
        return key.compareTo(startKey) >= 0 && key.compareTo(endKey) <= 0;
      }).toList();
    }
  }

  Future<void> markAttendance(AttendanceRecord record) async {
    final docId = '${record.employeeId}_${formatDateKey(record.date)}';
    final rec = record.copyWith(id: docId);
    _localRecordsMap[docId] = rec;
    _storage.saveAttendanceRecords(_localRecordsMap.values.toList());

    final ref = _attendanceRef;
    if (ref == null) return;

    try {
      final data = rec.toMap();
      data['dateKey'] = formatDateKey(rec.date);
      await ref.doc(docId).set(data).timeout(
        const Duration(seconds: 4),
        onTimeout: () {
          debugPrint('markAttendance Firestore write timed out - cached locally');
        },
      );
    } catch (e) {
      debugPrint('markAttendance Firestore error: $e');
    }
  }

  // Atomic batch write for bulk marking present
  Future<void> bulkMarkPresent(List<Employee> employees, DateTime date) async {
    if (employees.isEmpty) return;

    final dateKeyStr = formatDateKey(date);
    final normalizedDate = normalizeDate(date);
    final defaultCheckIn = DateTime(date.year, date.month, date.day, 9, 0);

    final firestore = _firestore;
    final ref = _attendanceRef;
    WriteBatch? batch = firestore?.batch();
    int batchCount = 0;

    for (final emp in employees) {
      final docId = '${emp.id}_$dateKeyStr';
      final rec = AttendanceRecord(
        id: docId,
        employeeId: emp.id,
        employeeName: emp.name,
        department: emp.department,
        date: normalizedDate,
        status: AttendanceStatus.present,
        checkInTime: defaultCheckIn,
        mode: 'Office',
      );

      _localRecordsMap[docId] = rec;

      if (ref != null && batch != null) {
        final data = rec.toMap();
        data['dateKey'] = dateKeyStr;
        batch.set(ref.doc(docId), data);
        batchCount++;

        // Firestore maximum batch size limit is 500 (commit in chunks of 450)
        if (batchCount >= 450) {
          try {
            await batch.commit();
          } catch (e) {
            debugPrint('batch commit error: $e');
          }
          batch = firestore?.batch();
          batchCount = 0;
        }
      }
    }

    _storage.saveAttendanceRecords(_localRecordsMap.values.toList());

    if (batch != null && batchCount > 0) {
      try {
        await batch.commit();
      } catch (e) {
        debugPrint('bulkMarkPresent batch commit error: $e');
      }
    }
  }

  // --- ADVANCE PAYMENT / SALARY KHATA (CRUD) ---

  Stream<List<AdvancePayment>> streamAdvancePayments() {
    final ref = _advanceRef;
    if (ref == null) {
      return Stream.value(_localAdvancesMap.values.toList());
    }

    return ref.orderBy('date', descending: true).snapshots().map((snapshot) {
      final list = <AdvancePayment>[];
      _localAdvancesMap.clear();
      for (final doc in snapshot.docs) {
        final adv = AdvancePayment.fromMap(doc.data(), doc.id);
        _localAdvancesMap[adv.id] = adv;
        list.add(adv);
      }
      _storage.saveAdvances(list);
      return list;
    }).handleError((e) {
      debugPrint('streamAdvancePayments error: $e');
      return _localAdvancesMap.values.toList();
    });
  }

  Future<List<AdvancePayment>> getAdvancePayments() async {
    final ref = _advanceRef;
    if (ref == null) {
      return _localAdvancesMap.values.toList();
    }

    try {
      final snapshot = await ref.orderBy('date', descending: true).get();
      final list = <AdvancePayment>[];
      _localAdvancesMap.clear();
      for (final doc in snapshot.docs) {
        final adv = AdvancePayment.fromMap(doc.data(), doc.id);
        _localAdvancesMap[adv.id] = adv;
        list.add(adv);
      }
      _storage.saveAdvances(list);
      return list;
    } catch (e) {
      debugPrint('getAdvancePayments error: $e');
      return _localAdvancesMap.values.toList();
    }
  }

  Future<AdvancePayment> addAdvancePayment(AdvancePayment payment) async {
    final id = payment.id.isEmpty ? _uuid.v4() : payment.id;
    final item = payment.copyWith(id: id);
    _localAdvancesMap[id] = item;
    _storage.saveAdvances(_localAdvancesMap.values.toList());

    final ref = _advanceRef;
    if (ref == null) return item;

    try {
      await ref.doc(id).set(item.toMap()).timeout(
        const Duration(seconds: 4),
        onTimeout: () {
          debugPrint('addAdvancePayment Firestore write timed out - cached locally');
        },
      );
    } catch (e) {
      debugPrint('addAdvancePayment Firestore write error: $e');
    }
    return item;
  }

  Future<void> updateAdvancePayment(AdvancePayment payment) async {
    _localAdvancesMap[payment.id] = payment;
    _storage.saveAdvances(_localAdvancesMap.values.toList());

    final ref = _advanceRef;
    if (ref == null) return;

    try {
      await ref.doc(payment.id).update(payment.toMap()).timeout(
        const Duration(seconds: 4),
        onTimeout: () {
          debugPrint('updateAdvancePayment Firestore write timed out - cached locally');
        },
      );
    } catch (e) {
      debugPrint('updateAdvancePayment Firestore error: $e');
    }
  }

  Future<void> settleAdvancePayment(
    String advanceId,
    double deductAmount, {
    String? notes,
    String? payrollMonth,
  }) async {
    final existing = _localAdvancesMap[advanceId];
    if (existing == null) return;

    final newRemaining = (existing.remainingAmount - deductAmount).clamp(0.0, existing.amount);
    final isFullyPaid = newRemaining <= 0.001;
    final newStatus = isFullyPaid
        ? AdvanceStatus.fullySettled
        : AdvanceStatus.partiallyDeducted;

    final updated = existing.copyWith(
      remainingAmount: newRemaining,
      status: newStatus,
      notes: notes != null && notes.isNotEmpty
          ? '${existing.notes != null ? "${existing.notes} | " : ""}$notes'
          : existing.notes,
      payrollMonth: payrollMonth ?? existing.payrollMonth,
      settledAt: isFullyPaid ? DateTime.now() : existing.settledAt,
    );

    _localAdvancesMap[advanceId] = updated;
    _storage.saveAdvances(_localAdvancesMap.values.toList());

    final ref = _advanceRef;
    if (ref == null) return;

    try {
      await ref.doc(advanceId).update(updated.toMap()).timeout(
        const Duration(seconds: 4),
        onTimeout: () {
          debugPrint('settleAdvancePayment Firestore timed out - cached locally');
        },
      );
    } catch (e) {
      debugPrint('settleAdvancePayment Firestore error: $e');
    }
  }

  Future<void> deleteAdvancePayment(String id) async {
    _localAdvancesMap.remove(id);
    _storage.saveAdvances(_localAdvancesMap.values.toList());

    final ref = _advanceRef;
    if (ref == null) return;

    try {
      await ref.doc(id).delete();
    } catch (e) {
      debugPrint('deleteAdvancePayment Firestore error: $e');
    }
  }

  Future<void> clearAllData() async {
    _localEmployeesMap.clear();
    _localRecordsMap.clear();
    _localAdvancesMap.clear();
    _localInventoryMap.clear();
    _localTransactionsMap.clear();
    await _storage.clearAll();

    final firestore = _firestore;
    if (firestore == null) return;

    try {
      final futures = <Future<QuerySnapshot<Map<String, dynamic>>>>[];
      if (_employeeRef != null) futures.add(_employeeRef!.get());
      if (_attendanceRef != null) futures.add(_attendanceRef!.get());
      if (_advanceRef != null) futures.add(_advanceRef!.get());
      if (_inventoryRef != null) futures.add(_inventoryRef!.get());
      if (_inventoryTxRef != null) futures.add(_inventoryTxRef!.get());

      final snapshots = await Future.wait(futures).timeout(const Duration(seconds: 8));

      WriteBatch batch = firestore.batch();
      int count = 0;

      for (final snap in snapshots) {
        for (final doc in snap.docs) {
          batch.delete(doc.reference);
          count++;
          if (count >= 450) {
            await batch.commit();
            batch = firestore.batch();
            count = 0;
          }
        }
      }

      if (count > 0) {
        await batch.commit();
      }
    } catch (e) {
      debugPrint('clearAllData error: $e');
    }
  }

  // --- INVENTORY MANAGEMENT (CRUD) ---

  Stream<List<InventoryItem>> streamInventoryItems() {
    final ref = _inventoryRef;
    if (ref == null) {
      return Stream.value(_localInventoryMap.values.toList());
    }

    return ref.orderBy('name').snapshots().map((snapshot) {
      final list = <InventoryItem>[];
      _localInventoryMap.clear();
      for (final doc in snapshot.docs) {
        final item = InventoryItem.fromMap(doc.data(), doc.id);
        _localInventoryMap[item.id] = item;
        list.add(item);
      }
      _storage.saveInventoryItems(list);
      return list;
    }).handleError((e) {
      debugPrint('streamInventoryItems error: $e');
      return _localInventoryMap.values.toList();
    });
  }

  Future<List<InventoryItem>> getInventoryItems() async {
    final ref = _inventoryRef;
    if (ref == null) {
      return _localInventoryMap.values.toList();
    }

    try {
      final snapshot = await ref.orderBy('name').get();
      final list = <InventoryItem>[];
      _localInventoryMap.clear();
      for (final doc in snapshot.docs) {
        final item = InventoryItem.fromMap(doc.data(), doc.id);
        _localInventoryMap[item.id] = item;
        list.add(item);
      }
      _storage.saveInventoryItems(list);
      return list;
    } catch (e) {
      debugPrint('getInventoryItems error: $e');
      return _localInventoryMap.values.toList();
    }
  }

  Future<InventoryItem> addInventoryItem(InventoryItem item) async {
    final id = item.id.isEmpty ? _uuid.v4() : item.id;
    final now = DateTime.now();
    final newItem = item.copyWith(
      id: id,
      createdAt: item.createdAt,
      updatedAt: now,
    );
    _localInventoryMap[id] = newItem;
    _storage.saveInventoryItems(_localInventoryMap.values.toList());

    final ref = _inventoryRef;
    if (ref == null) return newItem;

    try {
      await ref.doc(id).set(newItem.toMap()).timeout(
        const Duration(seconds: 4),
        onTimeout: () {
          debugPrint('addInventoryItem write timed out - cached locally');
        },
      );
    } catch (e) {
      debugPrint('addInventoryItem error: $e');
    }
    return newItem;
  }

  Future<void> updateInventoryItem(InventoryItem item) async {
    final updated = item.copyWith(updatedAt: DateTime.now());
    _localInventoryMap[updated.id] = updated;
    _storage.saveInventoryItems(_localInventoryMap.values.toList());

    final ref = _inventoryRef;
    if (ref == null) return;

    try {
      await ref.doc(updated.id).update(updated.toMap()).timeout(
        const Duration(seconds: 4),
        onTimeout: () {
          debugPrint('updateInventoryItem timed out - cached locally');
        },
      );
    } catch (e) {
      debugPrint('updateInventoryItem error: $e');
    }
  }

  Future<void> deleteInventoryItem(String id) async {
    _localInventoryMap.remove(id);
    _storage.saveInventoryItems(_localInventoryMap.values.toList());

    final ref = _inventoryRef;
    if (ref == null) return;

    try {
      await ref.doc(id).delete();
    } catch (e) {
      debugPrint('deleteInventoryItem error: $e');
    }
  }

  Future<List<InventoryTransaction>> getInventoryTransactions() async {
    final ref = _inventoryTxRef;
    if (ref == null) {
      final list = _localTransactionsMap.values.toList()
        ..sort((a, b) => b.date.compareTo(a.date));
      return list;
    }
    try {
      final snap = await ref.orderBy('date', descending: true).get();
      return snap.docs
          .map((doc) => InventoryTransaction.fromMap(doc.data(), doc.id))
          .toList();
    } catch (_) {
      final list = _localTransactionsMap.values.toList()
        ..sort((a, b) => b.date.compareTo(a.date));
      return list;
    }
  }

  Stream<List<InventoryTransaction>> streamInventoryTransactions() {
    final ref = _inventoryTxRef;
    if (ref == null) {
      final list = _localTransactionsMap.values.toList()
        ..sort((a, b) => b.date.compareTo(a.date));
      return Stream.value(list);
    }

    return ref.orderBy('date', descending: true).limit(200).snapshots().map((snapshot) {
      final list = <InventoryTransaction>[];
      _localTransactionsMap.clear();
      for (final doc in snapshot.docs) {
        final tx = InventoryTransaction.fromMap(doc.data(), doc.id);
        _localTransactionsMap[tx.id] = tx;
        list.add(tx);
      }
      _storage.saveInventoryTransactions(list);
      return list;
    }).handleError((e) {
      debugPrint('streamInventoryTransactions error: $e');
      return _localTransactionsMap.values.toList();
    });
  }

  Future<void> recordInventoryTransaction(InventoryTransaction tx) async {
    final id = tx.id.isEmpty ? _uuid.v4() : tx.id;
    final newTx = InventoryTransaction(
      id: id,
      itemId: tx.itemId,
      itemName: tx.itemName,
      type: tx.type,
      quantity: tx.quantity,
      employeeId: tx.employeeId,
      employeeName: tx.employeeName,
      date: tx.date,
      notes: tx.notes,
      recordedBy: tx.recordedBy,
      createdAt: DateTime.now(),
    );
    _localTransactionsMap[id] = newTx;
    _storage.saveInventoryTransactions(_localTransactionsMap.values.toList());

    final ref = _inventoryTxRef;
    if (ref == null) return;

    try {
      await ref.doc(id).set(newTx.toMap());
    } catch (e) {
      debugPrint('recordInventoryTransaction error: $e');
    }
  }

  Future<void> restockItem({
    required String itemId,
    required int quantity,
    String? notes,
    String recordedBy = 'Admin',
  }) async {
    final item = _localInventoryMap[itemId];
    if (item == null || quantity <= 0) return;

    final updatedItem = item.copyWith(
      quantity: item.quantity + quantity,
      updatedAt: DateTime.now(),
    );
    await updateInventoryItem(updatedItem);

    await recordInventoryTransaction(
      InventoryTransaction(
        id: '',
        itemId: itemId,
        itemName: item.name,
        type: InventoryTransactionType.restock,
        quantity: quantity,
        date: DateTime.now(),
        notes: notes ?? 'Stock replenishment (+$quantity ${item.unit})',
        recordedBy: recordedBy,
        createdAt: DateTime.now(),
      ),
    );
  }

  Future<void> reduceStockItem({
    required String itemId,
    required int quantity,
    String? customerName,
    String? notes,
    String recordedBy = 'Admin',
  }) async {
    final item = _localInventoryMap[itemId];
    if (item == null || quantity <= 0) return;

    final updatedQty =
        (item.quantity - quantity).clamp(0, double.infinity).toInt();
    final updatedItem = item.copyWith(
      quantity: updatedQty,
      updatedAt: DateTime.now(),
    );
    await updateInventoryItem(updatedItem);

    await recordInventoryTransaction(
      InventoryTransaction(
        id: '',
        itemId: itemId,
        itemName: item.name,
        type: InventoryTransactionType.issue,
        quantity: quantity,
        employeeName: customerName,
        date: DateTime.now(),
        notes: notes ??
            (customerName != null && customerName.isNotEmpty
                ? 'Sold to $customerName'
                : 'Stock reduced (-$quantity ${item.unit})'),
        recordedBy: recordedBy,
        createdAt: DateTime.now(),
      ),
    );
  }

  Future<void> issueItemToEmployee({
    required String itemId,
    required String employeeId,
    required String employeeName,
    required int quantity,
    String? notes,
    String recordedBy = 'Admin',
  }) async {
    final item = _localInventoryMap[itemId];
    if (item == null || quantity <= 0) return;

    final updatedQty = (item.quantity - quantity).clamp(0, double.infinity).toInt();
    final updatedItem = item.copyWith(
      quantity: updatedQty,
      assignedCount: item.assignedCount + quantity,
      updatedAt: DateTime.now(),
    );
    await updateInventoryItem(updatedItem);

    await recordInventoryTransaction(
      InventoryTransaction(
        id: '',
        itemId: itemId,
        itemName: item.name,
        type: InventoryTransactionType.issue,
        quantity: quantity,
        employeeId: employeeId,
        employeeName: employeeName,
        date: DateTime.now(),
        notes: notes ?? 'Issued to $employeeName ($quantity ${item.unit})',
        recordedBy: recordedBy,
        createdAt: DateTime.now(),
      ),
    );
  }

  Future<void> returnItemFromEmployee({
    required String itemId,
    required String employeeId,
    required String employeeName,
    required int quantity,
    String? notes,
    String recordedBy = 'Admin',
  }) async {
    final item = _localInventoryMap[itemId];
    if (item == null || quantity <= 0) return;

    final updatedAssigned = (item.assignedCount - quantity).clamp(0, double.infinity).toInt();
    final updatedItem = item.copyWith(
      quantity: item.quantity + quantity,
      assignedCount: updatedAssigned,
      updatedAt: DateTime.now(),
    );
    await updateInventoryItem(updatedItem);

    await recordInventoryTransaction(
      InventoryTransaction(
        id: '',
        itemId: itemId,
        itemName: item.name,
        type: InventoryTransactionType.returnItem,
        quantity: quantity,
        employeeId: employeeId,
        employeeName: employeeName,
        date: DateTime.now(),
        notes: notes ?? 'Returned by $employeeName (+$quantity ${item.unit})',
        recordedBy: recordedBy,
        createdAt: DateTime.now(),
      ),
    );
  }

  // --- LOCAL HELPERS ---

  List<AttendanceRecord> getLocalRecordsForDate(DateTime date) => _getLocalForDate(date);

  List<AttendanceRecord> _getLocalForDate(DateTime date) {
    final dateKeyStr = formatDateKey(date);
    return _localRecordsMap.values
        .where((r) => formatDateKey(r.date) == dateKeyStr)
        .toList();
  }
}
