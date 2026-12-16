import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dompetku/core/database/database_key_manager.dart';
import 'package:dompetku/core/database/database_opener.dart';
import 'package:dompetku/core/database/encrypted_database.dart';
import 'package:dompetku/core/utils/date_utils.dart';
import 'package:dompetku/features/home/presentation/home_providers.dart';
import 'package:dompetku/features/ledger/data/ledger_repository.dart';
import 'package:dompetku/features/ledger/ledger_providers.dart';

void main() {
  late Directory dir;
  late AppDatabase db;
  late DriftLedgerRepository repository;
  late ProviderContainer container;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('dompetku_home_summary');
    db = AppDatabase(
      openEncryptedExecutor(
        File('${dir.path}/summary.sqlite'),
        DatabaseKeyManager.generateKeyHex(Random.secure()),
      ),
    );
    repository = DriftLedgerRepository(db);
    await repository.initializeWallet(openingBalance: 1000000);
    container = ProviderContainer(
      overrides: [
        ledgerRepositoryProvider.overrideWith((ref) async => repository),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
    await dir.delete(recursive: true);
  });

  test('summary reflects balance, monthly totals, and recent rows', () async {
    final today = localDateString(DateTime.now());
    await repository.addTransaction(
      type: 'INCOME',
      amount: 500000,
      categoryId: 'cat_income_salary',
      date: today,
      note: 'Gaji',
    );
    await repository.addTransaction(
      type: 'EXPENSE',
      amount: 120000,
      categoryId: 'cat_expense_food',
      date: today,
    );

    final completer = Completer<HomeSummary>();
    final sub = container.listen(homeSummaryProvider, (_, next) {
      if (next.hasValue && !completer.isCompleted) {
        completer.complete(next.requireValue);
      }
    }, fireImmediately: true);
    final summary = await completer.future.timeout(const Duration(seconds: 10));
    sub.close();

    expect(summary.walletName, 'Dompet Utama');
    expect(summary.balance, 1380000);
    expect(summary.incomeThisMonth, 500000);
    expect(summary.expenseThisMonth, 120000);
    expect(summary.recent.length, 2);
    expect(
      summary.recent.map(summary.titleOf),
      containsAll(['Gaji', 'Makanan']),
    );
  });
}
