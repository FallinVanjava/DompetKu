import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/encrypted_database.dart';
import '../../../core/errors/domain_errors.dart';
import '../../../core/utils/date_utils.dart';

abstract interface class LedgerRepository {
  Future<bool> hasWallet();
  Future<Wallet> requireWallet();
  Future<void> initializeWallet({required int openingBalance, String? name});
  Future<int> availableBalance();

  Stream<List<Transaction>> watchTransactions({
    String? type,
    String? categoryId,
  });
  Future<Transaction?> findTransaction(String id);
  Future<void> addTransaction({
    required String type,
    required int amount,
    required String categoryId,
    required String date,
    String? note,
  });
  Future<void> updateTransaction({
    required String id,
    required String type,
    required int amount,
    required String categoryId,
    required String date,
    String? note,
  });
  Future<void> deleteTransaction(String id);

  Future<List<Category>> categories(String kind);
  Future<int> sumByType(String type, String start, String end);
  Future<int> budgetUsed(String categoryId, int year, int month);
  Future<List<CategorySpend>> spendingByCategory(String start, String end);
}

/// Expense total per category, used by the reports screen.
class CategorySpend {
  const CategorySpend({
    required this.categoryId,
    required this.name,
    required this.total,
  });

  final String categoryId;
  final String name;
  final int total;
}

class DriftLedgerRepository implements LedgerRepository {
  DriftLedgerRepository(this.db);

  final AppDatabase db;
  static const _uuid = Uuid();

  @override
  Future<bool> hasWallet() async =>
      await db.select(db.wallets).getSingleOrNull() != null;

  @override
  Future<Wallet> requireWallet() async {
    final wallet = await db.select(db.wallets).getSingleOrNull();
    if (wallet == null) throw const AppException('WalletNotInitialized');
    return wallet;
  }

  @override
  Future<void> initializeWallet({
    required int openingBalance,
    String? name,
  }) async {
    if (openingBalance < 0) throw const InvalidAmount();
    await db.transaction(() async {
      if (await db.select(db.wallets).getSingleOrNull() != null) return;
      final now = utcNow();
      await db
          .into(db.wallets)
          .insert(
            WalletsCompanion.insert(
              id: 'main',
              name: name?.trim().isNotEmpty == true
                  ? name!.trim()
                  : 'Dompet Utama',
              openingBalance: openingBalance,
              createdAtUtc: now,
              updatedAtUtc: now,
            ),
          );
    });
  }

  @override
  Future<int> availableBalance() async {
    final wallet = await db.select(db.wallets).getSingleOrNull();
    if (wallet == null) return 0;
    final transactions = await db
        .customSelect(
          '''
      SELECT COALESCE(SUM(CASE
        WHEN type IN ('INCOME', 'ADJUSTMENT_IN') THEN amount
        WHEN type IN ('EXPENSE', 'ADJUSTMENT_OUT') THEN -amount
        ELSE 0 END), 0) AS net
      FROM "transactions" WHERE wallet_id = ?
      ''',
          variables: [Variable.withString(wallet.id)],
        )
        .getSingle();
    final savings = await db.customSelect('''
      SELECT COALESCE(SUM(CASE WHEN type = 'DEPOSIT' THEN -amount ELSE amount END), 0) AS net
      FROM savings_transactions
      ''').getSingle();
    return wallet.openingBalance +
        (transactions.data['net'] as int) +
        (savings.data['net'] as int);
  }

  @override
  Stream<List<Transaction>> watchTransactions({
    String? type,
    String? categoryId,
  }) {
    final query = db.select(db.transactions)
      ..orderBy([
        (t) => OrderingTerm.desc(t.transactionDate),
        (t) => OrderingTerm.desc(t.createdAtUtc),
      ]);
    if (type != null) query.where((t) => t.type.equals(type));
    if (categoryId != null) {
      query.where((t) => t.categoryId.equals(categoryId));
    }
    return query.watch();
  }

  @override
  Future<Transaction?> findTransaction(String id) => (db.select(
    db.transactions,
  )..where((t) => t.id.equals(id))).getSingleOrNull();

  @override
  Future<void> addTransaction({
    required String type,
    required int amount,
    required String categoryId,
    required String date,
    String? note,
  }) async {
    if (amount <= 0) throw const InvalidAmount();
    await db.transaction(() async {
      final wallet = await requireWallet();
      final category = await _activeCategory(categoryId, type);
      if (type == 'EXPENSE' && await availableBalance() - amount < 0) {
        throw const InsufficientAvailableBalance();
      }
      final now = utcNow();
      await db
          .into(db.transactions)
          .insert(
            TransactionsCompanion.insert(
              id: _uuid.v4(),
              walletId: wallet.id,
              categoryId: Value(category.id),
              type: type,
              amount: amount,
              transactionDate: date,
              note: Value(_note(note)),
              createdAtUtc: now,
              updatedAtUtc: now,
            ),
          );
    });
  }

