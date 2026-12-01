import 'dart:io';

import 'package:flutter/foundation.dart' hide Category;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:uuid/uuid.dart';

import '../models/account.dart';
import '../models/category.dart';
import '../models/money_transaction.dart';
import '../models/project.dart';
import '../models/task_item.dart';
import '../utils/dates.dart';

class AppDatabase {
  AppDatabase._(this._db);

  final Database _db;

  static Future<AppDatabase> open({bool inMemory = false}) async {
    final isDesktop =
        !kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS);
    if (isDesktop || inMemory) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final String path;
    if (inMemory) {
      path = inMemoryDatabasePath;
    } else if (isDesktop) {
      final directory = await getApplicationSupportDirectory();
      await directory.create(recursive: true);
      path = p.join(directory.path, 'lad.db');
    } else {
      path = p.join(await getDatabasesPath(), 'lad.db');
    }

    final db = await openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
    );
    final appDatabase = AppDatabase._(db);
    await appDatabase.seedDefaults();
    return appDatabase;
  }

  static Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE accounts (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        kind TEXT NOT NULL,
        opening_balance_minor INTEGER NOT NULL DEFAULT 0,
        color INTEGER NOT NULL,
        icon TEXT NOT NULL,
        archived INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        deleted_at INTEGER
      )
    ''');
    await db.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        kind TEXT NOT NULL,
        icon TEXT NOT NULL,
        color INTEGER NOT NULL,
        archived INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        deleted_at INTEGER
      )
    ''');
    await db.execute('''
      CREATE TABLE projects (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        color INTEGER NOT NULL,
        icon TEXT NOT NULL,
        archived INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        deleted_at INTEGER
      )
    ''');
    await db.execute('''
      CREATE TABLE money_transactions (
        id TEXT PRIMARY KEY,
        account_id TEXT NOT NULL,
        to_account_id TEXT,
        category_id TEXT,
        kind TEXT NOT NULL,
        amount_minor INTEGER NOT NULL,
        date TEXT NOT NULL,
        note TEXT NOT NULL DEFAULT '',
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        deleted_at INTEGER,
        sync_hlc TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE tasks (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        notes TEXT NOT NULL DEFAULT '',
        project_id TEXT,
        due_date TEXT,
        due_time TEXT,
        priority INTEGER NOT NULL DEFAULT 1,
        done INTEGER NOT NULL DEFAULT 0,
        completed_at INTEGER,
        amount_minor INTEGER,
        transaction_id TEXT,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        deleted_at INTEGER,
        sync_hlc TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE operations (
        id TEXT PRIMARY KEY,
        device_id TEXT NOT NULL,
        hlc TEXT NOT NULL,
        entity TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        op_type TEXT NOT NULL,
        payload TEXT,
        created_at INTEGER NOT NULL,
        uploaded INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_transactions_date ON money_transactions(date)',
    );
    await db.execute(
      'CREATE INDEX idx_transactions_account ON money_transactions(account_id)',
    );
    await db.execute('CREATE INDEX idx_tasks_due ON tasks(due_date)');
    await db.execute(
      'CREATE INDEX idx_operations_uploaded ON operations(uploaded)',
    );
  }

  Future<void> seedDefaults() async {
    final now = DateTime.now();
    final nowMs = now.millisecondsSinceEpoch;
    final accountCount =
        Sqflite.firstIntValue(
          await _db.rawQuery('SELECT COUNT(*) FROM accounts'),
        ) ??
        0;
    if (accountCount == 0) {
      for (final account in _defaultAccounts(nowMs)) {
        await _db.insert(
          'accounts',
          account.toMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    }

    final categoryCount =
        Sqflite.firstIntValue(
          await _db.rawQuery('SELECT COUNT(*) FROM categories'),
        ) ??
        0;
    if (categoryCount == 0) {
      for (final category in _defaultCategories(nowMs)) {
        await _db.insert(
          'categories',
          category.toMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    }

    final projectCount =
        Sqflite.firstIntValue(
          await _db.rawQuery('SELECT COUNT(*) FROM projects'),
        ) ??
        0;
    if (projectCount == 0) {
      for (final project in _defaultProjects(nowMs)) {
        await _db.insert(
          'projects',
          project.toMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
    }

    final defaults = <String, String>{
      'user_name': 'Алекс',
      'monthly_budget_minor': '0',
      'device_id': const Uuid().v4(),
      'demo_seeded': '0',
    };
    for (final entry in defaults.entries) {
      await _db.insert('settings', {
        'key': entry.key,
        'value': entry.value,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
  }

  List<Account> _defaultAccounts(int nowMs) {
    final createdAt = DateTime.fromMillisecondsSinceEpoch(nowMs);
    return [
      Account(
        id: 'acc_cash',
        name: 'Наличные',
        kind: AccountKind.cash,
        openingBalanceMinor: 0,
        color: 0xFFFFE4DA,
        icon: 'assets/icons/money_bag.png',
        createdAt: createdAt,
        updatedAt: createdAt,
      ),
      Account(
        id: 'acc_card',
        name: 'Карта',
        kind: AccountKind.card,
        openingBalanceMinor: 0,
        color: 0xFFEDE5FF,
        icon: 'assets/icons/credit_card.png',
        createdAt: createdAt,
        updatedAt: createdAt,
      ),
      Account(
        id: 'acc_savings',
        name: 'Сбережения',
        kind: AccountKind.savings,
        openingBalanceMinor: 0,
        color: 0xFFDDF6EC,
        icon: 'assets/icons/bank.png',
        createdAt: createdAt,
        updatedAt: createdAt,
      ),
    ];
  }

  List<Category> _defaultCategories(int nowMs) {
    final createdAt = DateTime.fromMillisecondsSinceEpoch(nowMs);
    Category make(
      String id,
      String name,
      CategoryKind kind,
      String icon,
      int color,
    ) {
      return Category(
        id: id,
        name: name,
        kind: kind,
        icon: icon,
        color: color,
        createdAt: createdAt,
        updatedAt: createdAt,
      );
    }

    return [
      make(
        'cat_food',
        'Продукты',
        CategoryKind.expense,
        'assets/icons/shopping_cart.png',
        0xFFFFE4DA,
      ),
      make(
        'cat_transport',
        'Транспорт',
        CategoryKind.expense,
        'assets/icons/automobile.png',
        0xFFE3F0FF,
      ),
      make(
        'cat_home',
        'Жильё',
        CategoryKind.expense,
        'assets/icons/house.png',
        0xFFEDE5FF,
      ),
      make(
        'cat_health',
        'Здоровье',
        CategoryKind.expense,
        'assets/icons/heart.png',
        0xFFDDF6EC,
      ),
      make(
        'cat_fun',
        'Развлечения',
        CategoryKind.expense,
        'assets/icons/party.png',
        0xFFFFF1CF,
      ),
      make(
        'cat_cafe',
        'Кафе',
        CategoryKind.expense,
        'assets/icons/pot_of_food.png',
        0xFFFFE4DA,
      ),
      make(
        'cat_shop',
        'Покупки',
        CategoryKind.expense,
        'assets/icons/gift.png',
        0xFFEDE5FF,
      ),
      make(
        'cat_other_expense',
        'Другое',
        CategoryKind.expense,
        'assets/icons/money_wings.png',
        0xFFE3F0FF,
      ),
      make(
        'cat_salary',
        'Зарплата',
        CategoryKind.income,
        'assets/icons/money_bag.png',
        0xFFDDF6EC,
      ),
      make(
        'cat_freelance',
        'Фриланс',
        CategoryKind.income,
        'assets/icons/light_bulb.png',
        0xFFFFF1CF,
      ),
      make(
        'cat_gift',
        'Подарки',
        CategoryKind.income,
        'assets/icons/gift.png',
        0xFFEDE5FF,
      ),
      make(
        'cat_other_income',
        'Другое',
        CategoryKind.income,
        'assets/icons/bank.png',
        0xFFE3F0FF,
      ),
    ];
  }

  List<Project> _defaultProjects(int nowMs) {
    final createdAt = DateTime.fromMillisecondsSinceEpoch(nowMs);
    Project make(String id, String name, int color, String icon) {
      return Project(
        id: id,
        name: name,
        color: color,
        icon: icon,
        createdAt: createdAt,
        updatedAt: createdAt,
      );
    }

    return [
      make('proj_personal', 'Личное', 0xFFFF8E7A, 'assets/icons/heart.png'),
      make('proj_work', 'Работа', 0xFF7C5CFC, 'assets/icons/rocket.png'),
      make('proj_home', 'Дом', 0xFF2FBF9B, 'assets/icons/house.png'),
    ];
  }

  Future<List<Account>> accounts() async {
    final rows = await _db.query(
      'accounts',
      where: 'deleted_at IS NULL',
      orderBy: 'created_at ASC',
    );
    return rows.map(Account.fromMap).toList();
  }

  Future<List<Category>> categories() async {
    final rows = await _db.query(
      'categories',
      where: 'deleted_at IS NULL',
      orderBy: 'kind ASC, created_at ASC',
    );
    return rows.map(Category.fromMap).toList();
  }

  Future<List<Project>> projects() async {
    final rows = await _db.query(
      'projects',
      where: 'deleted_at IS NULL',
      orderBy: 'created_at ASC',
    );
    return rows.map(Project.fromMap).toList();
  }

  Future<List<MoneyTransaction>> transactions() async {
    final rows = await _db.query(
      'money_transactions',
      where: 'deleted_at IS NULL',
      orderBy: 'date DESC, created_at DESC',
    );
    return rows.map(MoneyTransaction.fromMap).toList();
  }

  Future<List<TaskItem>> tasks() async {
    final rows = await _db.query(
      'tasks',
      where: 'deleted_at IS NULL',
      orderBy: 'done ASC, CASE WHEN due_date IS NULL THEN 1 ELSE 0 END, due_date ASC, priority DESC, created_at DESC',
    );
    return rows.map(TaskItem.fromMap).toList();
  }

  Future<Map<String, String>> settings() async {
    final rows = await _db.query('settings');
    return {
      for (final row in rows) row['key']! as String: row['value']! as String,
    };
  }

  Future<String?> setting(String key) async {
    final rows = await _db.query(
      'settings',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> setSetting(String key, String value) async {
    await _db.insert('settings', {
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> saveAccount(Account account) async {
    await _db.insert(
      'accounts',
      account.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> saveCategory(Category category) async {
    await _db.insert(
      'categories',
      category.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> saveProject(Project project) async {
    await _db.insert(
      'projects',
      project.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> archiveAccount(String id) async {
    await _db.update(
      'accounts',
      {'archived': 1, 'updated_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> archiveCategory(String id) async {
    await _db.update(
      'categories',
      {'archived': 1, 'updated_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> archiveProject(String id) async {
    await _db.update(
      'projects',
      {'archived': 1, 'updated_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> saveTransaction(MoneyTransaction transaction) async {
    await _db.insert(
      'money_transactions',
      transaction.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteTransaction(String id) async {
    await _db.update(
      'money_transactions',
      {
        'deleted_at': DateTime.now().millisecondsSinceEpoch,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> saveTask(TaskItem task) async {
    await _db.insert(
      'tasks',
      task.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteTask(String id) async {
    await _db.update(
      'tasks',
      {
        'deleted_at': DateTime.now().millisecondsSinceEpoch,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> clearTransactionsAndTasks() async {
    await _db.delete('money_transactions');
    await _db.delete('tasks');
    await _db.delete('operations');
    await _db.update('accounts', {'opening_balance_minor': 0});
  }

  static const syncTables = [
    'accounts',
    'categories',
    'projects',
    'money_transactions',
    'tasks',
  ];

  Future<Map<String, List<Map<String, Object?>>>> exportSyncTables() async {
    final result = <String, List<Map<String, Object?>>>{};
    for (final table in syncTables) {
      result[table] = await _db.query(table);
    }
    return result;
  }

  Future<int> mergeSyncTables(
    Map<String, List<Map<String, Object?>>> tables,
  ) async {
    var imported = 0;
    await _db.transaction((txn) async {
      for (final entry in tables.entries) {
        if (!syncTables.contains(entry.key)) continue;
        for (final row in entry.value) {
          final id = row['id'] as String?;
          if (id == null) continue;
          final remoteUpdated = row['updated_at'] as int? ?? 0;
          final existing = await txn.query(
            entry.key,
            columns: ['updated_at'],
            where: 'id = ?',
            whereArgs: [id],
            limit: 1,
          );
          if (existing.isEmpty) {
            await txn.insert(
              entry.key,
              row,
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
            imported++;
            continue;
          }
          final localUpdated = existing.first['updated_at'] as int? ?? 0;
          if (remoteUpdated > localUpdated) {
            await txn.insert(
              entry.key,
              row,
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
            imported++;
          }
        }
      }
    });
    return imported;
  }

  Future<void> clearSyncTables() async {
    await _db.transaction((txn) async {
      for (final table in syncTables) {
        await txn.delete(table);
      }
      await txn.delete('operations');
    });
  }

  Future<int> replaceSyncTables(
    Map<String, List<Map<String, Object?>>> tables,
  ) async {
    var imported = 0;
    await _db.transaction((txn) async {
      for (final table in syncTables) {
        await txn.delete(table);
      }
      await txn.delete('operations');
      for (final entry in tables.entries) {
        if (!syncTables.contains(entry.key)) continue;
        for (final row in entry.value) {
          await txn.insert(
            entry.key,
            row,
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
          imported++;
        }
      }
    });
    return imported;
  }

  Future<void> seedDemo() async {
    final now = DateTime.now();
    final today = dateKey(now);
    final yesterday = dateKey(now.subtract(const Duration(days: 1)));
    final dayBefore = dateKey(now.subtract(const Duration(days: 2)));
    final firstOfMonth = DateTime(now.year, now.month, 1);
    final firstKey = dateKey(firstOfMonth);
    final nowMs = now.millisecondsSinceEpoch;
    final created = DateTime.fromMillisecondsSinceEpoch(nowMs);
    final demoTransactions = <MoneyTransaction>[
      MoneyTransaction(
        id: 'demo-tx-salary',
        accountId: 'acc_card',
        categoryId: 'cat_salary',
        kind: TransactionKind.income,
        amountMinor: 8500000,
        date: firstKey,
        note: 'Зарплата за месяц',
        createdAt: created,
        updatedAt: created,
      ),
      MoneyTransaction(
        id: 'demo-tx-rent',
        accountId: 'acc_card',
        categoryId: 'cat_home',
        kind: TransactionKind.expense,
        amountMinor: 4500000,
        date: firstKey,
        note: 'Аренда квартиры',
        createdAt: created,
        updatedAt: created,
      ),
      MoneyTransaction(
        id: 'demo-tx-internet',
        accountId: 'acc_card',
        categoryId: 'cat_other_expense',
        kind: TransactionKind.expense,
        amountMinor: 90000,
        date: dayBefore,
        note: 'Интернет',
        createdAt: created,
        updatedAt: created,
      ),
      MoneyTransaction(
        id: 'demo-tx-food',
        accountId: 'acc_card',
        categoryId: 'cat_food',
        kind: TransactionKind.expense,
        amountMinor: 248000,
        date: today,
        note: 'Продукты на неделю',
        createdAt: created,
        updatedAt: created,
      ),
      MoneyTransaction(
        id: 'demo-tx-taxi',
        accountId: 'acc_cash',
        categoryId: 'cat_transport',
        kind: TransactionKind.expense,
        amountMinor: 64000,
        date: today,
        note: 'Такси до офиса',
        createdAt: created,
        updatedAt: created,
      ),
      MoneyTransaction(
        id: 'demo-tx-cafe',
        accountId: 'acc_cash',
        categoryId: 'cat_cafe',
        kind: TransactionKind.expense,
        amountMinor: 125000,
        date: yesterday,
        note: 'Обед с командой',
        createdAt: created,
        updatedAt: created,
      ),
      MoneyTransaction(
        id: 'demo-tx-coffee',
        accountId: 'acc_cash',
        categoryId: 'cat_cafe',
        kind: TransactionKind.expense,
        amountMinor: 35000,
        date: dateKey(now.subtract(const Duration(days: 3))),
        note: 'Кофе',
        createdAt: created,
        updatedAt: created,
      ),
      MoneyTransaction(
        id: 'demo-tx-groceries-2',
        accountId: 'acc_card',
        categoryId: 'cat_food',
        kind: TransactionKind.expense,
        amountMinor: 182000,
        date: dateKey(now.subtract(const Duration(days: 5))),
        note: 'Продукты',
        createdAt: created,
        updatedAt: created,
      ),
      MoneyTransaction(
        id: 'demo-tx-taxi-2',
        accountId: 'acc_cash',
        categoryId: 'cat_transport',
        kind: TransactionKind.expense,
        amountMinor: 52000,
        date: dateKey(now.subtract(const Duration(days: 8))),
        note: 'Такси',
        createdAt: created,
        updatedAt: created,
      ),
      MoneyTransaction(
        id: 'demo-tx-cinema',
        accountId: 'acc_cash',
        categoryId: 'cat_fun',
        kind: TransactionKind.expense,
        amountMinor: 120000,
        date: dateKey(now.subtract(const Duration(days: 11))),
        note: 'Кино',
        createdAt: created,
        updatedAt: created,
      ),
      MoneyTransaction(
        id: 'demo-tx-groceries-early',
        accountId: 'acc_card',
        categoryId: 'cat_food',
        kind: TransactionKind.expense,
        amountMinor: 143000,
        date: dateKey(now.subtract(const Duration(days: 13))),
        note: 'Продукты',
        createdAt: created,
        updatedAt: created,
      ),
    ];
    final demoTasks = <TaskItem>[
      TaskItem(
        id: 'demo-task-call',
        title: 'Созвон с командой',
        dueDate: today,
        dueTime: '10:00',
        projectId: 'proj_work',
        priority: TaskPriority.high,
        done: true,
        completedAt: created,
        createdAt: created,
        updatedAt: created,
      ),
      TaskItem(
        id: 'demo-task-internet',
        title: 'Оплатить интернет',
        dueDate: today,
        dueTime: '12:30',
        projectId: 'proj_home',
        priority: TaskPriority.normal,
        amountMinor: 90000,
        createdAt: created,
        updatedAt: created,
      ),
      TaskItem(
        id: 'demo-task-food',
        title: 'Купить продукты',
        dueDate: today,
        dueTime: '18:00',
        projectId: 'proj_personal',
        priority: TaskPriority.normal,
        amountMinor: 250000,
        createdAt: created,
        updatedAt: created,
      ),
      TaskItem(
        id: 'demo-task-doctor',
        title: 'Записаться к врачу',
        dueDate: dateKey(now.add(const Duration(days: 1))),
        dueTime: '11:00',
        projectId: 'proj_personal',
        priority: TaskPriority.normal,
        createdAt: created,
        updatedAt: created,
      ),
      TaskItem(
        id: 'demo-task-papers',
        title: 'Разобрать документы',
        projectId: 'proj_work',
        priority: TaskPriority.low,
        createdAt: created,
        updatedAt: created,
      ),
    ];

    await _db.transaction((txn) async {
      await txn.delete('money_transactions', where: "id LIKE 'demo-%'");
      await txn.delete('tasks', where: "id LIKE 'demo-%'");
      for (final transaction in demoTransactions) {
        await txn.insert(
          'money_transactions',
          transaction.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final task in demoTasks) {
        await txn.insert(
          'tasks',
          task.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await txn.insert('settings', {
        'key': 'demo_seeded',
        'value': '1',
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }

  Future<void> close() => _db.close();
}
