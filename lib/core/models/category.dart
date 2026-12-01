enum CategoryKind { expense, income }

CategoryKind categoryKindFromDb(String value) {
  return CategoryKind.values.firstWhere(
    (kind) => kind.name == value,
    orElse: () => CategoryKind.expense,
  );
}

class Category {
  const Category({
    required this.id,
    required this.name,
    required this.kind,
    required this.icon,
    required this.color,
    required this.createdAt,
    required this.updatedAt,
    this.archived = false,
    this.deletedAt,
  });

  final String id;
  final String name;
  final CategoryKind kind;
  final String icon;
  final int color;
  final bool archived;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  factory Category.fromMap(Map<String, Object?> map) {
    return Category(
      id: map['id']! as String,
      name: map['name']! as String,
      kind: categoryKindFromDb(map['kind']! as String),
      icon: map['icon']! as String,
      color: map['color']! as int,
      archived: (map['archived'] as int? ?? 0) == 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at']! as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at']! as int),
      deletedAt: map['deleted_at'] == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(map['deleted_at']! as int),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'name': name,
      'kind': kind.name,
      'icon': icon,
      'color': color,
      'archived': archived ? 1 : 0,
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt.millisecondsSinceEpoch,
      'deleted_at': deletedAt?.millisecondsSinceEpoch,
    };
  }

  Category copyWith({
    String? name,
    CategoryKind? kind,
    String? icon,
    int? color,
    bool? archived,
    DateTime? updatedAt,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
  }) {
    return Category(
      id: id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      archived: archived ?? this.archived,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
    );
  }
}
