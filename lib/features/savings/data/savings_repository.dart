import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/encrypted_database.dart';
import '../../../core/errors/domain_errors.dart';
import '../../ledger/data/ledger_repository.dart';

abstract interface class SavingsRepository {
  Stream<List<SavingsGoal>> watchGoals({bool activeOnly = true});
  Stream<List<SavingsTransaction>> watchTransactions(String goalId);
  Future<SavingsGoal?> findGoal(String id);
  Future<int> goalBalance(String goalId);
  Future<int> totalBalance();
  Future<void> createGoal({
    required String name,
    required int targetAmount,
    String? targetDate,
    String? description,
  });
  Future<void> updateGoal({
    required String id,
    required String name,
    required int targetAmount,
    String? targetDate,
    String? description,
  });
  Future<void> archiveGoal(String id);
  Future<void> deleteGoal(String id);
  Future<void> deposit({
    required String goalId,
    required int amount,
    required String date,
    String? note,
  });
  Future<void> withdraw({
    required String goalId,
    required int amount,
    required String date,
    String? note,
  });
}

class DriftSavingsRepository implements SavingsRepository {
  DriftSavingsRepository(this.db) : _ledger = DriftLedgerRepository(db);

  final AppDatabase db;
  final LedgerRepository _ledger;
  static const _uuid = Uuid();

  @override
  Stream<List<SavingsGoal>> watchGoals({bool activeOnly = true}) {
    final query = db.select(db.savingsGoals)
      ..orderBy([(g) => OrderingTerm.asc(g.createdAtUtc)]);
    if (activeOnly) query.where((g) => g.status.equals('ACTIVE'));
    return query.watch();
  }

  @override
  Stream<List<SavingsTransaction>> watchTransactions(String goalId) =>
      (db.select(db.savingsTransactions)
            ..where((t) => t.goalId.equals(goalId))
            ..orderBy([
              (t) => OrderingTerm.desc(t.transactionDate),
              (t) => OrderingTerm.desc(t.createdAtUtc),
            ]))
          .watch();

  @override
  Future<SavingsGoal?> findGoal(String id) => (db.select(
    db.savingsGoals,
  )..where((g) => g.id.equals(id))).getSingleOrNull();

  @override
  Future<int> goalBalance(String goalId) async {
    final row = await db
        .customSelect(
          '''
      SELECT COALESCE(SUM(CASE WHEN type = 'DEPOSIT' THEN amount ELSE -amount END), 0) AS net
      FROM savings_transactions WHERE goal_id = ?
      ''',
          variables: [Variable.withString(goalId)],
        )
        .getSingle();
    return row.data['net'] as int;
  }

  @override
  Future<int> totalBalance() async {
    final row = await db.customSelect('''
      SELECT COALESCE(SUM(CASE WHEN type = 'DEPOSIT' THEN amount ELSE -amount END), 0) AS net
      FROM savings_transactions
      ''').getSingle();
    return row.data['net'] as int;
  }

  @override
  Future<void> createGoal({
    required String name,
    required int targetAmount,
    String? targetDate,
    String? description,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw const InvalidAmount();
    if (targetAmount <= 0) throw const InvalidAmount();
    final now = DateTime.now().toUtc().toIso8601String();
    await db
        .into(db.savingsGoals)
        .insert(
          SavingsGoalsCompanion.insert(
            id: _uuid.v4(),
            name: trimmed,
            targetAmount: targetAmount,
            targetDate: Value(targetDate),
            description: Value(description?.trim()),
            createdAtUtc: now,
            updatedAtUtc: now,
          ),
        );
  }

  @override
  Future<void> updateGoal({
    required String id,
    required String name,
    required int targetAmount,
    String? targetDate,
    String? description,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty || targetAmount <= 0) throw const InvalidAmount();
    await (db.update(db.savingsGoals)..where((g) => g.id.equals(id))).write(
      SavingsGoalsCompanion(
        name: Value(trimmed),
        targetAmount: Value(targetAmount),
        targetDate: Value(targetDate),
        description: Value(description?.trim()),
        updatedAtUtc: Value(DateTime.now().toUtc().toIso8601String()),
      ),
    );
  }

  @override
  Future<void> archiveGoal(String id) async {
    if (await goalBalance(id) != 0) throw const SavingsGoalHasBalance();
    await (db.update(db.savingsGoals)..where((g) => g.id.equals(id))).write(
      SavingsGoalsCompanion(
        status: const Value('ARCHIVED'),
        updatedAtUtc: Value(DateTime.now().toUtc().toIso8601String()),
      ),
    );
  }

  @override
  Future<void> deleteGoal(String id) async {
    await db.transaction(() async {
      await (db.delete(
        db.savingsTransactions,
      )..where((t) => t.goalId.equals(id))).go();
      await (db.delete(db.savingsGoals)..where((g) => g.id.equals(id))).go();
    });
  }

  @override
  Future<void> deposit({
    required String goalId,
    required int amount,
    required String date,
    String? note,
  }) async {
    if (amount <= 0) throw const InvalidAmount();
    await db.transaction(() async {
      await _requireActiveGoal(goalId);
      if (await _ledger.availableBalance() < amount) {
        throw const InsufficientAvailableBalance();
      }
      await _insert(goalId, 'DEPOSIT', amount, date, note);
    });
  }

  @override
  Future<void> withdraw({
    required String goalId,
    required int amount,
    required String date,
    String? note,
  }) async {
    if (amount <= 0) throw const InvalidAmount();
    await db.transaction(() async {
      await _requireActiveGoal(goalId);
      if (await goalBalance(goalId) < amount) {
        throw const InsufficientSavingsBalance();
      }
      await _insert(goalId, 'WITHDRAWAL', amount, date, note);
    });
  }

  Future<void> _requireActiveGoal(String goalId) async {
    final goal = await findGoal(goalId);
    if (goal == null || goal.status != 'ACTIVE') {
      throw const SavingsGoalUnavailable();
    }
  }

  Future<void> _insert(
    String goalId,
    String type,
    int amount,
    String date,
    String? note,
  ) => db
      .into(db.savingsTransactions)
      .insert(
        SavingsTransactionsCompanion.insert(
          id: _uuid.v4(),
          goalId: goalId,
          type: type,
          amount: amount,
          transactionDate: date,
          note: Value(note?.trim()),
          createdAtUtc: DateTime.now().toUtc().toIso8601String(),
        ),
      );
}
