import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dompetku/core/security/app_lock_controller.dart';
import 'package:dompetku/core/security/app_lock_service.dart';
import 'package:dompetku/core/security/unlock_gate.dart';

class _StubLockService extends AppLockService {
  _StubLockService({required this.pin}) : super(const FlutterSecureStorage());

  final String pin;

  @override
  Future<bool> verifyPin(String value, {DateTime? now}) async => value == pin;

  @override
  Future<bool> authenticateBiometric() async => false;

  @override
  Future<bool> get isBiometricEnabled async => false;

  @override
  Future<bool> get isBiometricAvailable async => false;

  @override
  Future<bool> get isAutoLockEnabled async => false;
}

void main() {
  Future<ProviderContainer> pumpGate(WidgetTester tester, String pin) async {
    final container = ProviderContainer.test(
      overrides: [
        appLockConfiguredProvider.overrideWith((ref) async => true),
        appLockServiceProvider.overrideWithValue(_StubLockService(pin: pin)),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: UnlockGate(child: Text('UNLOCKED'))),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  Future<void> typeDigits(WidgetTester tester, String digits) async {
    for (final digit in digits.split('')) {
      await tester.tap(find.text(digit));
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  testWidgets('shows keypad, dots, and biometric slot', (tester) async {
    await pumpGate(tester, '123456');

    expect(find.text('DompetKu'), findsOneWidget);
    expect(find.text('Masukkan PIN untuk membuka'), findsOneWidget);
    expect(find.text('UNLOCKED'), findsNothing);
    for (final label in ['1', '2', '3', '4', '5', '6', '7', '8', '9', '0']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.byIcon(Icons.fingerprint), findsNothing);
    expect(find.byIcon(Icons.backspace_outlined), findsOneWidget);
  });

  testWidgets('correct PIN unlocks the app', (tester) async {
    await pumpGate(tester, '123456');
    await typeDigits(tester, '123456');
    expect(find.text('UNLOCKED'), findsOneWidget);
  });

  testWidgets('backgrounding keeps session unlocked when auto-lock is off', (
    tester,
  ) async {
    await pumpGate(tester, '123456');
    await typeDigits(tester, '123456');
    expect(find.text('UNLOCKED'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(find.text('UNLOCKED'), findsOneWidget);
    expect(find.text('Masukkan PIN untuk membuka'), findsNothing);
  });

  testWidgets('fails closed when the lock config cannot be read', (
    tester,
  ) async {
    var failing = true;
    final container = ProviderContainer.test(
      overrides: [
        appLockConfiguredProvider.overrideWith((ref) async {
          if (failing) throw StateError('secure storage unavailable');
          return true;
        }),
        appLockServiceProvider.overrideWithValue(
          _StubLockService(pin: '123456'),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: UnlockGate(child: Text('UNLOCKED'))),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('UNLOCKED'), findsNothing);
    expect(find.text('DompetKu terkunci'), findsOneWidget);

    failing = false;
    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();

    expect(find.text('UNLOCKED'), findsNothing);
    expect(find.text('Masukkan PIN untuk membuka'), findsOneWidget);
  });

  testWidgets('wrong PIN shows an error and keeps input editable', (
    tester,
  ) async {
    await pumpGate(tester, '123456');
    await typeDigits(tester, '999999');

    expect(find.text('UNLOCKED'), findsNothing);
    expect(
      find.text('PIN salah atau akses sementara dikunci.'),
      findsOneWidget,
    );
    await tester.tap(find.byIcon(Icons.backspace_outlined));
    await tester.pump();
    expect(find.text('0'), findsOneWidget);
  });
}
