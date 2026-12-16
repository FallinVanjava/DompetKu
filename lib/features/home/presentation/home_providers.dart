import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/encrypted_database.dart';
import '../../../core/utils/date_utils.dart';
import '../../ledger/ledger_providers.dart';

/// Snapshot data untuk layar Beranda.
class HomeSummary {
  const HomeSummary({
    required this.walletName,
    required this.balance,
    required this.incomeThisMonth,
    required this.expenseThisMonth,
    required this.recent,
    required this.categoryNames,
  });

  final String walletName;
  final int balance;
  final int incomeThisMonth;
  final int expenseThisMonth;
  final List<Transaction> recent;
  final Map<String, String> categoryNames;

  String titleOf(Transaction transaction) {
    final note = transaction.note?.trim();
    if (note != null && note.isNotEmpty) return note;
    return categoryNames[transaction.categoryId] ?? 'Transaksi';
  }
}

/// Total bulan ini dihitung ulang setiap kali ledger berubah.
final homeSummaryProvider = StreamProvider<HomeSummary>((ref) async* {
  final repo = await ref.watch(ledgerRepositoryProvider.future);
  final categories = [
    ...await repo.categories('EXPENSE'),
    ...await repo.categories('INCOME'),
  ];
  final categoryNames = {
    for (final category in categories) category.id: category.name,
  };
  final now = DateTime.now();
  final start = monthStart(now.year, now.month);
  final end = monthEnd(now.year, now.month);
  await for (final transactions in repo.watchTransactions()) {
    final wallet = await repo.requireWallet();
    yield HomeSummary(
      walletName: wallet.name,
      balance: await repo.availableBalance(),
      incomeThisMonth: await repo.sumByType('INCOME', start, end),
      expenseThisMonth: await repo.sumByType('EXPENSE', start, end),
      recent: transactions.take(5).toList(),
      categoryNames: categoryNames,
    );
  }
});

enum SpendingRange { thisWeek, last7 }

class DailySpend {
  const DailySpend({required this.date, required this.amount});

  final DateTime date;
  final int amount;
}

class WeeklySpending {
  const WeeklySpending({required this.days, required this.total});

  final List<DailySpend> days;
  final int total;
}

/// Expense per day for the current week (Mon–Sun) or the last 7 days.
final weeklySpendingProvider =
    StreamProvider.family<WeeklySpending, SpendingRange>((ref, range) async* {
      final repo = await ref.watch(ledgerRepositoryProvider.future);
      await for (final transactions in repo.watchTransactions()) {
        final now = localDateOnly(DateTime.now());
        final dates = switch (range) {
          SpendingRange.thisWeek => [
            for (var i = 0; i < 7; i++)
              now.subtract(Duration(days: now.weekday - 1 - i)),
          ],
          SpendingRange.last7 => [
            for (var i = 6; i >= 0; i--) now.subtract(Duration(days: i)),
          ],
        };
        final totals = {for (final date in dates) localDateString(date): 0};
        for (final tx in transactions) {
          if (tx.type != 'EXPENSE') continue;
          final key = tx.transactionDate;
          if (totals.containsKey(key)) {
            totals[key] = totals[key]! + tx.amount;
          }
        }
        final days = [
          for (final date in dates)
            DailySpend(date: date, amount: totals[localDateString(date)]!),
        ];
        yield WeeklySpending(
          days: days,
          total: days.fold(0, (sum, day) => sum + day.amount),
        );
      }
    });
