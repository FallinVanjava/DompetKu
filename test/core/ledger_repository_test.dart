import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:dompetku/core/database/database_key_manager.dart';
import 'package:dompetku/core/database/database_opener.dart';
import 'package:dompetku/core/database/encrypted_database.dart';
import 'package:dompetku/core/errors/domain_errors.dart';
import 'package:dompetku/features/ledger/data/ledger_repository.dart';

void main() {
  late Directory dir;
  late AppDatabase db;
  late DriftLedgerRepository repository;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('dompetku_ledger_test');
    db = AppDatabase(
      openEncryptedExecutor(
        File('${dir.path}/ledger.sqlite'),
        DatabaseKeyManager.generateKeyHex(Random.secure()),
      ),
    );
    repository = DriftLedgerRepository(db);
    await repository.initializeWallet(openingBalance: 1000000);
  });

  tearDown(() async {
    await db.close();
    await dir.delete(recursive: true);
  });

  test('initializing an existing wallet is a no-op', () async {
    await repository.initializeWallet(openingBalance: 5000, name: 'Lain');
    expect((await repository.requireWallet()).openingBalance, 1000000);
  });

  test('deleting income never pushes available balance below zero', () async {
    await repository.addTransaction(
      type: 'INCOME',
      amount: 5000,
      categoryId: 'cat_income_salary',
      date: '2026-12-03',
    );
    await repository.addTransaction(
      type: 'EXPENSE',
      amount: 1005000,
      categoryId: 'cat_expense_food',
      date: '2026-12-03',
    );
    final rows = await db.select(db.transactions).get();
    final income = rows.firstWhere((row) => row.type == 'INCOME');
    final expense = rows.firstWhere((row) => row.type == 'EXPENSE');

    await expectLater(
      repository.deleteTransaction(income.id),
      throwsA(isA<InsufficientAvailableBalance>()),
    );
    expect(await repository.availableBalance(), 0);

    await repository.deleteTransaction(expense.id);
    await repository.deleteTransaction(income.id);
    expect(await repository.availableBalance(), 1000000);
  });

  test('available balance follows ledger and savings transfers', () async {
    await repository.addTransaction(
      type: 'EXPENSE',
      amount: 100000,
      categoryId: 'cat_expense_food',
      date: '2026-12-01',
    );
    await repository.addTransaction(
      type: 'INCOME',
      amount: 50000,
      categoryId: 'cat_income_salary',
      date: '2026-12-02',
    );
    expect(await repository.availableBalance(), 950000);
  });

  test('budget usage only counts expenses in the selected month', () async {
    const food = 'cat_expense_food';
    await repository.addTransaction(
      type: 'EXPENSE',
      amount: 80000,
      categoryId: food,
      date: '2026-11-30',
    );
    await repository.addTransaction(
      type: 'EXPENSE',
      amount: 100000,
      categoryId: food,
      date: '2026-12-01',
    );
    await repository.addTransaction(
      type: 'EXPENSE',
      amount: 25000,
      categoryId: 'cat_expense_transport',
      date: '2026-12-15',
    );
    await repository.addTransaction(
      type: 'INCOME',
      amount: 50000,
      categoryId: 'cat_income_salary',
      date: '2026-12-20',
    );

    expect(await repository.budgetUsed(food, 2026, 12), 100000);
    expect(await repository.budgetUsed(food, 2026, 11), 80000);
    expect(await repository.budgetUsed(food, 2027, 1), 0);
    expect(() => repository.budgetUsed(food, 2026, 13), throwsRangeError);
  });

  test('spending by category groups expenses in range', () async {
    await repository.addTransaction(
      type: 'EXPENSE',
      amount: 120000,
      categoryId: 'cat_expense_food',
      date: '2026-12-02',
    );
    await repository.addTransaction(
      type: 'EXPENSE',
      amount: 30000,
      categoryId: 'cat_expense_food',
      date: '2026-12-03',
    );
    await repository.addTransaction(
      type: 'EXPENSE',
      amount: 25000,
      categoryId: 'cat_expense_transport',
      date: '2026-12-15',
    );
    await repository.addTransaction(
      type: 'INCOME',
      amount: 50000,
      categoryId: 'cat_income_salary',
      date: '2026-12-20',
    );

    final spending = await repository.spendingByCategory(
      '2026-12-01',
      '2026-12-31',
    );

    expect(spending.length, 2);
    expect(spending.first.name, 'Makanan');
    expect(spending.first.total, 150000);
    expect(spending.last.total, 25000);
    expect(
      await repository.spendingByCategory('2026-11-01', '2026-11-30'),
      isEmpty,
    );
  });
}
