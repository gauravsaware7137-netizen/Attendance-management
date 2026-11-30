import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/advance_payment.dart';
import '../models/attendance_record.dart';
import '../models/employee.dart';
import '../models/inventory_item.dart';

/// Centralized offline persistence service using SharedPreferences.
/// Keeps local cache synchronized across app restarts even in airplane mode.
class LocalStorageService {
  static const String _kEmployeesKey = 'offline_employees_v1';
  static const String _kAttendanceKey = 'offline_attendance_v1';
  static const String _kAdvancesKey = 'offline_advances_v1';
  static const String _kInventoryKey = 'offline_inventory_v1';
  static const String _kTransactionsKey = 'offline_inventory_tx_v1';
  static const String _kAdminPinKey = 'offline_admin_pin_v1';
  static const String _kBiometricsEnabledKey = 'offline_biometrics_enabled_v1';
  static const String _kCompanyNameKey = 'offline_company_name_v1';
  static const String _kCompanyAddressKey = 'offline_company_address_v1';

  final SharedPreferences? _customPrefs;
  SharedPreferences? _prefs;

  LocalStorageService({SharedPreferences? prefs}) : _customPrefs = prefs;

  Future<void> init() async {
    if (_customPrefs != null) {
      _prefs = _customPrefs;
      return;
    }
    try {
      if (!kIsWeb && Platform.environment.containsKey('FLUTTER_TEST')) {
        // ignore: invalid_use_of_visible_for_testing_member
        SharedPreferences.setMockInitialValues({});
        _prefs = await SharedPreferences.getInstance();
        await _prefs?.clear();
        return;
      }
      _prefs = await SharedPreferences.getInstance();
    } catch (e) {
      debugPrint('LocalStorageService init warning: $e');
    }
  }

  SharedPreferences? get _safePrefs => _customPrefs ?? _prefs;

  // --- EMPLOYEES ---
  Future<void> saveEmployees(List<Employee> list) async {
    final prefs = _safePrefs;
    if (prefs == null) return;
    try {
      final jsonList = list.map((e) => e.toMap()).toList();
      await prefs.setString(_kEmployeesKey, jsonEncode(jsonList));
    } catch (e) {
      debugPrint('saveEmployees offline error: $e');
    }
  }

  List<Employee> loadEmployees() {
    final prefs = _safePrefs;
    if (prefs == null) return [];
    try {
      final raw = prefs.getString(_kEmployeesKey);
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((m) => Employee.fromMap(m as Map<String, dynamic>, m['id'] as String? ?? ''))
          .toList();
    } catch (e) {
      debugPrint('loadEmployees offline error: $e');
      return [];
    }
  }

  // --- ATTENDANCE ---
  Future<void> saveAttendanceRecords(List<AttendanceRecord> list) async {
    final prefs = _safePrefs;
    if (prefs == null) return;
    try {
      final jsonList = list.map((r) => r.toMap()).toList();
      await prefs.setString(_kAttendanceKey, jsonEncode(jsonList));
    } catch (e) {
      debugPrint('saveAttendanceRecords offline error: $e');
    }
  }

  List<AttendanceRecord> loadAttendanceRecords() {
    final prefs = _safePrefs;
    if (prefs == null) return [];
    try {
      final raw = prefs.getString(_kAttendanceKey);
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((m) => AttendanceRecord.fromMap(m as Map<String, dynamic>, m['id'] as String? ?? ''))
          .toList();
    } catch (e) {
      debugPrint('loadAttendanceRecords offline error: $e');
      return [];
    }
  }

  // --- ADVANCES ---
  Future<void> saveAdvances(List<AdvancePayment> list) async {
    final prefs = _safePrefs;
    if (prefs == null) return;
    try {
      final jsonList = list.map((a) => a.toMap()).toList();
      await prefs.setString(_kAdvancesKey, jsonEncode(jsonList));
    } catch (e) {
      debugPrint('saveAdvances offline error: $e');
    }
  }

