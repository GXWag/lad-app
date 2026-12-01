import 'dart:math' as math;

import 'package:flutter/foundation.dart' hide Category;
import 'package:uuid/uuid.dart';

import 'db/app_database.dart';
import 'models/account.dart';
import 'models/category.dart';
import 'models/money_transaction.dart';
import 'models/project.dart';
import 'models/task_item.dart';
import 'utils/dates.dart';

class AppController extends ChangeNotifier {
  AppController(this.db);

  final AppDatabase db;
  final Uuid _uuid = const Uuid();

  bool ready = false;
  String? loadError;

  List<Account> accounts = [];
  List<Category> categories = [];
  List<Project> projects = [];
  List<MoneyTransaction> transactions = [];
  List<TaskItem> tasks = [];
  Map<String, String> settings = {};

  Future<void> init() async {
    try {
      await reloadAll(notify: false);
      ready = true;
    } catch (error, stackTrace) {
      loadError = error.toString();
      debugPrint('AppController.init failed: $error\n$stackTrace');
    }
    notifyListeners();
  }

  Future<void> reloadAll({bool notify = true}) async {
    final results = await Future.wait([
      db.accounts(),
      db.categories(),
      db.projects(),
      db.transactions(),
      db.tasks(),
      db.settings(),
    ]);
    accounts = results[0] as List<Account>;
    categories = results[1] as List<Category>;
    projects = results[2] as List<Project>;
    transactions = results[3] as List<MoneyTransaction>;
    tasks = results[4] as List<TaskItem>;
    settings = results[5] as Map<String, String>;
    if (notify) notifyListeners();
  }

  Future<void> reloadTransactions() async {
    transactions = await db.transactions();
    notifyListeners();
  }

  Future<void> reloadTasks() async {
    tasks = await db.tasks();
    notifyListeners();
  }

  Future<void> reloadAccounts() async {
    accounts = await db.accounts();
    notifyListeners();
  }

  Future<void> reloadCategories() async {
    categories = await db.categories();
    notifyListeners();
  }

  Future<void> reloadProjects() async {
    projects = await db.projects();
    notifyListeners();
  }

  String get userName => settings['user_name'] ?? 'Алекс';

  int get monthlyBudgetMinor =>
      int.tryParse(settings['monthly_budget_minor'] ?? '') ?? 0;

  String get deviceId => settings['device_id'] ?? '';

  bool get isDemoSeeded => settings['demo_seeded'] == '1';

  bool get syncConfigured => settings['sync_provider'] == 'mailru';

  DateTime? get lastSyncAt {
    final raw = int.tryParse(settings['sync_last_at'] ?? '');
    return raw == null || raw <= 0
        ? null
        : DateTime.fromMillisecondsSinceEpoch(raw);
  }

  List<Account> get activeAccounts =>
      accounts.where((account) => !account.archived).toList();

  List<Category> get expenseCategories => categories
      .where(
        (category) =>
            !category.archived && category.kind == CategoryKind.expense,
      )
      .toList();

  List<Category> get incomeCategories => categories
      .where(
        (category) =>
            !category.archived && category.kind == CategoryKind.income,
      )
      .toList();

  List<Project> get activeProjects =>
      projects.where((project) => !project.archived).toList();

  Account? accountById(String? id) {
    if (id == null) return null;
    for (final account in accounts) {
      if (account.id == id) return account;
    }
    return null;
  }

  Category? categoryById(String? id) {
    if (id == null) return null;
    for (final category in categories) {
      if (category.id == id) return category;
    }
    return null;
  }

  Project? projectById(String? id) {
    if (id == null) return null;
    for (final project in projects) {
      if (project.id == id) return project;
    }
    return null;
  }

  int accountBalanceMinor(String accountId) {
    final account = accountById(accountId);
    if (account == null) return 0;
    var balance = account.openingBalanceMinor;
    for (final transaction in transactions) {
      if (transaction.kind == TransactionKind.expense &&
          transaction.accountId == accountId) {
        balance -= transaction.amountMinor;
      } else if (transaction.kind == TransactionKind.income &&
          transaction.accountId == accountId) {
        balance += transaction.amountMinor;
      } else if (transaction.kind == TransactionKind.transfer) {
        if (transaction.accountId == accountId) {
          balance -= transaction.amountMinor;
        }
        if (transaction.toAccountId == accountId) {
          balance += transaction.amountMinor;
        }
      }
    }
    return balance;
  }

