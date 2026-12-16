import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/encrypted_database.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/money.dart';
import '../savings_providers.dart';

/// Dialog buat/ubah target tabungan. Mengembalikan true bila tersimpan.
Future<bool?> showGoalFormDialog(BuildContext context, {SavingsGoal? goal}) =>
    showDialog<bool>(
      context: context,
      builder: (dialogContext) => GoalFormDialog(goal: goal),
    );

class GoalFormDialog extends ConsumerStatefulWidget {
  const GoalFormDialog({this.goal, super.key});

  final SavingsGoal? goal;

  @override
  ConsumerState<GoalFormDialog> createState() => _GoalFormDialogState();
}

class _GoalFormDialogState extends ConsumerState<GoalFormDialog> {
  final _nameController = TextEditingController();
  final _amountController = TextEditingController();
  String? _date;
  bool _saving = false;

  SavingsGoal? get goal => widget.goal;

  @override
  void initState() {
    super.initState();
    final goal = widget.goal;
    _nameController.text = goal?.name ?? '';
    _amountController.text = goal == null ? '' : goal.targetAmount.toString();
    _date = goal?.targetDate;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date != null ? parseLocalDate(_date!) : DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = localDateString(picked));
  }

  Future<void> _save() async {
    final amount = parseRupiah(_amountController.text);
    final name = _nameController.text.trim();
    if (name.isEmpty || amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama dan nominal target wajib diisi.')),
      );
      return;
    }
    setState(() => _saving = true);
    final repo = await ref.read(savingsRepositoryProvider.future);
    try {
      if (goal == null) {
        await repo.createGoal(
          name: name,
          targetAmount: amount,
          targetDate: _date,
        );
      } else {
        await repo.updateGoal(
          id: goal!.id,
          name: name,
          targetAmount: amount,
          targetDate: _date,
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
    final isEdit = goal != null;
    return AlertDialog(
      title: Text(isEdit ? 'Ubah Target' : 'Target Baru'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Nama target'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _amountController,
            keyboardType: TextInputType.number,
            inputFormatters: const [RupiahInputFormatter()],
            decoration: const InputDecoration(
              labelText: 'Nominal target',
              hintText: 'Rp0',
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _pickDate,
            icon: const Icon(Icons.calendar_today_outlined, size: 18),
            label: Text(
              _date == null ? 'Tanggal target (opsional)' : displayDate(_date!),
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
          onPressed: _saving ? null : _save,
          child: const Text('Simpan'),
        ),
      ],
      actionsOverflowButtonSpacing: 8,
    );
  }
}
