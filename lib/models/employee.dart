import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;

class Employee {
  final String id;
  final String name;
  final String employeeId;
  final String department;
  final String designation;
  final String phone;
  final String email;
  final String shift;
  final double salary;
  final String avatarInitials;
  final DateTime createdAt;

  const Employee({
    required this.id,
    required this.name,
    required this.employeeId,
    this.department = 'General',
    this.designation = 'Staff',
    required this.phone,
    required this.email,
    required this.shift,
    this.salary = 0.0,
    required this.avatarInitials,
    required this.createdAt,
  });

  /// Factory placeholder for fallback scenarios (e.g. advance receipts for un-enrolled IDs)
  factory Employee.placeholder({
    required String id,
    String? employeeId,
    String? name,
    DateTime? createdAt,
  }) {
    final empName = (name != null && name.isNotEmpty) ? name : 'Employee';
    return Employee(
      id: id,
      name: empName,
      employeeId: (employeeId != null && employeeId.isNotEmpty) ? employeeId : id,
      department: 'General',
      designation: 'Staff',
      phone: '',
      email: '',
      shift: '09:00 AM - 05:30 PM',
      salary: 0.0,
      avatarInitials: computeInitials(empName),
      createdAt: createdAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'employeeId': employeeId,
        'department': department,
        'designation': designation,
        'phone': phone,
        'email': email,
        'shift': shift,
        'salary': salary,
        'avatarInitials': avatarInitials,
        'createdAt': createdAt.toIso8601String(),
      };

  static String computeInitials(String name) {
    final clean = name.trim();
    if (clean.isEmpty) return 'EM';
    int firstSpace = -1;
    for (int i = 0; i < clean.length; i++) {
      final code = clean.codeUnitAt(i);
      if (code == 32 || code == 9) {
        firstSpace = i;
        break;
      }
    }
    if (firstSpace != -1) {
      int secondWordStart = firstSpace + 1;
      while (secondWordStart < clean.length &&
          (clean.codeUnitAt(secondWordStart) == 32 || clean.codeUnitAt(secondWordStart) == 9)) {
        secondWordStart++;
      }
      if (secondWordStart < clean.length) {
        return '${clean[0]}${clean[secondWordStart]}'.toUpperCase();
      }
    }
    return clean.length >= 2
        ? clean.substring(0, 2).toUpperCase()
        : clean.toUpperCase();
  }

  static DateTime _parseDateTime(dynamic value, DateTime fallback) {
    if (value == null) return fallback;
    if (value is DateTime) return value;
    if (value is Timestamp) return value.toDate();
    if (value is String) {
      return DateTime.tryParse(value) ?? fallback;
    }
    return fallback;
  }

  factory Employee.fromMap(Map<String, dynamic> map, String docId) {
    final rawName = map['name'] as String? ?? '';
    final rawSalary = map['salary'];
    final parsedSalary = (rawSalary is num)
        ? rawSalary.toDouble()
        : (double.tryParse(rawSalary?.toString() ?? '0') ?? 0.0);

    return Employee(
      id: docId.isNotEmpty ? docId : (map['id'] as String? ?? ''),
      name: rawName,
      employeeId: map['employeeId'] as String? ?? '',
      department: map['department'] as String? ?? 'General',
      designation: map['designation'] as String? ?? 'Staff',
      phone: map['phone'] as String? ?? '',
      email: map['email'] as String? ?? '',
      shift: map['shift'] as String? ?? '09:00 AM - 05:30 PM',
      salary: parsedSalary,
      avatarInitials: map['avatarInitials'] as String? ?? computeInitials(rawName),
      createdAt: _parseDateTime(map['createdAt'], DateTime.now()),
    );
  }

  Employee copyWith({
    String? id,
    String? name,
    String? employeeId,
    String? department,
    String? designation,
    String? phone,
    String? email,
    String? shift,
    double? salary,
    String? avatarInitials,
    DateTime? createdAt,
  }) {
    return Employee(
      id: id ?? this.id,
      name: name ?? this.name,
      employeeId: employeeId ?? this.employeeId,
      department: department ?? this.department,
      designation: designation ?? this.designation,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      shift: shift ?? this.shift,
      salary: salary ?? this.salary,
      avatarInitials: avatarInitials ?? this.avatarInitials,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Employee &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => '$name ($employeeId)';
}
