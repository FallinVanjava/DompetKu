import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/security/app_lock_controller.dart';
import '../../../core/theme/theme_mode_controller.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final biometric = ref.watch(biometricEnabledProvider);
    final autoLock = ref.watch(autoLockEnabledProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('Tampilan', style: theme.textTheme.titleMedium),
          const SizedBox(height: 12),
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(
                value: ThemeMode.system,
                label: Text('Sistem'),
                icon: Icon(Icons.brightness_auto_outlined),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                label: Text('Terang'),
                icon: Icon(Icons.light_mode_outlined),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                label: Text('Gelap'),
                icon: Icon(Icons.dark_mode_outlined),
              ),
            ],
            selected: {themeMode},
            onSelectionChanged: (selection) => ref
                .read(themeModeProvider.notifier)
                .setThemeMode(selection.first),
          ),
          const SizedBox(height: 28),
          Text('Keamanan', style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Buka dengan sidik jari'),
            subtitle: const Text('Gunakan biometrik untuk membuka DompetKu.'),
            value: biometric.value ?? false,
            onChanged: biometric.hasValue
                ? (value) => _toggleBiometric(context, ref, value)
                : null,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Kunci otomatis'),
            subtitle: const Text(
              'Minta PIN lagi setelah aplikasi ditutup atau ditinggalkan.',
            ),
            value: autoLock.value ?? false,
            onChanged: autoLock.hasValue
                ? (value) => _toggleAutoLock(ref, value)
                : null,
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Ubah PIN'),
            subtitle: const Text('Ganti PIN 6 digit untuk membuka aplikasi.'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showDialog<void>(
              context: context,
              builder: (_) => const _ChangePinDialog(),
            ),
          ),
          const SizedBox(height: 28),
          Text('Data', style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          const ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('Backup & Restore'),
            subtitle: Text(
              'Backup terenkripsi ke Google Drive belum tersedia.',
            ),
            trailing: Icon(Icons.chevron_right),
          ),
          const SizedBox(height: 28),
          Text('Tentang', style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          const ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('DompetKu'),
            subtitle: Text('Versi 1.0.0 • Pencatatan keuangan pribadi'),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Di luar aplikasi'),
            subtitle: const Text(
              'Data tersimpan lokal dan terenkripsi. Tidak ada sinkronisasi.',
            ),
            trailing: const Icon(Icons.lock_outline),
            onTap: null,
          ),
        ],
      ),
    );
  }

  Future<void> _toggleAutoLock(WidgetRef ref, bool value) async {
    await ref.read(appLockServiceProvider).setAutoLockEnabled(value);
    ref.invalidate(autoLockEnabledProvider);
  }

  Future<void> _toggleBiometric(
    BuildContext context,
    WidgetRef ref,
    bool value,
  ) async {
    final service = ref.read(appLockServiceProvider);
    if (!value) {
      await service.disableBiometric();
      ref.invalidate(biometricEnabledProvider);
      return;
    }
    if (!await service.isBiometricAvailable) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Perangkat belum mendukung biometrik. Atur sidik jari di '
              'pengaturan HP terlebih dahulu.',
            ),
          ),
        );
      }
      return;
    }
    final ok = await service.enableBiometric();
    ref.invalidate(biometricEnabledProvider);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Biometrik gagal diaktifkan.')),
      );
    }
  }
}

class _ChangePinDialog extends ConsumerStatefulWidget {
  const _ChangePinDialog();

  @override
  ConsumerState<_ChangePinDialog> createState() => _ChangePinDialogState();
}

class _ChangePinDialogState extends ConsumerState<_ChangePinDialog> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final service = ref.read(appLockServiceProvider);
    final next = _next.text;
    if (!RegExp(r'^\d{6,}$').hasMatch(next)) {
      setState(() => _error = 'PIN baru minimal 6 digit angka.');
      return;
    }
    if (next != _confirm.text) {
      setState(() => _error = 'Konfirmasi PIN tidak sama.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final ok = await service.verifyPin(_current.text);
    if (!ok) {
      setState(() {
        _busy = false;
        _error = 'PIN lama salah.';
      });
      return;
    }
    await service.createPin(next);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Ubah PIN'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _current,
          obscureText: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'PIN lama'),
        ),
        TextField(
          controller: _next,
          obscureText: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'PIN baru'),
        ),
        TextField(
          controller: _confirm,
          obscureText: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Ulangi PIN baru'),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: _busy ? null : () => Navigator.of(context).pop(),
        child: const Text('Batal'),
      ),
      FilledButton(
        onPressed: _busy ? null : _submit,
        child: const Text('Simpan'),
      ),
    ],
  );
}


