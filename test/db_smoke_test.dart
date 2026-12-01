import 'package:cozy_glass/core/db/app_database.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('opens the in-memory database', () async {
    final db = await AppDatabase.open(inMemory: true);
    final accounts = await db.accounts();
    expect(accounts, isNotEmpty);
    await db.close();
  }, timeout: const Timeout(Duration(seconds: 30)));
}
