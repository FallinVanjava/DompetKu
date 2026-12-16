import 'package:dompetku/core/database/encrypted_database.dart';
import 'package:dompetku/core/errors/domain_errors.dart';
import 'package:dompetku/features/ledger/data/ledger_repository.dart';

/// In-memory stand-in so widget tests never touch the encrypted SQLite file.
class FakeLedgerRepository implements LedgerRepository {
  final List<Transaction> transactions = [];

  final List<Category> _expense = [
    _category('cat_expense_food', 'Makanan', 'EXPENSE', 0),
    _category('cat_expense_transport', 'Transportasi', 'EXPENSE', 1),
  ];
  final List<Category> _income = [
    _category('cat_income_salary', 'Gaji', 'INCOME', 0),
  ];

  static Category _category(String id, String name, String kind, int order) =>
      Category(
        id: id,
        name: name,
        kind: kind,
        iconKey: id,
        isDefault: true,
        isArchived: false,
        sortOrder: order,
        createdAtUtc: '',
        updatedAtUtc: '',
      );

  @override
  Future<bool> hasWallet() async => true;

  @override
  Future<Wallet> requireWallet() async => Wallet(
    id: 'main',
    name: 'Dompet Utama',
    openingBalance: 0,
    currencyCode: 'IDR',
    createdAtUtc: '',
    updatedAtUtc: '',
  );

  @override
  Future<void> initializeWallet({
    required int openingBalance,
    String? name,
  }) async {}

  @override
  Future<int> availableBalance() async => 0;

  @override
  Stream<List<Transaction>> watchTransactions({
    String? type,
    String? categoryId,
  }) => Stream.value(List.unmodifiable(transactions));

  @override
  Future<Transaction?> findTransaction(String id) async => null;

  @override
  Future<void> addTransaction({
    required String type,
    required int amount,
    required String categoryId,
    required String date,
    String? note,
  }) async {
    if (amount <= 0) throw const InvalidAmount();
    transactions.add(
      Transaction(
        id: 'tx-${transactions.length}',
        walletId: 'main',
        categoryId: categoryId,
        type: type,
        amount: amount,
        transactionDate: date,
        note: note,
        createdAtUtc: '',
        updatedAtUtc: '',
      ),
    );
  }

  @override
  Future<void> updateTransaction({
    required String id,
    required String type,
    required int amount,
    required String categoryId,
    required String date,
    String? note,
  }) async {}

  @override
  Future<void> deleteTransaction(String id) async {}

  @override
  Future<List<Category>> categories(String kind) async =>
      kind == 'INCOME' ? _income : _expense;

  @override
  Future<int> sumByType(String type, String start, String end) async => 0;

  @override
  Future<int> budgetUsed(String categoryId, int year, int month) async => 0;

  @override
  Future<List<CategorySpend>> spendingByCategory(
    String start,
    String end,
  ) async {
    final totals = <String, int>{};
    for (final tx in transactions) {
      if (tx.type != 'EXPENSE') continue;
      if (tx.transactionDate.compareTo(start) < 0) continue;
      if (tx.transactionDate.compareTo(end) > 0) continue;
      totals.update(
        tx.categoryId!,
        (value) => value + tx.amount,
        ifAbsent: () => tx.amount,
      );
    }
    return [
      for (final entry in totals.entries)
        CategorySpend(
          categoryId: entry.key,
          name: _expense
              .firstWhere(
                (c) => c.id == entry.key,
                orElse: () => _expense.first,
              )
              .name,
          total: entry.value,
        ),
    ]..sort((a, b) => b.total.compareTo(a.total));
  }
}
