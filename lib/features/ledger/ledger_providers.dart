import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../core/database/encrypted_database.dart';
import '../../core/security/app_lock_controller.dart';
import 'data/ledger_repository.dart';

/// True when wallet and app PIN exist; onboarding must run otherwise.
final onboardingCompletedProvider = FutureProvider<bool>((ref) async {
  final hasWallet = await ref.watch(walletExistsProvider.future);
  final hasPin = await ref.read(appLockServiceProvider).isConfigured;
  return hasWallet && hasPin;
});

final secureStorageProvider = Provider<FlutterSecureStorage>(
  (ref) => const FlutterSecureStorage(),
);

final databaseProvider = FutureProvider<AppDatabase>((ref) async {
  final encrypted = await EncryptedDatabase.open(
    secureStorage: ref.watch(secureStorageProvider),
  );
  final database = encrypted.connect();
  ref.onDispose(() => database.close());
  return database;
});

final ledgerRepositoryProvider = FutureProvider<LedgerRepository>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return DriftLedgerRepository(db);
});

/// Saldo tersedia terkini, dipakai dialog setoran tabungan.
final availableBalanceProvider = FutureProvider<int>((ref) async {
  final repo = await ref.watch(ledgerRepositoryProvider.future);
  return repo.availableBalance();
});

final walletExistsProvider = FutureProvider<bool>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return await db.select(db.wallets).getSingleOrNull() != null;
});
