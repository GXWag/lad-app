enum TransactionKind { expense, income, transfer }

TransactionKind transactionKindFromDb(String value) {
  return TransactionKind.values.firstWhere(
    (kind) => kind.name == value,
    orElse: () => TransactionKind.expense,
  );
}

class MoneyTransaction {
  const MoneyTransaction({
    required this.id,
    required this.accountId,
    required this.kind,
    required this.amountMinor,
    required this.date,
    required this.createdAt,
    required this.updatedAt,
    this.toAccountId,
    this.categoryId,
    this.note = '',
    this.deletedAt,
    this.syncHlc,
  });

  final String id;
  final String accountId;
  final String? toAccountId;
  final String? categoryId;
  final TransactionKind kind;
  final int amountMinor;

  /// Local calendar date in `YYYY-MM-DD`.
  final String date;
  final String note;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final String? syncHlc;

  bool get isExpense => kind == TransactionKind.expense;
  bool get isIncome => kind == TransactionKind.income;
  bool get isTransfer => kind == TransactionKind.transfer;

  factory MoneyTransaction.fromMap(Map<String, Object?> map) {
    return MoneyTransaction(
      id: map['id']! as String,
      accountId: map['account_id']! as String,
      toAccountId: map['to_account_id'] as String?,
      categoryId: map['category_id'] as String?,
      kind: transactionKindFromDb(map['kind']! as String),
      amountMinor: map['amount_minor']! as int,
      date: map['date']! as String,
      note: map['note'] as String? ?? '',
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at']! as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at']! as int),
      deletedAt: map['deleted_at'] == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(map['deleted_at']! as int),
      syncHlc: map['sync_hlc'] as String?,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'account_id': accountId,
      'to_account_id': toAccountId,
      'category_id': categoryId,
      'kind': kind.name,
      'amount_minor': amountMinor,
      'date': date,
      'note': note,
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt.millisecondsSinceEpoch,
      'deleted_at': deletedAt?.millisecondsSinceEpoch,
      'sync_hlc': syncHlc,
    };
  }

  MoneyTransaction copyWith({
    String? accountId,
    String? toAccountId,
    bool clearToAccount = false,
    String? categoryId,
    bool clearCategory = false,
    TransactionKind? kind,
    int? amountMinor,
    String? date,
    String? note,
    DateTime? updatedAt,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
    String? syncHlc,
  }) {
    return MoneyTransaction(
      id: id,
      accountId: accountId ?? this.accountId,
      toAccountId: clearToAccount ? null : (toAccountId ?? this.toAccountId),
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      kind: kind ?? this.kind,
      amountMinor: amountMinor ?? this.amountMinor,
      date: date ?? this.date,
      note: note ?? this.note,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
      syncHlc: syncHlc ?? this.syncHlc,
    );
  }
}
