import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:dompetku/core/database/database_key_manager.dart';
import 'package:dompetku/core/database/database_opener.dart';
import 'package:dompetku/core/database/encrypted_database.dart';
import 'package:dompetku/core/errors/domain_errors.dart';
import 'package:dompetku/core/utils/date_utils.dart';
import 'package:dompetku/features/ledger/data/ledger_repository.dart';
import 'package:dompetku/features/savings/data/savings_repository.dart';

void main() {
  late Directory dir;
  late AppDatabase db;
  late DriftLedgerRepository ledger;
  late DriftSavingsRepository savings;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('dompetku_savings');
    db = AppDatabase(
      openEncryptedExecutor(
        File('${dir.path}/savings.sqlite'),
        DatabaseKeyManager.generateKeyHex(Random.secure()),
      ),
    );
    ledger = DriftLedgerRepository(db);
    savings = DriftSavingsRepository(db);
    await ledger.initializeWallet(openingBalance: 1000000);
  });

  tearDown(() async {
    await db.close();
    await dir.delete(recursive: true);
  });

  test('goal balance follows deposits and withdrawals', () async {
    final date = localDateString(DateTime.now());
    await savings.createGoal(name: 'Laptop', targetAmount: 5000000);
    final goal = (await savings.watchGoals().first).single;

    await savings.deposit(goalId: goal.id, amount: 700000, date: date);
    expect(await savings.goalBalance(goal.id), 700000);
    expect(await savings.totalBalance(), 700000);
    expect(await ledger.availableBalance(), 300000);

    await savings.withdraw(goalId: goal.id, amount: 200000, date: date);
    expect(await savings.goalBalance(goal.id), 500000);
    expect(await ledger.availableBalance(), 500000);
  });

  test('rejects deposit above available and withdrawal above goal', () async {
    final date = localDateString(DateTime.now());
    await savings.createGoal(name: 'Dana Darurat', targetAmount: 3000000);
    final goal = (await savings.watchGoals().first).single;

    await expectLater(
      () => savings.deposit(goalId: goal.id, amount: 2000000, date: date),
      throwsA(isA<InsufficientAvailableBalance>()),
    );
    await savings.deposit(goalId: goal.id, amount: 100000, date: date);
    await expectLater(
      () => savings.withdraw(goalId: goal.id, amount: 200000, date: date),
      throwsA(isA<InsufficientSavingsBalance>()),
    );
  });

  test('goal with balance cannot be archived until emptied', () async {
    final date = localDateString(DateTime.now());
    await savings.createGoal(name: 'Liburan', targetAmount: 1000000);
    final goal = (await savings.watchGoals().first).single;
    await savings.deposit(goalId: goal.id, amount: 300000, date: date);

    await expectLater(
      () => savings.archiveGoal(goal.id),
      throwsA(isA<SavingsGoalHasBalance>()),
    );
    await savings.withdraw(goalId: goal.id, amount: 300000, date: date);
    await savings.archiveGoal(goal.id);
    expect(await savings.watchGoals().first, isEmpty);
  });

  test('deleting a goal removes history and returns balance', () async {
    final date = localDateString(DateTime.now());
    await savings.createGoal(name: 'Motor', targetAmount: 2000000);
    final goal = (await savings.watchGoals().first).single;
    await savings.deposit(goalId: goal.id, amount: 400000, date: date);
    expect(await ledger.availableBalance(), 600000);

    await savings.deleteGoal(goal.id);

    expect(await savings.findGoal(goal.id), isNull);
    expect(await savings.goalBalance(goal.id), 0);
    expect(await savings.totalBalance(), 0);
    expect(await ledger.availableBalance(), 1000000);
  });
}
