import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import 'app_lock_controller.dart';

const _pinLength = 6;
// Legacy PINs may be longer than 6; allow up to 12 digits for them.
const _maxPinLength = 12;

class UnlockGate extends ConsumerStatefulWidget {
  const UnlockGate({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<UnlockGate> createState() => _UnlockGateState();
}

class _UnlockGateState extends ConsumerState<UnlockGate>
    with WidgetsBindingObserver {
  final _digits = <String>[];
  String? _error;
  bool _busy = false;
  late final Future<bool> _biometricReady;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _biometricReady = () async {
      final service = ref.read(appLockServiceProvider);
      return await service.isBiometricEnabled &&
          await service.isBiometricAvailable;
    }();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Optional privacy lock; off by default so reopening does not ask for PIN.
    if (state == AppLifecycleState.paused) {
      ref.read(appLockServiceProvider).isAutoLockEnabled.then((enabled) {
        if (enabled) ref.read(appLockProvider.notifier).lock();
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final configured = ref.watch(appLockConfiguredProvider);
    if (configured.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (configured.hasError) {
      // Fail-closed: config tidak terbaca → jangan buka aplikasi.
      final theme = Theme.of(context);
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.lock_outlined,
                    size: 56,
                    color: theme.colorScheme.error,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'DompetKu terkunci',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Pengaturan keamanan tidak dapat dibaca. Coba lagi.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: () => ref.invalidate(appLockConfiguredProvider),
                    child: const Text('Coba Lagi'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    if (!(configured.value ?? false)) {
      // Belum dikonfigurasi (belum ada wallet + PIN); tampilkan onboarding/gate.
      return widget.child;
    }
    // Sudah terkonfigurasi → cek kunci saat ini.
    if (!ref.watch(appLockProvider)) return widget.child;

    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 16),
                  const _Logo(),
                  const SizedBox(height: 16),
                  Text(
                    'DompetKu',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Masukkan PIN untuk membuka',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 28),
                  _PinDots(filled: _digits.length),
                  SizedBox(
                    height: 28,
                    child: Center(
                      child: _error == null
                          ? null
                          : Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.error,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _Keypad(
                    onDigit: _tapDigit,
                    onBackspace: _tapBackspace,
                    onBiometric: () => _unlockBiometric(),
                    biometricReady: _biometricReady,
                    busy: _busy,
                  ),
                  const SizedBox(height: 24),
                  TextButton(
                    onPressed: _showForgotPin,
                    child: const Text('Lupa PIN?'),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Data Anda terenkripsi dan hanya tersimpan di perangkat ini.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _tapDigit(String digit) {
    if (_busy || _digits.length >= _maxPinLength) return;
    setState(() {
      _digits.add(digit);
      _error = null;
    });
    // Submit at 6 digits; longer legacy PINs keep verifying as digits grow.
    if (_digits.length >= _pinLength) _submitPin();
  }

  void _tapBackspace() {
    if (_busy || _digits.isEmpty) return;
    setState(() {
      _digits.removeLast();
      _error = null;
    });
  }

  Future<void> _submitPin() async {
    setState(() => _busy = true);
    try {
      await ref.read(appLockProvider.notifier).unlockWithPin(_digits.join());
      if (!mounted) return;
      final locked = ref.read(appLockProvider);
      setState(() {
        _busy = false;
        _error = locked ? 'PIN salah atau akses sementara dikunci.' : null;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'PIN tidak dapat diverifikasi.';
        });
      }
    }
  }

  Future<void> _unlockBiometric() async {
    await ref.read(appLockProvider.notifier).unlockWithBiometric();
    if (mounted && ref.read(appLockProvider)) {
      setState(() => _error = 'Autentikasi biometrik gagal.');
    }
  }

  Future<void> _showForgotPin() => showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Lupa PIN?'),
      content: const Text(
        'PIN tidak dapat dipulihkan karena data hanya tersimpan di perangkat '
        'ini. Pastikan kamu mengingat PIN atau aktifkan sidik jari di '
        'Pengaturan setelah berhasil masuk.',
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Mengerti'),
        ),
      ],
    ),
  );
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: 76,
      height: 76,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(22),
      ),
      child: const Icon(
        Icons.account_balance_wallet_rounded,
        color: Colors.white,
        size: 40,
      ),
    ),
  );
}

class _PinDots extends StatelessWidget {
  const _PinDots({required this.filled});

  final int filled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var index = 0; index < _pinLength; index++)
          Container(
            width: 12,
            height: 12,
            margin: const EdgeInsets.symmetric(horizontal: 7),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: index < filled
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outlineVariant,
            ),
          ),
      ],
    );
  }
}

class _Keypad extends StatelessWidget {
  const _Keypad({
    required this.onDigit,
    required this.onBackspace,
    required this.onBiometric,
    required this.biometricReady,
    required this.busy,
  });

  final void Function(String digit) onDigit;
  final VoidCallback onBackspace;
  final VoidCallback onBiometric;
  final Future<bool> biometricReady;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ])
          Row(
            children: [
              for (final digit in row)
                Expanded(
                  child: _KeyButton(
                    onTap: busy ? null : () => onDigit(digit),
                    child: Text(
                      digit,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        Row(
          children: [
            Expanded(
              child: FutureBuilder<bool>(
                future: biometricReady,
                builder: (context, snapshot) {
                  if (snapshot.data != true) return const SizedBox(height: 72);
                  return _KeyButton(
                    onTap: busy ? null : onBiometric,
                    child: Icon(
                      Icons.fingerprint,
                      size: 34,
                      color: theme.colorScheme.primary,
                    ),
                  );
                },
              ),
            ),
            Expanded(
              child: _KeyButton(
                onTap: busy ? null : () => onDigit('0'),
                child: Text(
                  '0',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
            Expanded(
              child: _KeyButton(
                onTap: busy ? null : onBackspace,
                child: Icon(
                  Icons.backspace_outlined,
                  size: 28,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _KeyButton extends StatelessWidget {
  const _KeyButton({required this.child, required this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 72,
    child: InkWell(
      borderRadius: BorderRadius.circular(36),
      onTap: onTap,
      child: Center(child: child),
    ),
  );
}
