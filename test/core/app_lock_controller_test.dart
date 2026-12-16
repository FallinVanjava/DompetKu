import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dompetku/core/security/app_lock_controller.dart';
import 'package:dompetku/core/security/app_lock_service.dart';

class _StubLockService extends AppLockService {
  _StubLockService({this.verified = true, this.biometric = false})
    : super(const FlutterSecureStorage());

  bool verified;
  bool biometric;

  @override
  Future<bool> verifyPin(String pin, {DateTime? now}) async => verified;

  @override
  Future<bool> authenticateBiometric() async => biometric;
}

void main() {
  test('correct PIN unlocks, wrong PIN keeps locked', () async {
    final service = _StubLockService(verified: true);
    final container = ProviderContainer(
      overrides: [appLockServiceProvider.overrideWithValue(service)],
    );
    addTearDown(container.dispose);

    expect(container.read(appLockProvider), isTrue);

    await container.read(appLockProvider.notifier).unlockWithPin('123456');
    expect(container.read(appLockProvider), isFalse);
  });

  test('wrong PIN keeps lock active', () async {
    final service = _StubLockService(verified: false);
    final container = ProviderContainer(
      overrides: [appLockServiceProvider.overrideWithValue(service)],
    );
    addTearDown(container.dispose);

    await container.read(appLockProvider.notifier).unlockWithPin('000000');
    expect(container.read(appLockProvider), isTrue);
  });

  test('biometric unlocks only when authentication succeeds', () async {
    final service = _StubLockService(biometric: false);
    final container = ProviderContainer(
      overrides: [appLockServiceProvider.overrideWithValue(service)],
    );
    addTearDown(container.dispose);

    await container.read(appLockProvider.notifier).unlockWithBiometric();
    expect(container.read(appLockProvider), isTrue);

    service.biometric = true;
    await container.read(appLockProvider.notifier).unlockWithBiometric();
    expect(container.read(appLockProvider), isFalse);
  });
}
