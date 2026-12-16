import 'dart:io';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:dompetku/core/database/database_key_manager.dart';
import 'package:dompetku/core/database/database_opener.dart';
import 'package:dompetku/core/database/encrypted_database.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('encrypted database passes Phase 2 gate on device', (
    tester,
  ) async {
    expect(encryptedDatabaseCipherAvailable(), isTrue);

    final storage = FlutterSecureStorage();
    final key = await DatabaseKeyManager(storage).getOrCreateKey();
    expect(RegExp(r'^[0-9a-f]{64}$').hasMatch(key), isTrue);

    final opened = await EncryptedDatabase.open(secureStorage: storage);
    final file = File(opened.path);
    if (await file.exists()) {
      await file.delete();
    }

    final now = DateTime.now().toUtc().toIso8601String();
    final first = opened.connect();
    await first
        .into(first.wallets)
        .insert(
          WalletsCompanion.insert(
            id: 'gate',
            name: 'Tolak',
            openingBalance: 123456,
            createdAtUtc: now,
            updatedAtUtc: now,
          ),
        );
    await first.close();

    final second = opened.connect();
    final row = await second.select(second.wallets).getSingle();
    expect(row.openingBalance, 123456);
    await second.close();

    final bytes = await file.readAsBytes();
    expect(String.fromCharCodes(bytes.take(15)), isNot('SQLite format 3'));
    expect(String.fromCharCodes(bytes), isNot(contains('Tolak')));

    final wrong = AppDatabase(
      openEncryptedExecutor(file, DatabaseKeyManager.generateKeyHex(Random(7))),
    );
    await expectLater(
      wrong.customSelect('SELECT count(*) FROM sqlite_master').get(),
      throwsA(anything),
    );
    try {
      await wrong.close();
    } catch (_) {
      // Wrong-key connection may fail while closing; must not mask the test.
    }

    await file.delete();
  });
}
