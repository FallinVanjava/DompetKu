import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/encrypted_database.dart';
import '../../../core/errors/domain_errors.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/empty_state.dart';
import '../../home/presentation/home_providers.dart';
import '../../ledger/ledger_providers.dart';
import 'transactions_providers.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  final _searchController = TextEditingController();
  String _filter = 'all'; // all | income | expense

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final transactions = ref.watch(transactionsProvider);
    final categoryNames = ref.watch(categoryNamesProvider);
    final theme = Theme.of(context);

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        tooltip: 'Catat transaksi',
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        onPressed: () => context.push('/transactions/new?type=EXPENSE'),
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        bottom: false,
        child: transactions.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) =>
              _ErrorPanel(onRetry: () => ref.invalidate(transactionsProvider)),
          data: (all) {
            final names = categoryNames.value ?? const <String, String>{};
            final filtered = all.where((tx) {
              final matchesType =
                  _filter == 'all' ||
                  (_filter == 'income' && tx.type == 'INCOME') ||
                  (_filter == 'expense' && tx.type == 'EXPENSE');
              final query = _searchController.text.trim().toLowerCase();
              final categoryName = names[tx.categoryId ?? ''] ?? '';
              final matchesQuery =
                  query.isEmpty ||
                  (tx.note?.toLowerCase().contains(query) ?? false) ||
                  categoryName.toLowerCase().contains(query);
              return matchesType && matchesQuery;
            }).toList();

            return RefreshIndicator(
              onRefresh: () => ref.refresh(transactionsProvider.future),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
                children: [
                  Text(
                    'Transaksi',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontSize: 24,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Cari catatan atau kategori',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      _FilterChip(
                        label: 'Semua',
                        selected: _filter == 'all',
                        onTap: () => setState(() => _filter = 'all'),
                      ),
                      _FilterChip(
                        label: 'Pemasukan',
                        selected: _filter == 'income',
                        onTap: () => setState(() => _filter = 'income'),
                      ),
                      _FilterChip(
                        label: 'Pengeluaran',
                        selected: _filter == 'expense',
                        onTap: () => setState(() => _filter = 'expense'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (filtered.isEmpty)
                    Card(
                      child: EmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: 'Belum ada transaksi',
                        message:
                            'Transaksi yang kamu catat akan muncul di sini.',
                      ),
                    )
                  else
                    ..._buildGrouped(filtered, names, theme),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  List<Widget> _buildGrouped(
    List<Transaction> transactions,
    Map<String, String> names,
    ThemeData theme,
  ) {
    final widgets = <Widget>[];
    String? lastDate;
    for (final tx in transactions) {
      if (tx.transactionDate != lastDate) {
        lastDate = tx.transactionDate;
        widgets.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
            child: Text(
              displayDate(tx.transactionDate),
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
      }
      widgets.add(
        _TransactionTile(
          tx: tx,
          categoryName: names[tx.categoryId ?? ''] ?? 'Kategori',
        ),
      );
    }
    return widgets;
  }
}

class _TransactionTile extends ConsumerWidget {
  const _TransactionTile({required this.tx, required this.categoryName});

  final Transaction tx;
  final String categoryName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isExpense = tx.type == 'EXPENSE';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onLongPress: () => _confirmDelete(context, ref),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isExpense
                        ? AppColors.dangerTintFor(context)
                        : AppColors.savingsTintFor(context),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    isExpense
                        ? Icons.arrow_upward_rounded
                        : Icons.arrow_downward_rounded,
                    size: 18,
                    color: isExpense
                        ? AppColors.danger
                        : AppColors.savingsOn(context),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tx.note?.isNotEmpty == true ? tx.note! : categoryName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(categoryName, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatSignedRupiah(isExpense ? -tx.amount : tx.amount),
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: isExpense
                            ? AppColors.danger
                            : AppColors.savingsOn(context),
                      ),
                    ),
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => _confirmDelete(context, ref),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          Icons.delete_outline,
                          size: 18,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus transaksi?'),
        content: Text(
          '${tx.note?.isNotEmpty == true ? tx.note : categoryName} '
          '${formatRupiah(tx.amount)} akan dihapus.',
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
    try {
      await ref
          .read(ledgerRepositoryProvider.future)
          .then((repo) => repo.deleteTransaction(tx.id));
      ref.invalidate(transactionsProvider);
      ref.invalidate(homeSummaryProvider);
    } on InsufficientAvailableBalance {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Pemasukan tidak bisa dihapus: saldo tersedia akan negatif.',
            ),
          ),
        );
      }
    } on Exception catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ChoiceChip(
    label: Text(label),
    selected: selected,
    onSelected: (_) => onTap(),
  );
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Data tidak bisa dimuat.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 12),
        FilledButton(onPressed: onRetry, child: const Text('Coba lagi')),
      ],
    ),
  );
}
