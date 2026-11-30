import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;

enum InventoryCategory {
  itElectronics,
  toolsEquipment,
  uniformsSafety,
  officeSupplies,
  rawMaterials,
  general,
}

enum InventoryTransactionType {
  restock,
  issue,
  returnItem,
  adjustment,
  damaged,
}

class InventoryItem {
  final String id;
  final String name;
  final String itemCode;
  final String category;
  final int quantity; // In-stock available
  final String unit; // 'Pcs', 'Units', 'Sets', 'Kg', 'Boxes'
  final int minStockAlert;
  final double unitPrice;
  final String location;
  final int assignedCount; // Number of items currently issued to staff
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  const InventoryItem({
    required this.id,
    required this.name,
    required this.itemCode,
    this.category = 'General',
    this.quantity = 0,
    this.unit = 'Pcs',
    this.minStockAlert = 5,
    this.unitPrice = 0.0,
    this.location = 'Main Storage',
    this.assignedCount = 0,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isOutOfStock => quantity <= 0;
  bool get isLowStock => quantity > 0 && quantity <= minStockAlert;
  int get totalQuantity => quantity + assignedCount;
  double get totalStockValue => quantity * unitPrice;

  InventoryItem copyWith({
    String? id,
    String? name,
    String? itemCode,
    String? category,
    int? quantity,
    String? unit,
    int? minStockAlert,
    double? unitPrice,
    String? location,
    int? assignedCount,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return InventoryItem(
      id: id ?? this.id,
      name: name ?? this.name,
      itemCode: itemCode ?? this.itemCode,
      category: category ?? this.category,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      minStockAlert: minStockAlert ?? this.minStockAlert,
      unitPrice: unitPrice ?? this.unitPrice,
      location: location ?? this.location,
      assignedCount: assignedCount ?? this.assignedCount,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'itemCode': itemCode,
        'category': category,
        'quantity': quantity,
        'unit': unit,
        'minStockAlert': minStockAlert,
        'unitPrice': unitPrice,
        'location': location,
        'assignedCount': assignedCount,
        'notes': notes,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory InventoryItem.fromMap(Map<String, dynamic> map, String docId) {
    final rawQty = map['quantity'];
    final parsedQty = rawQty is int
        ? rawQty
        : (int.tryParse(rawQty?.toString() ?? '0') ?? 0);

    final rawAssigned = map['assignedCount'];
    final parsedAssigned = rawAssigned is int
        ? rawAssigned
        : (int.tryParse(rawAssigned?.toString() ?? '0') ?? 0);

    final rawMin = map['minStockAlert'];
    final parsedMin = rawMin is int
        ? rawMin
        : (int.tryParse(rawMin?.toString() ?? '5') ?? 5);

    final rawPrice = map['unitPrice'];
    final parsedPrice = rawPrice is num
        ? rawPrice.toDouble()
        : (double.tryParse(rawPrice?.toString() ?? '0') ?? 0.0);

    return InventoryItem(
      id: docId.isNotEmpty ? docId : (map['id'] as String? ?? ''),
      name: map['name'] as String? ?? 'Unnamed Item',
      itemCode: map['itemCode'] as String? ?? '',
      category: map['category'] as String? ?? 'General',
      quantity: parsedQty < 0 ? 0 : parsedQty,
      unit: map['unit'] as String? ?? 'Pcs',
      minStockAlert: parsedMin < 0 ? 0 : parsedMin,
      unitPrice: parsedPrice < 0 ? 0.0 : parsedPrice,
      location: map['location'] as String? ?? 'Main Storage',
      assignedCount: parsedAssigned < 0 ? 0 : parsedAssigned,
      notes: map['notes'] as String?,
      createdAt: _parseDateTime(map['createdAt'], DateTime.now()),
      updatedAt: _parseDateTime(map['updatedAt'], DateTime.now()),
    );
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

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InventoryItem &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => '$name ($itemCode) - Qty: $quantity $unit';
}

class InventoryTransaction {
  final String id;
  final String itemId;
  final String itemName;
  final InventoryTransactionType type;
  final int quantity;
  final String? employeeId;
  final String? employeeName;
  final DateTime date;
  final String? notes;
  final String recordedBy;
  final DateTime createdAt;

  const InventoryTransaction({
    required this.id,
    required this.itemId,
    required this.itemName,
    required this.type,
    required this.quantity,
    this.employeeId,
    this.employeeName,
    required this.date,
    this.notes,
    this.recordedBy = 'Admin',
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'itemId': itemId,
        'itemName': itemName,
        'type': type.name,
        'quantity': quantity,
        'employeeId': employeeId,
        'employeeName': employeeName,
        'date': date.toIso8601String(),
        'notes': notes,
        'recordedBy': recordedBy,
        'createdAt': createdAt.toIso8601String(),
      };

  factory InventoryTransaction.fromMap(Map<String, dynamic> map, String docId) {
    final rawQty = map['quantity'];
    final parsedQty = rawQty is int
        ? rawQty
        : (int.tryParse(rawQty?.toString() ?? '1') ?? 1);

    final typeStr = (map['type'] as String? ?? '').toLowerCase();
    InventoryTransactionType type = InventoryTransactionType.restock;
    for (final t in InventoryTransactionType.values) {
      if (t.name.toLowerCase() == typeStr) {
        type = t;
        break;
      }
    }

    return InventoryTransaction(
      id: docId.isNotEmpty ? docId : (map['id'] as String? ?? ''),
      itemId: map['itemId'] as String? ?? '',
      itemName: map['itemName'] as String? ?? 'Item',
      type: type,
      quantity: parsedQty,
      employeeId: map['employeeId'] as String?,
      employeeName: map['employeeName'] as String?,
      date: InventoryItem._parseDateTime(map['date'], DateTime.now()),
      notes: map['notes'] as String?,
      recordedBy: map['recordedBy'] as String? ?? 'Admin',
      createdAt: InventoryItem._parseDateTime(map['createdAt'], DateTime.now()),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InventoryTransaction &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => '$type: $itemName ($quantity)';
}
