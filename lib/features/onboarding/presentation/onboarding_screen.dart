import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/security/app_lock_controller.dart';
import '../../ledger/ledger_providers.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageController = PageController();
  final _nameController = TextEditingController();
  final _balanceController = TextEditingController();
  final _pinController = TextEditingController();
  final _confirmController = TextEditingController();
  var _step = 0;
  var _busy = false;
  String? _error;

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    _balanceController.dispose();
    _pinController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _WelcomePage(onStart: () => _goTo(1)),
                  _buildProfilePage(theme),
                  _buildPinPage(theme),
                  _buildFinishPage(theme),
                ],
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  _error!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _busy ? null : _onPrimaryAction,
                  child: _busy
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(_primaryLabel),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String get _primaryLabel => switch (_step) {
    0 => 'Mulai',
    1 => 'Lanjut',
    2 => 'Buat PIN',
    _ => 'Selesai',
  };

  Widget _buildProfilePage(ThemeData theme) {
    return _StepScaffold(
      title: 'Kenalan dulu',
      subtitle: 'Nama panggilan opsional dan saldo awal dompet utama kamu.',
      children: [
        TextField(
          controller: _nameController,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Nama panggilan (opsional)',
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _balanceController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Saldo awal (Rp)',
            hintText: '0',
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Data disimpan lokal dalam database terenkripsi. Tanpa backup, data hilang jika aplikasi dihapus.',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _buildPinPage(ThemeData theme) {
    return _StepScaffold(
      title: 'Buat PIN',
      subtitle: 'Minimal 6 digit. PIN adalah lapisan akses aplikasi, bukan pengganti enkripsi database.',
      children: [
        TextField(
          controller: _pinController,
          obscureText: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'PIN baru'),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _confirmController,
          obscureText: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Ulangi PIN'),
        ),
      ],
    );
  }

  Widget _buildFinishPage(ThemeData theme) {
    return _StepScaffold(
      title: 'Hampir selesai',
      subtitle: 'Aktifkan biometrik untuk membuka aplikasi lebih cepat. PIN tetap menjadi cadangan.',
      children: [
        const Icon(Icons.fingerprint, size: 72),
        const SizedBox(height: 12),
        Text(
          'Biometrik hanya membuka aplikasi. Data tetap dilindungi oleh enkripsi database.',
          style: theme.textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  void _goTo(int step) {
    setState(() {
      _step = step;
      _error = null;
    });
    _pageController.animateToPage(
      step,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  Future<void> _onPrimaryAction() async {
    if (_step == 0) {
      _goTo(1);
      return;
    }
    if (_step == 1) {
      final balance = int.tryParse(_balanceController.text.trim());
      if (balance == null || balance < 0) {
        setState(() => _error = 'Saldo awal harus angka 0 atau lebih.');
        return;
      }
      _goTo(2);
      return;
    }
    if (_step == 2) {
      if (!RegExp(r'^\d{6,}$').hasMatch(_pinController.text)) {
        setState(() => _error = 'PIN minimal 6 digit angka.');
        return;
      }
      if (_pinController.text != _confirmController.text) {
        setState(() => _error = 'Konfirmasi PIN tidak sama.');
        return;
      }
      _goTo(3);
      return;
    }
    await _finish();
  }

  Future<void> _finish() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final balance = int.parse(_balanceController.text.trim());
      final name = _nameController.text.trim();
      final repository = await ref.read(ledgerRepositoryProvider.future);
      if (!await repository.hasWallet()) {
        await repository.initializeWallet(
          openingBalance: balance,
          name: name.isEmpty ? null : name,
        );
      }
      final lock = ref.read(appLockServiceProvider);
      if (!await lock.isConfigured) {
        await lock.createPin(_pinController.text);
      }
      if (name.isNotEmpty) {
        await ref
            .read(secureStorageProvider)
            .write(key: 'dompetku.profile.name.v1', value: name);
      }
      ref.read(appLockProvider.notifier).unlock();
      // Wallet & PIN were created this session; drop cached pre-onboarding
      // results so AppGate/UnlockGate see them without a restart.
      ref.invalidate(walletExistsProvider);
      ref.invalidate(appLockConfiguredProvider);
      ref.invalidate(onboardingCompletedProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Setup selesai. Aktifkan biometrik dari Pengaturan bila diinginkan.',
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = 'Gagal menyiapkan data: $error');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

class _StepScaffold extends StatelessWidget {
  const _StepScaffold({
    required this.title,
    required this.subtitle,
    required this.children,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(title, style: theme.textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(subtitle, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 24),
        ...children,
      ],
    );
  }
}

class _WelcomePage extends StatelessWidget {
  const _WelcomePage({required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.account_balance_wallet,
            size: 56,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 24),
          Text('DompetKu', style: theme.textTheme.headlineMedium),
          const SizedBox(height: 12),
          Text(
            'Catat pemasukan, pengeluaran, target tabungan, dan anggaran bulanan. Offline-first dan terenkripsi.',
            style: theme.textTheme.bodyLarge,
          ),
        ],
      ),
    );
  }
}