  int get totalBalanceMinor {
    return activeAccounts.fold<int>(
      0,
      (sum, account) => sum + accountBalanceMinor(account.id),
    );
  }

  List<MoneyTransaction> transactionsForMonth(DateTime month) {
    final key = monthKey(month);
    return transactions
        .where((transaction) => transaction.date.startsWith(key))
        .toList();
  }

  int monthExpenseMinor(DateTime month) {
    return transactionsForMonth(month)
        .where((transaction) => transaction.kind == TransactionKind.expense)
        .fold<int>(0, (sum, transaction) => sum + transaction.amountMinor);
  }

  int monthIncomeMinor(DateTime month) {
    return transactionsForMonth(month)
        .where((transaction) => transaction.kind == TransactionKind.income)
        .fold<int>(0, (sum, transaction) => sum + transaction.amountMinor);
  }

  Map<String, int> expenseByCategory(DateTime month) {
    final result = <String, int>{};
    for (final transaction in transactionsForMonth(month)) {
      if (transaction.kind != TransactionKind.expense) continue;
      final key = transaction.categoryId ?? 'other';
      result[key] = (result[key] ?? 0) + transaction.amountMinor;
    }
    return result;
  }

  Map<int, int> dailyExpenses(DateTime month) {
    final result = <int, int>{};
    for (final transaction in transactionsForMonth(month)) {
      if (transaction.kind != TransactionKind.expense) continue;
      final date = parseDateKey(transaction.date);
      if (date == null) continue;
      result[date.day] = (result[date.day] ?? 0) + transaction.amountMinor;
    }
    return result;
  }

  List<MoneyTransaction> get recentTransactions {
    final sorted = [...transactions]
      ..sort((a, b) {
        final byDate = b.date.compareTo(a.date);
        if (byDate != 0) return byDate;
        return b.createdAt.compareTo(a.createdAt);
      });
    return sorted.take(4).toList();
  }

  List<TaskItem> get focusTasks {
    final today = todayKey();
    final list = tasks.where((task) {
      if (task.dueDate == today) return true;
      return task.isOverdue;
    }).toList();
    list.sort((a, b) {
      if (a.done != b.done) return a.done ? 1 : -1;
      final aTime = a.dueTime ?? '23:59';
      final bTime = b.dueTime ?? '23:59';
      final byTime = aTime.compareTo(bTime);
      if (byTime != 0) return byTime;
      return taskPriorityToDb(b.priority) - taskPriorityToDb(a.priority);
    });
    return list;
  }

  ({int done, int total}) get todayTaskStats {
    final list = focusTasks;
    final done = list.where((task) => task.done).length;
    return (done: done, total: list.length);
  }

  List<TaskItem> get upcomingPayments {
    final today = todayKey();
    final list = tasks.where((task) {
      if (task.done || task.amountMinor == null || task.dueDate == null) {
        return false;
      }
      return task.dueDate!.compareTo(today) >= 0;
    }).toList();
    list.sort((a, b) {
      final byDate = (a.dueDate ?? '').compareTo(b.dueDate ?? '');
      if (byDate != 0) return byDate;
      return (a.dueTime ?? '').compareTo(b.dueTime ?? '');
    });
    return list;
  }

  int get monthExpense => monthExpenseMinor(DateTime.now());

  int get monthIncome => monthIncomeMinor(DateTime.now());

  double get budgetProgress {
    if (monthlyBudgetMinor <= 0) return 0;
    return (monthExpense / monthlyBudgetMinor).clamp(0.0, 1.0).toDouble();
  }

  int get budgetRemainingMinor =>
      math.max(0, monthlyBudgetMinor - monthExpense);

  bool get hasData => transactions.isNotEmpty || tasks.isNotEmpty;

  String get transactionCategoryLabel {
    return '';
  }