  @override
  Future<void> updateTransaction({
    required String id,
    required String type,
    required int amount,
    required String categoryId,
    required String date,
    String? note,
  }) async {
    if (amount <= 0) throw const InvalidAmount();
    await db.transaction(() async {
      final old = await findTransaction(id);
      if (old == null) throw const AppException('TransactionNotFound');
      final category = await _activeCategory(categoryId, type);
      final current = await availableBalance();
      final withoutOld =
          current + (old.type == 'EXPENSE' ? old.amount : -old.amount);
      if (type == 'EXPENSE' && withoutOld - amount < 0) {
        throw const InsufficientAvailableBalance();
      }
      await (db.update(db.transactions)..where((t) => t.id.equals(id))).write(
        TransactionsCompanion(
          categoryId: Value(category.id),
          type: Value(type),
          amount: Value(amount),
          transactionDate: Value(date),
          note: Value(_note(note)),
          updatedAtUtc: Value(utcNow()),
        ),
      );
    });
  }

  @override
  Future<void> deleteTransaction(String id) async {
    await db.transaction(() async {
      final old = await findTransaction(id);
      if (old == null) throw const AppException('TransactionNotFound');
      // Deleting an income entry lowers the balance; never let it go negative.
      if (old.type == 'INCOME' && await availableBalance() - old.amount < 0) {
        throw const InsufficientAvailableBalance();
      }
      await (db.delete(db.transactions)..where((t) => t.id.equals(id))).go();
    });
  }

  @override
  Future<List<Category>> categories(String kind) =>
      (db.select(db.categories)
            ..where((c) => c.kind.equals(kind) & c.isArchived.equals(false))
            ..orderBy([(c) => OrderingTerm.asc(c.sortOrder)]))
          .get();

  @override
  Future<int> budgetUsed(String categoryId, int year, int month) async {
    if (month < 1 || month > 12) throw RangeError.range(month, 1, 12, 'month');
    final start =
        '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-01';
    final nextMonth = month == 12
        ? DateTime(year + 1, 1)
        : DateTime(year, month + 1);
    final endExclusive =
        '${nextMonth.year.toString().padLeft(4, '0')}-${nextMonth.month.toString().padLeft(2, '0')}-01';
    final row = await db
        .customSelect(
          '''SELECT COALESCE(SUM(amount), 0) AS total FROM "transactions"
         WHERE type = 'EXPENSE' AND category_id = ?
         AND transaction_date >= ? AND transaction_date < ?''',
          variables: [
            Variable.withString(categoryId),
            Variable.withString(start),
            Variable.withString(endExclusive),
          ],
        )
        .getSingle();
    return row.data['total'] as int;
  }

  @override
  Future<int> sumByType(String type, String start, String end) async {
    final row = await db
        .customSelect(
          '''
      SELECT COALESCE(SUM(amount), 0) AS total FROM "transactions"
      WHERE type = ? AND transaction_date BETWEEN ? AND ?
      ''',
          variables: [
            Variable.withString(type),
            Variable.withString(start),
            Variable.withString(end),
          ],
        )
        .getSingle();
    return row.data['total'] as int;
  }

  @override
  Future<List<CategorySpend>> spendingByCategory(
    String start,
    String end,
  ) async {
    final rows = await db
        .customSelect(
          '''
      SELECT c.id AS category_id, c.name AS name, COALESCE(SUM(t.amount), 0) AS total
      FROM "transactions" t
      JOIN "categories" c ON t.category_id = c.id
      WHERE t.type = 'EXPENSE' AND t.transaction_date BETWEEN ? AND ?
      GROUP BY c.id, c.name
      ORDER BY total DESC
      ''',
          variables: [Variable.withString(start), Variable.withString(end)],
        )
        .get();
    return [
      for (final row in rows)
        CategorySpend(
          categoryId: row.data['category_id'] as String,
          name: row.data['name'] as String,
          total: (row.data['total'] as int?) ?? 0,
        ),
    ];
  }

  Future<Category> _activeCategory(String id, String type) async {
    final category =
        await (db.select(db.categories)
              ..where((c) => c.id.equals(id) & c.isArchived.equals(false)))
            .getSingleOrNull();
    if (category == null || category.kind != type) {
      throw const InvalidCategory();
    }
    return category;
  }

  String? _note(String? note) {
    final trimmed = note?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}
