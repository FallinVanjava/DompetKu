import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'database_key_manager.dart';
import 'database_opener.dart';
import 'tables.dart';

part 'encrypted_database.g.dart';

class EncryptedDatabase {
  EncryptedDatabase._(this.path, this.keyHex);

  final String path;
  final String keyHex;

  static Future<EncryptedDatabase> open({
    required FlutterSecureStorage secureStorage,
  }) async {
    if (!encryptedDatabaseCipherAvailable()) {
      throw DatabaseCipherUnavailable();
    }
    final directory = await getApplicationSupportDirectory();
    final databasePath = p.join(directory.path, 'dompetku.sqlite');
    final keyManager = DatabaseKeyManager(secureStorage);
    final key = await keyManager.getOrCreateKey();
    return EncryptedDatabase._(databasePath, key);
  }

  AppDatabase connect() =>
      AppDatabase(openEncryptedExecutor(File(path), keyHex));
}

@DriftDatabase(
  tables: [
    Wallets,
    Categories,
    Transactions,
    SavingsGoals,
    SavingsTransactions,
    Budgets,
    BackupStates,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await batch((batch) {
        batch.insertAll(categories, defaultCategories);
      });
      await customStatement(
        'CREATE INDEX idx_transactions_date ON transactions(transaction_date DESC, created_at_utc DESC)',
      );
      await customStatement(
        'CREATE INDEX idx_transactions_type_date ON transactions(type, transaction_date)',
      );
      await customStatement(
        'CREATE INDEX idx_transactions_category_date ON transactions(category_id, transaction_date)',
      );
      await customStatement(
        'CREATE INDEX idx_savings_transactions_goal ON savings_transactions(goal_id, transaction_date DESC)',
      );
      await customStatement(
        'CREATE INDEX idx_savings_transactions_date ON savings_transactions(transaction_date DESC)',
      );
    },
  );
}

const defaultCategoryIds = {
  'Makanan': 'cat_expense_food',
  'Transportasi': 'cat_expense_transport',
  'Belanja': 'cat_expense_shopping',
  'Tagihan': 'cat_expense_bills',
  'Kesehatan': 'cat_expense_health',
  'Pendidikan': 'cat_expense_education',
  'Hiburan': 'cat_expense_entertainment',
  'Kebutuhan Rumah': 'cat_expense_home',
  'Lainnya': 'cat_expense_other',
};

const defaultIncomeCategoryIds = {
  'Gaji': 'cat_income_salary',
  'Uang Saku': 'cat_income_allowance',
  'Bonus': 'cat_income_bonus',
  'Hadiah': 'cat_income_gift',
  'Lainnya': 'cat_income_other',
};

final List<CategoriesCompanion> defaultCategories = _seedCategories();

List<CategoriesCompanion> _seedCategories() {
  final now = DateTime.now().toUtc().toIso8601String();
  var order = 0;
  return [
    for (final entry in defaultCategoryIds.entries)
      CategoriesCompanion.insert(
        id: entry.value,
        name: entry.key,
        kind: 'EXPENSE',
        iconKey: entry.value,
        isDefault: const Value(true),
        sortOrder: Value(order++),
        createdAtUtc: now,
        updatedAtUtc: now,
      ),
    for (final entry in defaultIncomeCategoryIds.entries)
      CategoriesCompanion.insert(
        id: entry.value,
        name: entry.key,
        kind: 'INCOME',
        iconKey: entry.value,
        isDefault: const Value(true),
        sortOrder: Value(order++),
        createdAtUtc: now,
        updatedAtUtc: now,
      ),
  ];
}
