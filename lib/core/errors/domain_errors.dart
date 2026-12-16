class AppException implements Exception {
  const AppException(this.code, [this.message]);

  final String code;
  final String? message;

  @override
  String toString() => code;
}

class InvalidAmount extends AppException {
  const InvalidAmount()
    : super('InvalidAmount', 'Nominal harus lebih dari nol.');
}

class InvalidCategory extends AppException {
  const InvalidCategory()
    : super('InvalidCategory', 'Kategori tidak sesuai jenis transaksi.');
}

class InsufficientAvailableBalance extends AppException {
  const InsufficientAvailableBalance()
    : super('InsufficientAvailableBalance', 'Saldo tersedia tidak mencukupi.');
}

class InsufficientSavingsBalance extends AppException {
  const InsufficientSavingsBalance()
    : super('InsufficientSavingsBalance', 'Saldo target tidak mencukupi.');
}

class SavingsGoalUnavailable extends AppException {
  const SavingsGoalUnavailable()
    : super('SavingsGoalUnavailable', 'Target tabungan tidak tersedia.');
}

class SavingsGoalHasBalance extends AppException {
  const SavingsGoalHasBalance()
    : super('SavingsGoalHasBalance', 'Tarik saldo target sebelum arsip.');
}

class WalletAlreadyInitialized extends AppException {
  const WalletAlreadyInitialized()
    : super('WalletAlreadyInitialized', 'Dompet sudah dibuat.');
}
