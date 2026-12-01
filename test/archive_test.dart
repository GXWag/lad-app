import 'package:cozy_glass/core/app_controller.dart';
import 'package:cozy_glass/core/db/app_database.dart';
import 'package:cozy_glass/core/models/money_transaction.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('archiving hides accounts from totals and selectors', () async {
    final db = await AppDatabase.open(inMemory: true);
    addTearDown(db.close);
    final controller = AppController(db);
    await controller.init();

    final account = controller.activeAccounts.first;
    await controller.addTransaction(
      accountId: account.id,
      categoryId: 'cat_food',
      kind: TransactionKind.expense,
      amountMinor: 10000,
      date: '2026-12-02',
      note: 'test',
    );
    expect(controller.accountBalanceMinor(account.id), -10000);

    await controller.archiveAccount(account.id);
    expect(
      controller.activeAccounts.any((item) => item.id == account.id),
      isFalse,
    );
    expect(controller.totalBalanceMinor, isNot(lessThan(0)));
    expect(
      controller.transactions.any((item) => item.accountId == account.id),
      isTrue,
    );
  }, timeout: const Timeout(Duration(seconds: 30)));

  test('archiving categories and projects keeps old labels', () async {
    final db = await AppDatabase.open(inMemory: true);
    addTearDown(db.close);
    final controller = AppController(db);
    await controller.init();

    await controller.archiveCategory('cat_food');
    await controller.archiveProject('proj_work');
    expect(
      controller.expenseCategories.any((item) => item.id == 'cat_food'),
      isFalse,
    );
    expect(
      controller.activeProjects.any((item) => item.id == 'proj_work'),
      isFalse,
    );
    expect(controller.categoryById('cat_food')?.name, 'Продукты');
    expect(controller.projectById('proj_work')?.name, 'Работа');
  }, timeout: const Timeout(Duration(seconds: 30)));
}
