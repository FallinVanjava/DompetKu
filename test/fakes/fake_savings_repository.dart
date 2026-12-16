import 'package:uuid/uuid.dart';

import 'package:dompetku/core/database/encrypted_database.dart';
import 'package:dompetku/features/savings/data/savings_repository.dart';

/// In-memory savings repo so widget tests never touch the encrypted database.
class FakeSavingsRepository implements SavingsRepository {
  final List<SavingsGoal> _goals = [];
  final List<SavingsTransaction> _transactions = [];

  static const _uuid = Uuid();

  @override
  Stream<List<SavingsGoal>> watchGoals({bool activeOnly = true}) {
    final goals = activeOnly
        ? _goals.where((g) => g.status == 'ACTIVE').toList()
        : List.of(_goals);
    return Stream.value(List.unmodifiable(goals));
  }

  @override
  Stream<List<SavingsTransaction>> watchTransactions(String goalId) {
    final txs = _transactions.where((t) => t.goalId == goalId).toList();
    return Stream.value(List.unmodifiable(txs));
  }

  @override
  Future<SavingsGoal?> findGoal(String id) async {
    for (final goal in _goals) {
      if (goal.id == id) return goal;
    }
    return null;
  }

  @override
  Future<int> goalBalance(String goalId) async {
    var net = 0;
    for (final tx in _transactions.where((t) => t.goalId == goalId)) {
      net += tx.type == 'DEPOSIT' ? tx.amount : -tx.amount;
    }
    return net;
  }

  @override
  Future<int> totalBalance() async {
    var net = 0;
    for (final tx in _transactions) {
      net += tx.type == 'DEPOSIT' ? tx.amount : -tx.amount;
    }
    return net;
  }

  @override
  Future<void> createGoal({
    required String name,
    required int targetAmount,
    String? targetDate,
    String? description,
  }) async {
    final now = DateTime.now().toUtc().toIso8601String();
    _goals.add(
      SavingsGoal(
        id: _uuid.v4(),
        name: name,
        targetAmount: targetAmount,
        targetDate: targetDate,
        description: description,
        status: 'ACTIVE',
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
    final index = _goals.indexWhere((g) => g.id == id);
    if (index < 0) return;
    final old = _goals[index];
    _goals[index] = SavingsGoal(
      id: old.id,
      name: name,
      targetAmount: targetAmount,
      targetDate: targetDate,
      description: description,
      status: old.status,
      createdAtUtc: old.createdAtUtc,
      updatedAtUtc: DateTime.now().toUtc().toIso8601String(),
    );
  }

  @override
  Future<void> archiveGoal(String id) async {
    final index = _goals.indexWhere((g) => g.id == id);
    if (index < 0) return;
    final old = _goals[index];
    _goals[index] = SavingsGoal(
      id: old.id,
      name: old.name,
      targetAmount: old.targetAmount,
      targetDate: old.targetDate,
      description: old.description,
      status: 'ARCHIVED',
      createdAtUtc: old.createdAtUtc,
      updatedAtUtc: DateTime.now().toUtc().toIso8601String(),
    );
  }

  @override
  Future<void> deleteGoal(String id) async {
    _goals.removeWhere((g) => g.id == id);
    _transactions.removeWhere((t) => t.goalId == id);
  }

  @override
  Future<void> deposit({
    required String goalId,
    required int amount,
    required String date,
    String? note,
  }) => _insert(goalId, 'DEPOSIT', amount, date, note);

  @override
  Future<void> withdraw({
    required String goalId,
    required int amount,
    required String date,
    String? note,
  }) => _insert(goalId, 'WITHDRAWAL', amount, date, note);

  Future<void> _insert(
    String goalId,
    String type,
    int amount,
    String date,
    String? note,
  ) async {
    _transactions.add(
      SavingsTransaction(
        id: _uuid.v4(),
        goalId: goalId,
        type: type,
        amount: amount,
        transactionDate: date,
        note: note,
        createdAtUtc: DateTime.now().toUtc().toIso8601String(),
      ),
    );
  }
}
