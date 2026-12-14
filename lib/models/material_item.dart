/// Будівельний матеріал зі списку закупівлі.
/// Назва MaterialItem, а не Material, бо Material вже є віджетом у Flutter.
/// Зберігається у Firestore: users/{uid}/materials/{materialId}.
class MaterialItem {
  final String id;
  final String name;
  final double quantity;
  final String unit;

  /// Ціна за одиницю, ₴.
  final double price;
  final bool isBought;

  const MaterialItem({
    required this.id,
    required this.name,
    required this.quantity,
    required this.unit,
    required this.price,
    required this.isBought,
  });

  factory MaterialItem.fromMap(String id, Map<String, dynamic> map) {
    return MaterialItem(
      id: id,
      name: map['name'] as String? ?? '',
      quantity: (map['quantity'] as num?)?.toDouble() ?? 0,
      unit: map['unit'] as String? ?? '',
      price: (map['price'] as num?)?.toDouble() ?? 0,
      isBought: map['isBought'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'quantity': quantity,
    'unit': unit,
    'price': price,
    'isBought': isBought,
  };

  /// Загальна сума = кількість × ціна.
  double get total => quantity * price;

  MaterialItem copyWith({
    String? id,
    String? name,
    double? quantity,
    String? unit,
    double? price,
    bool? isBought,
  }) {
    return MaterialItem(
      id: id ?? this.id,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      price: price ?? this.price,
      isBought: isBought ?? this.isBought,
    );
  }
}