  List<AdvancePayment> loadAdvances() {
    final prefs = _safePrefs;
    if (prefs == null) return [];
    try {
      final raw = prefs.getString(_kAdvancesKey);
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((m) => AdvancePayment.fromMap(m as Map<String, dynamic>, m['id'] as String? ?? ''))
          .toList();
    } catch (e) {
      debugPrint('loadAdvances offline error: $e');
      return [];
    }
  }

  // --- INVENTORY ---
  Future<void> saveInventoryItems(List<InventoryItem> list) async {
    final prefs = _safePrefs;
    if (prefs == null) return;
    try {
      final jsonList = list.map((i) => i.toMap()).toList();
      await prefs.setString(_kInventoryKey, jsonEncode(jsonList));
    } catch (e) {
      debugPrint('saveInventoryItems offline error: $e');
    }
  }

  List<InventoryItem> loadInventoryItems() {
    final prefs = _safePrefs;
    if (prefs == null) return [];
    try {
      final raw = prefs.getString(_kInventoryKey);
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((m) => InventoryItem.fromMap(m as Map<String, dynamic>, m['id'] as String? ?? ''))
          .toList();
    } catch (e) {
      debugPrint('loadInventoryItems offline error: $e');
      return [];
    }
  }

  // --- TRANSACTIONS ---
  Future<void> saveInventoryTransactions(List<InventoryTransaction> list) async {
    final prefs = _safePrefs;
    if (prefs == null) return;
    try {
      final jsonList = list.take(200).map((t) => t.toMap()).toList();
      await prefs.setString(_kTransactionsKey, jsonEncode(jsonList));
    } catch (e) {
      debugPrint('saveInventoryTransactions offline error: $e');
    }
  }

  List<InventoryTransaction> loadInventoryTransactions() {
    final prefs = _safePrefs;
    if (prefs == null) return [];
    try {
      final raw = prefs.getString(_kTransactionsKey);
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((m) => InventoryTransaction.fromMap(m as Map<String, dynamic>, m['id'] as String? ?? ''))
          .toList();
    } catch (e) {
      debugPrint('loadInventoryTransactions offline error: $e');
      return [];
    }
  }

  // --- SECURITY PIN ---
  Future<void> saveAdminPin(String pin) async {
    final prefs = _safePrefs;
    if (prefs == null) return;
    await prefs.setString(_kAdminPinKey, pin);
  }

  String? loadAdminPin() {
    final prefs = _safePrefs;
    return prefs?.getString(_kAdminPinKey);
  }

  // --- BIOMETRICS SETTING ---
  bool isBiometricsEnabled() {
    final prefs = _safePrefs;
    return prefs?.getBool(_kBiometricsEnabledKey) ?? false;
  }

  Future<void> setBiometricsEnabled(bool enabled) async {
    final prefs = _safePrefs;
    if (prefs == null) return;
    await prefs.setBool(_kBiometricsEnabledKey, enabled);
  }

  // --- COMPANY PROFILE & LETTERHEAD ---
  String getCompanyName() {
    final prefs = _safePrefs;
    return prefs?.getString(_kCompanyNameKey) ?? 'ATTENDANCE MANAGEMENT SYSTEM';
  }

  Future<void> setCompanyName(String name) async {
    final prefs = _safePrefs;
    if (prefs == null) return;
    await prefs.setString(_kCompanyNameKey, name);
  }

  String getCompanyAddress() {
    final prefs = _safePrefs;
    return prefs?.getString(_kCompanyAddressKey) ?? 'Executive Office • Corporate Headquarters';
  }

  Future<void> setCompanyAddress(String address) async {
    final prefs = _safePrefs;
    if (prefs == null) return;
    await prefs.setString(_kCompanyAddressKey, address);
  }

  // --- CLEAR ALL DATA ---
  Future<void> clearAll() async {
    final prefs = _safePrefs;
    if (prefs == null) return;
    await prefs.remove(_kEmployeesKey);
    await prefs.remove(_kAttendanceKey);
    await prefs.remove(_kAdvancesKey);
    await prefs.remove(_kInventoryKey);
    await prefs.remove(_kTransactionsKey);
  }
}
