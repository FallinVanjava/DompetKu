import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'app_lock_service.dart';

final appLockServiceProvider = Provider<AppLockService>(
  (ref) => AppLockService(const FlutterSecureStorage()),
);

final appLockConfiguredProvider = FutureProvider<bool>(
  (ref) => ref.watch(appLockServiceProvider).isConfigured,
);

final biometricEnabledProvider = FutureProvider<bool>((ref) async {
  return await ref.watch(appLockServiceProvider).isBiometricEnabled;
});

final autoLockEnabledProvider = FutureProvider<bool>((ref) async {
  return await ref.watch(appLockServiceProvider).isAutoLockEnabled;
});

final appLockProvider = NotifierProvider<AppLockController, bool>(
  AppLockController.new,
);

class AppLockController extends Notifier<bool> {
  @override
  bool build() => true;

  Future<void> unlockWithPin(String pin) async {
    final ok = await ref.read(appLockServiceProvider).verifyPin(pin);
    state = !ok;
  }

  Future<void> unlockWithBiometric() async {
    final ok = await ref.read(appLockServiceProvider).authenticateBiometric();
    state = !ok;
  }

  void unlock() => state = false;

  void lock() => state = true;
}
