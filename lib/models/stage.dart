/// Статус етапу ремонту.
enum StageStatus {
  planned('Заплановано'),
  inProgress('У процесі'),
  done('Завершено');

  final String label;
  const StageStatus(this.label);

  /// Статус за назвою з Firestore; невідоме значення → planned.
  static StageStatus fromName(String? name) => StageStatus.values.firstWhere(
    (s) => s.name == name,
    orElse: () => StageStatus.planned,
  );
}

/// Етап ремонтних робіт (наприклад, "Електропроводка").
/// Зберігається у Firestore: users/{uid}/stages/{stageId}.
class Stage {
  final String id;
  final String name;
  final StageStatus status;

  /// Прогрес від 0 до 100 (%).
  final int progress;
  final String description;

  /// Публічні посилання на фото етапу у Supabase Storage.
  final List<String> photoUrls;

  const Stage({
    required this.id,
    required this.name,
    required this.status,
    required this.progress,
    this.description = '',
    this.photoUrls = const [],
  });

  /// Створення моделі з документа Firestore (id береться з документа).
  factory Stage.fromMap(String id, Map<String, dynamic> map) {
    return Stage(
      id: id,
      name: map['name'] as String? ?? '',
      status: StageStatus.fromName(map['status'] as String?),
      progress: (map['progress'] as num?)?.toInt() ?? 0,
      description: map['description'] as String? ?? '',
      photoUrls: List<String>.from(map['photoUrls'] as List? ?? const []),
    );
  }

  /// Поля документа Firestore (id не зберігається всередині документа).
  Map<String, dynamic> toMap() => {
    'name': name,
    'status': status.name,
    'progress': progress,
    'description': description,
    'photoUrls': photoUrls,
  };

  /// Копія об'єкта зі зміненими полями (об'єкти незмінні — immutable).
  Stage copyWith({
    String? id,
    String? name,
    StageStatus? status,
    int? progress,
    String? description,
    List<String>? photoUrls,
  }) {
    return Stage(
      id: id ?? this.id,
      name: name ?? this.name,
      status: status ?? this.status,
      progress: progress ?? this.progress,
      description: description ?? this.description,
      photoUrls: photoUrls ?? this.photoUrls,
    );
  }
}
