import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

/// Cipher used for new databases. SQLite3MultipleCiphers default cipher is
/// authenticated ChaCha20-Poly1305; we select it explicitly as required by
/// docs/AGENTS.md security rules.
const databaseCipher = 'chacha20';

class DatabaseCipherUnavailable implements Exception {
  @override
  String toString() => 'DatabaseCipherUnavailable';
}

class DatabaseCorrupted implements Exception {
  @override
  String toString() => 'DatabaseCorrupted';
}

QueryExecutor openEncryptedExecutor(File file, String keyHex) {
  return NativeDatabase.createInBackground(
    file,
    setup: (rawDb) {
      rawDb.execute("PRAGMA cipher = '$databaseCipher'");
      final cipher = rawDb.select('PRAGMA cipher');
      final selected = cipher.isEmpty
          ? ''
          : cipher.first.values.first.toString();
      if (!selected.toLowerCase().contains(databaseCipher)) {
        throw DatabaseCipherUnavailable();
      }
      // key must be applied before any schema access
      rawDb.execute('PRAGMA key = "x\'$keyHex\'"');
      try {
        rawDb.select('SELECT count(*) FROM sqlite_master');
      } on SqliteException {
        throw DatabaseCorrupted();
      }
      rawDb.execute('PRAGMA foreign_keys = ON');
      final foreignKeys = rawDb.select('PRAGMA foreign_keys');
      if (foreignKeys.isEmpty || foreignKeys.first.values.first != 1) {
        throw StateError('PRAGMA foreign_keys did not enable');
      }
    },
  );
}

bool encryptedDatabaseCipherAvailable() {
  final database = sqlite.sqlite3.openInMemory();
  try {
    database.execute("PRAGMA cipher = '$databaseCipher'");
    final result = database.select('PRAGMA cipher');
    final selected = result.isEmpty ? '' : result.first.values.first.toString();
    return selected.toLowerCase().contains(databaseCipher);
  } finally {
    database.close();
  }
}
