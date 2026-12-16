import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

class AppLockService {
  AppLockService(this.storage, {LocalAuthentication? authentication})
    : authentication = authentication ?? LocalAuthentication();

  final FlutterSecureStorage storage;
  final LocalAuthentication authentication;
  static const _saltKey = 'dompetku.pin.salt.v1';
  static const _verifierKey = 'dompetku.pin.verifier.v1';
  static const _failuresKey = 'dompetku.pin.failures.v1';
  static const _lockedUntilKey = 'dompetku.pin.locked_until.v1';
  static const _biometricKey = 'dompetku.biometric.enabled.v1';
  static const _autoLockKey = 'dompetku.auto.lock.v1';

  Future<bool> get isConfigured async =>
      await storage.read(key: _verifierKey) != null;

  Future<bool> get isBiometricEnabled async =>
      await storage.read(key: _biometricKey) == 'true';

  /// Defaults to off so backgrounding the app does not force a new PIN.
  Future<bool> get isAutoLockEnabled async =>
      await storage.read(key: _autoLockKey) == 'true';

  Future<void> setAutoLockEnabled(bool enabled) async {
    if (enabled) {
      await storage.write(key: _autoLockKey, value: 'true');
    } else {
      await storage.delete(key: _autoLockKey);
    }
  }

  /// Enables biometric unlock only if the device supports it and the user
  /// confirms a successful authentication.
  Future<bool> enableBiometric() async {
    if (!await isBiometricAvailable) return false;
    if (!await authenticateBiometric()) return false;
    await storage.write(key: _biometricKey, value: 'true');
    return true;
  }

  Future<void> disableBiometric() => storage.delete(key: _biometricKey);

  Future<void> createPin(String pin) async {
    if (!RegExp(r'^\d{6,}$').hasMatch(pin)) {
      throw const FormatException('PIN must have at least 6 digits');
    }
    final salt = SecretKeyData.random(length: 16);
    await storage.write(key: _saltKey, value: base64UrlEncode(salt.bytes));
    await storage.write(
      key: _verifierKey,
      value: base64UrlEncode(await _derive(pin, salt)),
    );
    await storage.write(key: _failuresKey, value: '0');
    await storage.delete(key: _lockedUntilKey);
  }

  Future<bool> verifyPin(String pin, {DateTime? now}) async {
    final lockedUntil = int.tryParse(
      await storage.read(key: _lockedUntilKey) ?? '',
    );
    final time = (now ?? DateTime.now()).millisecondsSinceEpoch;
    if (lockedUntil != null && time < lockedUntil) return false;

    final saltValue = await storage.read(key: _saltKey);
    final verifierValue = await storage.read(key: _verifierKey);
    if (saltValue == null || verifierValue == null) {
      throw StateError('AppLockNotConfigured');
    }
    final actual = await _derive(
      pin,
      SecretKeyData(base64Url.decode(saltValue)),
    );
    final expected = base64Url.decode(verifierValue);
    var mismatch = actual.length ^ expected.length;
    for (
      var index = 0;
      index < actual.length && index < expected.length;
      index++
    ) {
      mismatch |= actual[index] ^ expected[index];
    }
    if (mismatch == 0) {
      await storage.write(key: _failuresKey, value: '0');
      await storage.delete(key: _lockedUntilKey);
      return true;
    }

    final failures =
        (int.tryParse(await storage.read(key: _failuresKey) ?? '') ?? 0) + 1;
    await storage.write(key: _failuresKey, value: '$failures');
    final delay = switch (failures) {
      >= 10 => const Duration(minutes: 30),
      >= 7 => const Duration(minutes: 5),
      >= 5 => const Duration(minutes: 1),
      _ => Duration.zero,
    };
    if (delay > Duration.zero) {
      await storage.write(
        key: _lockedUntilKey,
        value: '${time + delay.inMilliseconds}',
      );
    }
    return false;
  }

  Future<bool> authenticateBiometric() async {
    if (!await authentication.isDeviceSupported() ||
        !await authentication.canCheckBiometrics) {
      return false;
    }
    try {
      return await authentication.authenticate(
        localizedReason: 'Buka DompetKu',
        biometricOnly: true,
      );
    } on LocalAuthException {
      return false;
    }
  }

  /// Whether the device reports usable biometrics at all.
  Future<bool> get isBiometricAvailable async {
    try {
      return await authentication.isDeviceSupported() &&
          await authentication.canCheckBiometrics;
    } catch (_) {
      return false;
    }
  }

  Future<Uint8List> _derive(String pin, SecretKeyData salt) async {
    final key = await Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: 310000,
      bits: 256,
    ).deriveKey(secretKey: SecretKey(utf8.encode(pin)), nonce: salt.bytes);
    return Uint8List.fromList(await key.extractBytes());
  }
}
