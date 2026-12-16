import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/encrypted_database.dart';
import '../ledger/ledger_providers.dart';
import 'data/savings_repository.dart';

final savingsRepositoryProvider = FutureProvider<SavingsRepository>((
  ref,
) async {
  final db = await ref.watch(databaseProvider.future);
  return DriftSavingsRepository(db);
});

class SavingsGoalView {
  const SavingsGoalView({required this.goal, required this.saved});

  final SavingsGoal goal;
  final int saved;

  double get progress =>
      goal.targetAmount <= 0 ? 0 : (saved / goal.targetAmount).clamp(0.0, 1.0);

  int get percent => (progress * 100).round();

  int get remaining => (goal.targetAmount - saved).clamp(0, goal.targetAmount);
}

class SavingsOverview {
  const SavingsOverview({required this.goals, required this.total});

  final List<SavingsGoalView> goals;
  final int total;
}

/// Semua target aktif beserta saldo masing-masing.
final savingsOverviewProvider = StreamProvider<SavingsOverview>((ref) async* {
  final repo = await ref.watch(savingsRepositoryProvider.future);
  await for (final goals in repo.watchGoals()) {
    final views = [
      for (final goal in goals)
        SavingsGoalView(goal: goal, saved: await repo.goalBalance(goal.id)),
    ];
    yield SavingsOverview(
      goals: views,
      total: views.fold(0, (sum, view) => sum + view.saved),
    );
  }
});

/// Satu target, dihitung ulang setiap ada setoran/penarikan.
final savingsGoalProvider = StreamProvider.family<SavingsGoalView?, String>((
  ref,
  goalId,
) async* {
  final repo = await ref.watch(savingsRepositoryProvider.future);
  await for (final _ in repo.watchTransactions(goalId)) {
    final goal = await repo.findGoal(goalId);
    if (goal == null) {
      yield null;
      continue;
    }
    yield SavingsGoalView(goal: goal, saved: await repo.goalBalance(goalId));
  }
});

final savingsTransactionsProvider =
    StreamProvider.family<List<SavingsTransaction>, String>((
      ref,
      goalId,
    ) async* {
      final repo = await ref.watch(savingsRepositoryProvider.future);
      yield* repo.watchTransactions(goalId);
    });
