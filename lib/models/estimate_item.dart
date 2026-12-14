/// Стаття кошторису: категорія витрат з плановою та фактичною сумою.
/// Зберігається у Firestore: users/{uid}/estimate/{itemId}.
class EstimateItem {
  final String id;
  final String category;
  final int planned;
  final int actual;

  const EstimateItem({
    required this.id,
    required this.category,
    required this.planned,
    required this.actual,
  });

  factory EstimateItem.fromMap(String id, Map<String, dynamic> map) {
    return EstimateItem(
      id: id,
      category: map['category'] as String? ?? '',
      planned: (map['planned'] as num?)?.toInt() ?? 0,
      actual: (map['actual'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
    'category': category,
    'planned': planned,
    'actual': actual,
  };

  /// Скільки ще лишилось від плану (може бути від'ємним — перевитрата).
  int get difference => planned - actual;

  EstimateItem copyWith({
    String? id,
    String? category,
    int? planned,
    int? actual,
  }) {
    return EstimateItem(
      id: id ?? this.id,
      category: category ?? this.category,
      planned: planned ?? this.planned,
      actual: actual ?? this.actual,
    );
  }
}
