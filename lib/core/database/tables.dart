import 'package:drift/drift.dart';

class Wallets extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  IntColumn get openingBalance => integer()();
  TextColumn get currencyCode => text().withDefault(const Constant('IDR'))();
  TextColumn get createdAtUtc => text()();
  TextColumn get updatedAtUtc => text()();

  @override
  Set<Column> get primaryKey => {id};
}

class Categories extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get kind => text()();
  TextColumn get iconKey => text()();
  BoolColumn get isDefault => boolean().withDefault(const Constant(false))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  TextColumn get createdAtUtc => text()();
  TextColumn get updatedAtUtc => text()();

  @override
  Set<Column> get primaryKey => {id};
}

class Transactions extends Table {
  TextColumn get id => text()();
  TextColumn get walletId => text().references(Wallets, #id)();
  TextColumn get categoryId => text().nullable().references(Categories, #id)();
  TextColumn get type => text()();
  IntColumn get amount => integer()();
  TextColumn get transactionDate => text()();
  TextColumn get note => text().nullable()();
  TextColumn get createdAtUtc => text()();
  TextColumn get updatedAtUtc => text()();

  @override
  Set<Column> get primaryKey => {id};
}

class SavingsGoals extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  IntColumn get targetAmount => integer()();
  TextColumn get targetDate => text().nullable()();
  TextColumn get description => text().nullable()();
  TextColumn get status => text().withDefault(const Constant('ACTIVE'))();
  TextColumn get createdAtUtc => text()();
  TextColumn get updatedAtUtc => text()();

  @override
  Set<Column> get primaryKey => {id};
}

class SavingsTransactions extends Table {
  TextColumn get id => text()();
  TextColumn get goalId => text().references(SavingsGoals, #id)();
  TextColumn get type => text()();
  IntColumn get amount => integer()();
  TextColumn get transactionDate => text()();
  TextColumn get note => text().nullable()();
  TextColumn get createdAtUtc => text()();

  @override
  Set<Column> get primaryKey => {id};
}

class Budgets extends Table {
  TextColumn get id => text()();
  TextColumn get categoryId => text().references(Categories, #id)();
  IntColumn get year => integer()();
  IntColumn get month => integer()();
  IntColumn get limitAmount => integer()();
  TextColumn get createdAtUtc => text()();
  TextColumn get updatedAtUtc => text()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {categoryId, year, month},
  ];
}

class BackupStates extends Table {
  TextColumn get id => text()();
  BoolColumn get enabled => boolean().withDefault(const Constant(false))();
  TextColumn get provider =>
      text().withDefault(const Constant('GOOGLE_DRIVE_APPDATA'))();
  TextColumn get driveFileIdLatest => text().nullable()();
  TextColumn get driveFileIdPrevious => text().nullable()();
  TextColumn get lastSuccessAtUtc => text().nullable()();
  TextColumn get lastAttemptAtUtc => text().nullable()();
  TextColumn get lastStatus =>
      text().withDefault(const Constant('NOT_CONFIGURED'))();
  TextColumn get lastErrorCode => text().nullable()();
  BoolColumn get pending => boolean().withDefault(const Constant(false))();
  IntColumn get formatVersion => integer().withDefault(const Constant(1))();

  @override
  Set<Column> get primaryKey => {id};
}
