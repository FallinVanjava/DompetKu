import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/encrypted_database.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/money.dart';
import '../../ledger/ledger_providers.dart';
import '../savings_providers.dart';

class SavingsDetailScreen extends ConsumerWidget {
  const SavingsDetailScreen({required this.goalId, super.key});

  final String goalId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goal = ref.watch(savingsGoalProvider(goalId));
    final available = ref.watch(availableBalanceProvider).value ?? 0;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Tabungan'),
        actions: [
          IconButton(
            tooltip: 'Hapus target',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _confirmDelete(context, ref, goal.value),
          ),
        ],
      ),
      body: goal.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Text(
            'Target tidak bisa dimuat.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
        data: (view) => view == null
            ? const Center(child: Text('Target tidak ditemukan.'))
            : _DetailBody(goalId: goalId, view: view, available: available),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    SavingsGoalView? view,
  ) async {
    if (view == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus target tabungan?'),
        content: Text(
          view.saved > 0
              ? 'Target "${view.goal.name}" dan riwayatnya akan dihapus. '
                    'Saldo ${formatRupiah(view.saved)} kembali ke saldo '
                    'tersedia.'
              : 'Target "${view.goal.name}" akan dihapus permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref
        .read(savingsRepositoryProvider.future)
        .then((repo) => repo.deleteGoal(view.goal.id));
    ref.invalidate(savingsOverviewProvider);
    ref.invalidate(availableBalanceProvider);
    if (context.mounted) context.pop();
  }
}

class _DetailBody extends ConsumerStatefulWidget {
  const _DetailBody({
    required this.goalId,
    required this.view,
    required this.available,
  });

  final String goalId;
  final SavingsGoalView view;
  final int available;

  @override
  ConsumerState<_DetailBody> createState() => _DetailBodyState();
}

class _DetailBodyState extends ConsumerState<_DetailBody> {
  bool _busy = false;

  SavingsGoalView get view => widget.view;

  Future<void> _move({required bool deposit}) async {
    setState(() => _busy = true);
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => _AmountDialog(
        deposit: deposit,
        view: view,
        available: widget.available,
      ),
    );
    if (mounted) setState(() => _busy = false);
    if (ok != true) return;
    ref.invalidate(savingsGoalProvider(widget.goalId));
    ref.invalidate(savingsTransactionsProvider(widget.goalId));
    ref.invalidate(savingsOverviewProvider);
    ref.invalidate(availableBalanceProvider);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final history = ref.watch(savingsTransactionsProvider(widget.goalId));
    final date = view.goal.targetDate;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.savingsTintFor(context),
            border: Border.all(
              color: AppColors.savings.withValues(alpha: 0.25),
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      view.goal.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    '${view.percent}%',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: AppColors.savingsOn(context),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: view.progress,
                  minHeight: 10,
                  backgroundColor: AppColors.savingsTintFor(context),
                  color: AppColors.savings,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '${formatRupiah(view.saved)} dari '
                '${formatRupiah(view.goal.targetAmount)}',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (date != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    'Target tanggal ${displayDate(date)}',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              if (view.goal.description?.isNotEmpty == true)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(view.goal.description!),
                ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _busy ? null : () => _move(deposit: true),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Setor'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : () => _move(deposit: false),
                      icon: const Icon(Icons.remove, size: 18),
                      label: const Text('Tarik'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Riwayat',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        history.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, _) => const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text('Riwayat tidak bisa dimuat.'),
          ),
          data: (rows) => rows.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    'Belum ada setoran atau penarikan.',
                    style: theme.textTheme.bodyMedium,
                  ),
                )
              : Column(
                  children: [for (final row in rows) _HistoryTile(row: row)],
                ),
        ),
      ],
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.row});

  final SavingsTransaction row;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDeposit = row.type == 'DEPOSIT';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isDeposit
                  ? AppColors.savingsTintFor(context)
                  : theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              isDeposit ? Icons.arrow_downward : Icons.arrow_upward,
              size: 18,
              color: isDeposit
                  ? AppColors.savingsOn(context)
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isDeposit ? 'Setoran' : 'Penarikan',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  displayDate(row.transactionDate),
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Text(
            formatSignedRupiah(isDeposit ? row.amount : -row.amount),
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _AmountDialog extends ConsumerStatefulWidget {
  const _AmountDialog({
    required this.deposit,
    required this.view,
    required this.available,
  });

  final bool deposit;
  final SavingsGoalView view;
  final int available;

  @override
  ConsumerState<_AmountDialog> createState() => _AmountDialogState();
}

class _AmountDialogState extends ConsumerState<_AmountDialog> {
  final _controller = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final amount = parseRupiah(_controller.text);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nominal harus lebih dari 0.')),
      );
      return;
    }
    setState(() => _saving = true);
    final repo = await ref.read(savingsRepositoryProvider.future);
    final date = localDateString(DateTime.now());
    try {
      if (widget.deposit) {
        await repo.deposit(
          goalId: widget.view.goal.id,
          amount: amount,
          date: date,
        );
      } else {
        await repo.withdraw(
          goalId: widget.view.goal.id,
          amount: amount,
          date: date,
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } on Exception catch (error) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final helper = widget.deposit
        ? 'Saldo tersedia: ${formatRupiah(widget.available)}'
        : 'Saldo target: ${formatRupiah(widget.view.saved)}';
    return AlertDialog(
      title: Text(widget.deposit ? 'Setor Tabungan' : 'Tarik Tabungan'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: const [RupiahInputFormatter()],
            decoration: InputDecoration(
              labelText: 'Nominal',
              hintText: 'Rp0',
              helperText: helper,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: Text(widget.deposit ? 'Setor' : 'Tarik'),
        ),
      ],
    );
  }
}