  String categoryNameFor(MoneyTransaction transaction) {
    if (transaction.kind == TransactionKind.transfer) return 'Перевод';
    return categoryById(transaction.categoryId)?.name ?? 'Без категории';
  }

  String accountNameFor(MoneyTransaction transaction) {
    return accountById(transaction.accountId)?.name ?? 'Счёт';
  }

  Future<void> saveAccount(Account account) async {
    await db.saveAccount(account);
    await reloadAccounts();
  }

  Future<void> archiveAccount(String id) async {
    await db.archiveAccount(id);
    await reloadAccounts();
  }

  Future<void> saveCategory(Category category) async {
    await db.saveCategory(category);
    await reloadCategories();
  }

  Future<void> archiveCategory(String id) async {
    await db.archiveCategory(id);
    await reloadCategories();
  }

  Future<void> saveProject(Project project) async {
    await db.saveProject(project);
    await reloadProjects();
  }

  Future<void> archiveProject(String id) async {
    await db.archiveProject(id);
    await reloadProjects();
  }

  Future<MoneyTransaction> addTransaction({
    required String accountId,
    required TransactionKind kind,
    required int amountMinor,
    required String date,
    String? toAccountId,
    String? categoryId,
    String note = '',
  }) async {
    final now = DateTime.now();
    final transaction = MoneyTransaction(
      id: _uuid.v4(),
      accountId: accountId,
      toAccountId: toAccountId,
      categoryId: categoryId,
      kind: kind,
      amountMinor: amountMinor,
      date: date,
      note: note.trim(),
      createdAt: now,
      updatedAt: now,
    );
    await db.saveTransaction(transaction);
    await reloadTransactions();
    return transaction;
  }

  Future<void> updateTransaction(MoneyTransaction transaction) async {
    await db.saveTransaction(transaction.copyWith(updatedAt: DateTime.now()));
    await reloadTransactions();
  }

  Future<void> deleteTransaction(String id) async {
    await db.deleteTransaction(id);
    await reloadTransactions();
  }

  Future<TaskItem> addTask({
    required String title,
    String notes = '',
    String? projectId,
    String? dueDate,
    String? dueTime,
    TaskPriority priority = TaskPriority.normal,
    int? amountMinor,
  }) async {
    final now = DateTime.now();
    final task = TaskItem(
      id: _uuid.v4(),
      title: title.trim(),
      notes: notes.trim(),
      projectId: projectId,
      dueDate: dueDate,
      dueTime: dueTime,
      priority: priority,
      amountMinor: amountMinor,
      createdAt: now,
      updatedAt: now,
    );
    await db.saveTask(task);
    await reloadTasks();
    return task;
  }

  Future<void> updateTask(TaskItem task) async {
    await db.saveTask(task.copyWith(updatedAt: DateTime.now()));
    await reloadTasks();
  }

  Future<void> toggleTask(TaskItem task) async {
    final now = DateTime.now();
    final done = !task.done;
    await db.saveTask(
      task.copyWith(
        done: done,
        completedAt: done ? now : null,
        clearCompletedAt: !done,
        updatedAt: now,
      ),
    );
    await reloadTasks();
  }

  Future<void> deleteTask(String id) async {
    await db.deleteTask(id);
    await reloadTasks();
  }

  Future<void> setUserName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    await db.setSetting('user_name', trimmed);
    settings = {...settings, 'user_name': trimmed};
    notifyListeners();
  }

  Future<void> setMonthlyBudget(int minor) async {
    await db.setSetting('monthly_budget_minor', math.max(0, minor).toString());
    settings = {
      ...settings,
      'monthly_budget_minor': math.max(0, minor).toString(),
    };
    notifyListeners();
  }

  Future<void> seedDemo() async {
    await db.seedDemo();
    if (monthlyBudgetMinor == 0) {
      await db.setSetting('monthly_budget_minor', '8000000');
    }
    await reloadAll();
  }

  Future<void> clearAllData() async {
    await db.clearTransactionsAndTasks();
    await db.setSetting('demo_seeded', '0');
    await reloadAll();
  }
}
