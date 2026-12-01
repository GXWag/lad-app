import 'package:cozy_glass/core/db/app_database.dart';
import 'package:cozy_glass/core/models/money_transaction.dart';
import 'package:cozy_glass/core/sync/sync_crypto.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('E2EE round trip and wrong passphrase', () async {
    final crypto = SyncCrypto();
    final salt = crypto.randomBytes(16);
    final key = await crypto.deriveKey(
      passphrase: 'correct horse battery staple',
      salt: salt,
      memoryCost: 1024,
      iterationCount: 1,
      parallelismCount: 1,
    );
    final envelope = await crypto.encryptMap({
      'text': 'привет',
      'amount': 12345,
    }, key);
    final clear = await crypto.decryptMap(envelope, key);
    expect(clear['text'], 'привет');
    expect(clear['amount'], 12345);

    final wrongKey = await crypto.deriveKey(
      passphrase: 'wrong passphrase',
      salt: salt,
      memoryCost: 1024,
      iterationCount: 1,
      parallelismCount: 1,
    );
    await expectLater(
      crypto.decryptMap(envelope, wrongKey),
      throwsA(isA<SyncCryptoException>()),
    );
  }, timeout: const Timeout(Duration(seconds: 30)));

  test('row-level merge keeps the newest updated_at', () async {
    final db = await AppDatabase.open(inMemory: true);
    addTearDown(db.close);
    final created = DateTime.fromMillisecondsSinceEpoch(1000);
    final transaction = MoneyTransaction(
      id: 'sync-test-tx',
      accountId: 'acc_card',
      categoryId: 'cat_food',
      kind: TransactionKind.expense,
      amountMinor: 10000,
      date: '2026-12-01',
      note: 'old',
      createdAt: created,
      updatedAt: created,
    );
    await db.saveTransaction(transaction);

    final newer = <String, Object?>{
      ...transaction.toMap(),
      'note': 'new',
      'updated_at': 2000,
    };
    final imported = await db.mergeSyncTables({
      'money_transactions': [newer],
    });
    expect(imported, 1);
    var rows = await db.transactions();
    expect(rows.single.note, 'new');

    final older = <String, Object?>{
      ...transaction.toMap(),
      'note': 'older',
      'updated_at': 500,
    };
    final skipped = await db.mergeSyncTables({
      'money_transactions': [older],
    });
    expect(skipped, 0);
    rows = await db.transactions();
    expect(rows.single.note, 'new');
  }, timeout: const Timeout(Duration(seconds: 30)));
}
