enum AccountKind { cash, card, savings, other }

AccountKind accountKindFromDb(String value) {
  return AccountKind.values.firstWhere(
    (kind) => kind.name == value,
    orElse: () => AccountKind.other,
  );
}

class Account {
  const Account({
    required this.id,
    required this.name,
    required this.kind,
    required this.openingBalanceMinor,
    required this.color,
    required this.icon,
    required this.createdAt,
    required this.updatedAt,
    this.archived = false,
    this.deletedAt,
  });

  final String id;
  final String name;
  final AccountKind kind;
  final int openingBalanceMinor;
  final int color;
  final String icon;
  final bool archived;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  factory Account.fromMap(Map<String, Object?> map) {
    return Account(
      id: map['id']! as String,
      name: map['name']! as String,
      kind: accountKindFromDb(map['kind']! as String),
      openingBalanceMinor: map['opening_balance_minor']! as int,
      color: map['color']! as int,
      icon: map['icon']! as String,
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
      'opening_balance_minor': openingBalanceMinor,
      'color': color,
      'icon': icon,
      'archived': archived ? 1 : 0,
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt.millisecondsSinceEpoch,
      'deleted_at': deletedAt?.millisecondsSinceEpoch,
    };
  }

  Account copyWith({
    String? name,
    AccountKind? kind,
    int? openingBalanceMinor,
    int? color,
    String? icon,
    bool? archived,
    DateTime? updatedAt,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
  }) {
    return Account(
      id: id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      openingBalanceMinor: openingBalanceMinor ?? this.openingBalanceMinor,
      color: color ?? this.color,
      icon: icon ?? this.icon,
      archived: archived ?? this.archived,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
    );
  }
}
