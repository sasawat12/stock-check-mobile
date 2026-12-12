int _toInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

class UserSession {
  final String token;
  final String username;
  final String role;

  const UserSession({
    required this.token,
    required this.username,
    required this.role,
  });
}

class Product {
  final int id;
  final String sku;
  final String name;
  final int? categoryId;
  final String categoryName;
  final String unit;
  final int quantity;
  final int minStock;
  final bool isLowStock;
  final String? updatedAt;

  const Product({
    required this.id,
    required this.sku,
    required this.name,
    this.categoryId,
    required this.categoryName,
    required this.unit,
    required this.quantity,
    required this.minStock,
    required this.isLowStock,
    this.updatedAt,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    final qty = _toInt(json['quantity']);
    final min = _toInt(json['min_stock']);

    return Product(
      id: _toInt(json['id']),
      sku: (json['sku'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      categoryId: json['category_id'] == null ? null : _toInt(json['category_id']),
      categoryName: (json['category_name'] ?? 'ไม่ระบุหมวดหมู่').toString(),
      unit: (json['unit'] ?? 'ชิ้น').toString(),
      quantity: qty,
      minStock: min,
      isLowStock: json['is_low_stock'] == true || qty <= min,
      updatedAt: json['updated_at']?.toString(),
    );
  }
}

class StockMovement {
  final int id;
  final int productId;
  final String sku;
  final String productName;
  final String unit;
  final String movementType;
  final int quantity;
  final String? note;
  final String performedBy;
  final String createdAt;

  const StockMovement({
    required this.id,
    required this.productId,
    required this.sku,
    required this.productName,
    required this.unit,
    required this.movementType,
    required this.quantity,
    this.note,
    required this.performedBy,
    required this.createdAt,
  });

  bool get isInbound => movementType.toUpperCase() == 'IN';

  factory StockMovement.fromJson(Map<String, dynamic> json) {
    return StockMovement(
      id: _toInt(json['id']),
      productId: _toInt(json['product_id']),
      sku: (json['sku'] ?? '').toString(),
      productName: (json['product_name'] ?? '').toString(),
      unit: (json['unit'] ?? 'ชิ้น').toString(),
      movementType: (json['movement_type'] ?? '').toString(),
      quantity: _toInt(json['quantity']),
      note: json['note']?.toString(),
      performedBy: (json['performed_by'] ?? '-').toString(),
      createdAt: (json['created_at'] ?? '').toString(),
    );
  }
}