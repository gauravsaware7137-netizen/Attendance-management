import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;

enum AttendanceStatus {
  present,
  late,
  absent,
  halfDay,
  onLeave,
}

class AttendanceRecord {
  final String id;
  final String employeeId;
  final String employeeName;
  final String department;
  final DateTime date; // Normalized YYYY-MM-DD
  final AttendanceStatus status;
  final DateTime? checkInTime;
  final DateTime? checkOutTime;
  final String mode; // Office or Remote
  final String? notes;

  const AttendanceRecord({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    this.department = 'General',
    required this.date,
    required this.status,
    this.checkInTime,
    this.checkOutTime,
    this.mode = 'Office',
    this.notes,
  });

  Duration? get workingDuration {
    if (checkInTime != null && checkOutTime != null) {
      return checkOutTime!.difference(checkInTime!);
    }
    return null;
  }

  bool get isMarked => status != AttendanceStatus.absent || checkInTime != null;

  Map<String, dynamic> toMap() => {
        'id': id,
        'employeeId': employeeId,
        'employeeName': employeeName,
        'department': department,
        'date': date.toIso8601String(),
        'status': status.name,
        'checkInTime': checkInTime?.toIso8601String(),
        'checkOutTime': checkOutTime?.toIso8601String(),
        'mode': mode,
        'notes': notes,
      };

  static const Map<String, AttendanceStatus> _statusLookup = {
    'present': AttendanceStatus.present,
    'late': AttendanceStatus.late,
    'absent': AttendanceStatus.absent,
    'halfday': AttendanceStatus.halfDay,
    'half-day': AttendanceStatus.halfDay,
    'half_day': AttendanceStatus.halfDay,
    'onleave': AttendanceStatus.onLeave,
    'leave': AttendanceStatus.onLeave,
    'on_leave': AttendanceStatus.onLeave,
  };

  static DateTime _parseDateTime(dynamic value, DateTime fallback) {
    if (value == null) return fallback;
    if (value is DateTime) return value;
    if (value is Timestamp) return value.toDate();
    if (value is String) {
      return DateTime.tryParse(value) ?? fallback;
    }
    return fallback;
  }

  static DateTime? _parseNullableDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is Timestamp) return value.toDate();
    if (value is String) {
      return DateTime.tryParse(value);
    }
    return null;
  }

  static AttendanceStatus _parseStatus(dynamic value) {
    if (value == null) return AttendanceStatus.present;
    if (value is AttendanceStatus) return value;
    final str = value.toString().trim().toLowerCase();
    return _statusLookup[str] ?? AttendanceStatus.present;
  }

  factory AttendanceRecord.fromMap(Map<String, dynamic> map, String docId) {
    return AttendanceRecord(
      id: docId.isNotEmpty ? docId : (map['id'] as String? ?? ''),
      employeeId: map['employeeId'] as String? ?? '',
      employeeName: map['employeeName'] as String? ?? '',
      department: map['department'] as String? ?? 'General',
      date: _parseDateTime(map['date'], DateTime.now()),
      status: _parseStatus(map['status']),
      checkInTime: _parseNullableDateTime(map['checkInTime']),
      checkOutTime: _parseNullableDateTime(map['checkOutTime']),
      mode: map['mode'] as String? ?? 'Office',
      notes: map['notes'] as String?,
    );
  }

  AttendanceRecord copyWith({
    String? id,
    String? employeeId,
    String? employeeName,
    String? department,
    DateTime? date,
    AttendanceStatus? status,
    DateTime? checkInTime,
    DateTime? checkOutTime,
    String? mode,
    String? notes,
  }) {
    return AttendanceRecord(
      id: id ?? this.id,
      employeeId: employeeId ?? this.employeeId,
      employeeName: employeeName ?? this.employeeName,
      department: department ?? this.department,
      date: date ?? this.date,
      status: status ?? this.status,
      checkInTime: checkInTime ?? this.checkInTime,
      checkOutTime: checkOutTime ?? this.checkOutTime,
      mode: mode ?? this.mode,
      notes: notes ?? this.notes,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AttendanceRecord &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
