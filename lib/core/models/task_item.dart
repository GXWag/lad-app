enum TaskPriority { low, normal, high }

TaskPriority taskPriorityFromDb(int value) {
  if (value <= 0) return TaskPriority.low;
  if (value >= 2) return TaskPriority.high;
  return TaskPriority.normal;
}

int taskPriorityToDb(TaskPriority priority) => priority.index;

class TaskItem {
  const TaskItem({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    this.notes = '',
    this.projectId,
    this.dueDate,
    this.dueTime,
    this.priority = TaskPriority.normal,
    this.done = false,
    this.completedAt,
    this.amountMinor,
    this.transactionId,
    this.deletedAt,
    this.syncHlc,
  });

  final String id;
  final String title;
  final String notes;
  final String? projectId;

  /// Local calendar date in `YYYY-MM-DD`.
  final String? dueDate;

  /// Optional `HH:mm`.
  final String? dueTime;
  final TaskPriority priority;
  final bool done;
  final DateTime? completedAt;
  final int? amountMinor;
  final String? transactionId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;
  final String? syncHlc;

  bool get isOverdue {
    if (done || dueDate == null) return false;
    final due = DateTime.tryParse(dueDate!);
    if (due == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return due.isBefore(today);
  }

  factory TaskItem.fromMap(Map<String, Object?> map) {
    return TaskItem(
      id: map['id']! as String,
      title: map['title']! as String,
      notes: map['notes'] as String? ?? '',
      projectId: map['project_id'] as String?,
      dueDate: map['due_date'] as String?,
      dueTime: map['due_time'] as String?,
      priority: taskPriorityFromDb((map['priority'] as int?) ?? 1),
      done: (map['done'] as int? ?? 0) == 1,
      completedAt: map['completed_at'] == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(map['completed_at']! as int),
      amountMinor: map['amount_minor'] as int?,
      transactionId: map['transaction_id'] as String?,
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
      'title': title,
      'notes': notes,
      'project_id': projectId,
      'due_date': dueDate,
      'due_time': dueTime,
      'priority': taskPriorityToDb(priority),
      'done': done ? 1 : 0,
      'completed_at': completedAt?.millisecondsSinceEpoch,
      'amount_minor': amountMinor,
      'transaction_id': transactionId,
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt.millisecondsSinceEpoch,
      'deleted_at': deletedAt?.millisecondsSinceEpoch,
      'sync_hlc': syncHlc,
    };
  }

  TaskItem copyWith({
    String? title,
    String? notes,
    String? projectId,
    bool clearProject = false,
    String? dueDate,
    bool clearDueDate = false,
    String? dueTime,
    bool clearDueTime = false,
    TaskPriority? priority,
    bool? done,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    int? amountMinor,
    bool clearAmount = false,
    String? transactionId,
    DateTime? updatedAt,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
    String? syncHlc,
  }) {
    return TaskItem(
      id: id,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      projectId: clearProject ? null : (projectId ?? this.projectId),
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      dueTime: clearDueTime ? null : (dueTime ?? this.dueTime),
      priority: priority ?? this.priority,
      done: done ?? this.done,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
      amountMinor: clearAmount ? null : (amountMinor ?? this.amountMinor),
      transactionId: transactionId ?? this.transactionId,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
      syncHlc: syncHlc ?? this.syncHlc,
    );
  }
}
