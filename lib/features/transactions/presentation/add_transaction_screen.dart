import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/encrypted_database.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/money.dart';
import '../../ledger/ledger_providers.dart';

/// Layar tambah transaksi, mengikuti desain FigCraft "06 · Tambah Transaksi".
class AddTransactionScreen extends ConsumerStatefulWidget {
  const AddTransactionScreen({required this.initialType, super.key});

  final String initialType;

  @override
  ConsumerState<AddTransactionScreen> createState() =>
      _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> {
  late String _type = widget.initialType;
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  String? _categoryId;
  DateTime _date = DateTime.now();
  late Future<List<Category>> _categories = _loadCategories();

  Future<List<Category>> _loadCategories() async {
    final repo = await ref.read(ledgerRepositoryProvider.future);
    return repo.categories(_type);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _changeType(String type) {
    if (type == _type) return;
    setState(() {
      _type = type;
      _categoryId = null;
      _categories = _loadCategories();
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    final amount = parseRupiah(_amountController.text);
    if (amount == null || amount <= 0) {
      return _toast('Nominal harus lebih dari 0.');
    }
    if (_categoryId == null) return _toast('Pilih kategori dulu.');
    final repo = await ref.read(ledgerRepositoryProvider.future);
    try {
      await repo.addTransaction(
        type: _type,
        amount: amount,
        categoryId: _categoryId!,
        date: localDateString(_date),
        note: _noteController.text,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on Exception catch (error) {
      _toast(error.toString());
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isExpense = _type == 'EXPENSE';
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          tooltip: 'Batal',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.close),
        ),
        title: const Text('Tambah Transaksi'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'EXPENSE', label: Text('− Pengeluaran')),
              ButtonSegment(value: 'INCOME', label: Text('+ Pemasukan')),
            ],
            selected: {_type},
            onSelectionChanged: (selection) => _changeType(selection.first),
            style: SegmentedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              shape: const StadiumBorder(),
            ),
          ),
          const SizedBox(height: 28),
          Text(
            'NOMINAL TRANSAKSI',
            textAlign: TextAlign.center,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              letterSpacing: 1,
              fontWeight: FontWeight.w600,
            ),
          ),
          TextField(
            controller: _amountController,
            autofocus: true,
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            inputFormatters: const [RupiahInputFormatter()],
            style: theme.textTheme.headlineMedium?.copyWith(
              fontSize: 34,
              fontWeight: FontWeight.w600,
            ),
            decoration: const InputDecoration(
              hintText: 'Rp0',
              border: InputBorder.none,
              filled: false,
            ),
          ),
          const SizedBox(height: 20),
          Text('Pilih Kategori', style: theme.textTheme.titleSmall),
          const SizedBox(height: 12),
          FutureBuilder<List<Category>>(
            future: _categories,
            builder: (context, snapshot) {
              final categories = snapshot.data ?? const <Category>[];
              if (snapshot.connectionState != ConnectionState.done) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: LinearProgressIndicator(),
                );
              }
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final category in categories)
                    ChoiceChip(
                      label: Text(category.name),
                      selected: _categoryId == category.id,
                      onSelected: (_) =>
                          setState(() => _categoryId = category.id),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today_outlined, size: 18),
                  label: Text(displayDate(localDateString(_date))),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _noteController,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              hintText: 'Tambah catatan (opsional)',
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _save,
            child: Text(isExpense ? 'Simpan Pengeluaran' : 'Simpan Pemasukan'),
          ),
        ],
      ),
    );
  }
}
