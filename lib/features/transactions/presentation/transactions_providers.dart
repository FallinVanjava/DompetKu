import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/encrypted_database.dart';
import '../../ledger/data/ledger_repository.dart';
import '../../ledger/ledger_providers.dart';

/// All transactions from the ledger, newest first.
final transactionsProvider = StreamProvider<List<Transaction>>((ref) async* {
  final repo = await ref.watch(ledgerRepositoryProvider.future);
  yield* repo.watchTransactions();
});

/// Category id -> name for both income and expense.
final categoryNamesProvider = FutureProvider<Map<String, String>>((ref) async {
  final repo = await ref.watch(ledgerRepositoryProvider.future);
  final names = <String, String>{};
  for (final kind in ['EXPENSE', 'INCOME']) {
    for (final category in await repo.categories(kind)) {
      names[category.id] = category.name;
    }
  }
  return names;
});

String monthStart(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-01';

String monthEnd(DateTime date) {
  final lastDay = DateTime(date.year, date.month + 1, 0);
  return '${lastDay.year.toString().padLeft(4, '0')}-${lastDay.month.toString().padLeft(2, '0')}-${lastDay.day.toString().padLeft(2, '0')}';
}

class ReportSummary {
  const ReportSummary({
    required this.income,
    required this.expense,
    required this.spending,
  });

  final int income;
  final int expense;
  final List<CategorySpend> spending;

  int get net => income - expense;
}

/// Monthly report that refreshes whenever a transaction changes.
final reportSummaryProvider =
    StreamProvider.family<ReportSummary, ({int year, int month})>((
      ref,
      period,
    ) async* {
      final repo = await ref.watch(ledgerRepositoryProvider.future);
      final start = monthStart(DateTime(period.year, period.month));
      final end = monthEnd(DateTime(period.year, period.month));
      await for (final _ in repo.watchTransactions()) {
        yield ReportSummary(
          income: await repo.sumByType('INCOME', start, end),
          expense: await repo.sumByType('EXPENSE', start, end),
          spending: await repo.spendingByCategory(start, end),
        );
      }
    });
