import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class DatabaseKeyManager {
  DatabaseKeyManager(this._storage);

  static const _keyName = 'dompetku.database.key.v1';
  final FlutterSecureStorage _storage;

  Future<String> getOrCreateKey() async {
    final existing = await _storage.read(key: _keyName);
    if (existing != null) return existing;

    final key = generateKeyHex();
    await _storage.write(key: _keyName, value: key);
    return key;
  }

  static String generateKeyHex([Random? random]) {
    final source = random ?? Random.secure();
    final bytes = Uint8List.fromList(
      List.generate(32, (_) => source.nextInt(256)),
    );
    return bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
  }
}
