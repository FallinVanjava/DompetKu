import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:dompetku/core/database/database_key_manager.dart';
import 'package:dompetku/core/database/database_opener.dart';
import 'package:dompetku/core/database/encrypted_database.dart';

void main() {
  late Directory tempDir;
  late File databaseFile;
  late String key;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('dompetku_db_test');
    databaseFile = File('${tempDir.path}/test.sqlite');
    key = DatabaseKeyManager.generateKeyHex(Random(42));
  });

  tearDown(() async {
    await tempDir.delete(recursive: true);
  });

  Future<void> insertWallet(AppDatabase database, {int amount = 1000000}) {
    return database
        .into(database.wallets)
        .insert(
          WalletsCompanion.insert(
            id: 'main',
            name: 'Dompet Utama',
            openingBalance: amount,
            createdAtUtc: '2026-12-05T00:00:00Z',
            updatedAtUtc: '2026-12-05T00:00:00Z',
          ),
        );
  }

  test('sqlite3mc cipher is available on the test host', () {
    expect(encryptedDatabaseCipherAvailable(), isTrue);
  });

  test('encrypted database persists data after close and reopen', () async {
    final first = AppDatabase(openEncryptedExecutor(databaseFile, key));
    await insertWallet(first);
    await first.close();

    final second = AppDatabase(openEncryptedExecutor(databaseFile, key));
    final wallet = await second.select(second.wallets).getSingle();
    expect(wallet.id, 'main');
    expect(wallet.openingBalance, 1000000);
    expect(second.schemaVersion, 1);
    final version = await second
        .customSelect('PRAGMA user_version')
        .getSingle();
    expect(version.data.values.first, 1);
    await second.close();
  });

  test('database file is not plaintext SQLite', () async {
    final database = AppDatabase(openEncryptedExecutor(databaseFile, key));
    await insertWallet(database);
    await database.close();

    final bytes = await databaseFile.readAsBytes();
    final header = String.fromCharCodes(bytes.take(16));
    expect(header, isNot('SQLite format 3\u0000'));
    expect(bytes.length, greaterThan(0));
    // Encrypted file must not contain the wallet name in plaintext.
    expect(String.fromCharCodes(bytes), isNot(contains('Dompet Utama')));
  });

  test('wrong key is rejected', () async {
    final database = AppDatabase(openEncryptedExecutor(databaseFile, key));
    await insertWallet(database);
    await database.close();

    final wrongKey = DatabaseKeyManager.generateKeyHex(Random(7));
    final reopened = AppDatabase(openEncryptedExecutor(databaseFile, wrongKey));
    await expectLater(
      reopened.select(reopened.wallets).get(),
      throwsA(anything),
    );
    await reopened.close().catchError((_) {});
  });

  test('generated database keys are 256-bit hex and unique', () {
    final first = DatabaseKeyManager.generateKeyHex();
    final second = DatabaseKeyManager.generateKeyHex();
    expect(first.length, 64);
    expect(RegExp(r'^[0-9a-f]{64}$').hasMatch(first), isTrue);
    expect(first, isNot(second));
  });
}
