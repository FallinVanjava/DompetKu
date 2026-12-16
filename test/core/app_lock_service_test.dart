import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dompetku/core/security/app_lock_service.dart';

class MemoryStorage extends FlutterSecureStorage {
  final values = <String, String>{};

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => values[key];

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      values.remove(key);
    } else {
      values[key] = value;
    }
  }

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    values.remove(key);
  }
}

void main() {
  test(
    'PIN verifier persists, rejects wrong PIN, and applies cooldown',
    () async {
      final storage = MemoryStorage();
      final service = AppLockService(storage);
      await service.createPin('123456');

      expect(await service.verifyPin('000000'), isFalse);
      expect(await service.verifyPin('123456'), isTrue);

      for (var i = 0; i < 5; i++) {
        expect(await service.verifyPin('000000'), isFalse);
      }
      final now = DateTime.now();
      expect(await service.verifyPin('123456', now: now), isFalse);
      expect(
        await service.verifyPin(
          '123456',
          now: now.add(const Duration(minutes: 2)),
        ),
        isTrue,
      );
      expect(storage.values.values, isNot(contains('123456')));
    },
  );

  test('rejects short and non-numeric PINs', () async {
    final service = AppLockService(MemoryStorage());
    await expectLater(service.createPin('12345'), throwsFormatException);
    await expectLater(service.createPin('12ab56'), throwsFormatException);
  });
}
