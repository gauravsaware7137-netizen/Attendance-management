import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;

enum AdvanceStatus {
  disbursed, // Outstanding to be deducted/returned
  partiallyDeducted, // Partially settled
  fullySettled, // Fully recovered/deducted from salary
  cancelled, // Voided
}

enum PaymentMode {
  cash,
  bankTransfer,
  upi,
  other,
}

class AdvancePayment {
  final String id;
  final String employeeId;
  final String employeeName;
  final double amount;
  final double remainingAmount;
  final DateTime date;
  final PaymentMode paymentMode;
  final AdvanceStatus status;
  final String disbursedBy;
  final String? notes;
  final String? payrollMonth; // e.g., '2026-11'
  final DateTime createdAt;
  final DateTime? settledAt;

  const AdvancePayment({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    required this.amount,
    required this.remainingAmount,
    required this.date,
    required this.paymentMode,
    required this.status,
    required this.disbursedBy,
    this.notes,
    this.payrollMonth,
    required this.createdAt,
    this.settledAt,
  });

  bool get isFullySettled =>
      status == AdvanceStatus.fullySettled || remainingAmount <= 0.001;

  bool get isOutstanding => !isFullySettled && status != AdvanceStatus.cancelled;

  Map<String, dynamic> toMap() => {
        'id': id,
        'employeeId': employeeId,
        'employeeName': employeeName,
        'amount': amount,
        'remainingAmount': remainingAmount,
        'date': date.toIso8601String(),
        'paymentMode': paymentMode.name,
        'status': status.name,
        'disbursedBy': disbursedBy,
        'notes': notes,
        'payrollMonth': payrollMonth,
        'createdAt': createdAt.toIso8601String(),
        'settledAt': settledAt?.toIso8601String(),
      };

  static const Map<String, PaymentMode> _paymentModeLookup = {
    'banktransfer': PaymentMode.bankTransfer,
    'bank_transfer': PaymentMode.bankTransfer,
    'bank': PaymentMode.bankTransfer,
    'upi': PaymentMode.upi,
    'online': PaymentMode.upi,
    'gpay': PaymentMode.upi,
    'phonepe': PaymentMode.upi,
    'cash': PaymentMode.cash,
    'other': PaymentMode.other,
  };

  static const Map<String, AdvanceStatus> _statusLookup = {
    'partiallydeducted': AdvanceStatus.partiallyDeducted,
    'partial': AdvanceStatus.partiallyDeducted,
    'partially_deducted': AdvanceStatus.partiallyDeducted,
    'fullysettled': AdvanceStatus.fullySettled,
    'settled': AdvanceStatus.fullySettled,
    'deducted': AdvanceStatus.fullySettled,
    'fully_settled': AdvanceStatus.fullySettled,
    'cancelled': AdvanceStatus.cancelled,
    'void': AdvanceStatus.cancelled,
    'disbursed': AdvanceStatus.disbursed,
  };

  static DateTime _parseDateTime(dynamic value, DateTime fallback) {
    if (value == null) return fallback;
    if (value is DateTime) return value;
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.tryParse(value) ?? fallback;
    return fallback;
  }

  static DateTime? _parseNullableDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  static PaymentMode _parsePaymentMode(dynamic value) {
    if (value == null) return PaymentMode.cash;
    if (value is PaymentMode) return value;
    final str = value.toString().trim().toLowerCase();
    return _paymentModeLookup[str] ?? PaymentMode.other;
  }

  static AdvanceStatus _parseStatus(dynamic value) {
    if (value == null) return AdvanceStatus.disbursed;
    if (value is AdvanceStatus) return value;
    final str = value.toString().trim().toLowerCase();
    return _statusLookup[str] ?? AdvanceStatus.disbursed;
  }

  factory AdvancePayment.fromMap(Map<String, dynamic> map, String docId) {
    final amt = (map['amount'] as num?)?.toDouble() ?? 0.0;
    final rem = (map['remainingAmount'] as num?)?.toDouble() ?? amt;

    return AdvancePayment(
      id: docId.isNotEmpty ? docId : (map['id'] as String? ?? ''),
      employeeId: map['employeeId'] as String? ?? '',
      employeeName: map['employeeName'] as String? ?? '',
      amount: amt,
      remainingAmount: rem,
      date: _parseDateTime(map['date'], DateTime.now()),
      paymentMode: _parsePaymentMode(map['paymentMode']),
      status: _parseStatus(map['status']),
      disbursedBy: map['disbursedBy'] as String? ?? 'Admin',
      notes: map['notes'] as String?,
      payrollMonth: map['payrollMonth'] as String?,
      createdAt: _parseDateTime(map['createdAt'], DateTime.now()),
      settledAt: _parseNullableDateTime(map['settledAt']),
    );
  }

  AdvancePayment copyWith({
    String? id,
    String? employeeId,
    String? employeeName,
    double? amount,
    double? remainingAmount,
    DateTime? date,
    PaymentMode? paymentMode,
    AdvanceStatus? status,
    String? disbursedBy,
    String? notes,
    String? payrollMonth,
    DateTime? createdAt,
    DateTime? settledAt,
  }) {
    return AdvancePayment(
      id: id ?? this.id,
      employeeId: employeeId ?? this.employeeId,
      employeeName: employeeName ?? this.employeeName,
      amount: amount ?? this.amount,
      remainingAmount: remainingAmount ?? this.remainingAmount,
      date: date ?? this.date,
      paymentMode: paymentMode ?? this.paymentMode,
      status: status ?? this.status,
      disbursedBy: disbursedBy ?? this.disbursedBy,
      notes: notes ?? this.notes,
      payrollMonth: payrollMonth ?? this.payrollMonth,
      createdAt: createdAt ?? this.createdAt,
      settledAt: settledAt ?? this.settledAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AdvancePayment &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
