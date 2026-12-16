import 'package:dompetku/core/database/encrypted_database.dart';
import 'package:dompetku/features/ledger/app_gate.dart';
import 'package:dompetku/features/ledger/data/ledger_repository.dart';
import 'package:dompetku/features/ledger/ledger_providers.dart';
import 'package:dompetku/core/security/app_lock_controller.dart';
import 'package:dompetku/core/security/app_lock_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _StatefulRepo implements LedgerRepository {
  bool _hasWallet = false;
  @override
  Future<bool> hasWallet() async => _hasWallet;
  @override
  Future<void> initializeWallet({
    required int openingBalance,
    String? name,
  }) async {
    _hasWallet = true;
  }

  @override
  Future<Wallet> requireWallet() async => Wallet(
    id: 'main',
    name: 'Dompet Utama',
    openingBalance: 0,
    currencyCode: 'IDR',
    createdAtUtc: '',
    updatedAtUtc: '',
  );
  @override
  Future<int> availableBalance() async => 0;
  @override
  Stream<List<Transaction>> watchTransactions({
    String? type,
    String? categoryId,
  }) => const Stream.empty();
  @override
  Future<Transaction?> findTransaction(String id) async => null;
  @override
  Future<void> addTransaction({
    required String type,
    required int amount,
    required String categoryId,
    required String date,
    String? note,
  }) async {}
  @override
  Future<void> updateTransaction({
    required String id,
    required String type,
    required int amount,
    required String categoryId,
    required String date,
    String? note,
  }) async {}
  @override
  Future<void> deleteTransaction(String id) async {}
  @override
  Future<List<Category>> categories(String kind) async => const [];
  @override
  Future<int> sumByType(String type, String start, String end) async => 0;
  @override
  Future<int> budgetUsed(String categoryId, int year, int month) async => 0;
  @override
  Future<List<CategorySpend>> spendingByCategory(
    String start,
    String end,
  ) async => const [];
}

class _StatefulLock extends AppLockService {
  _StatefulLock() : super(const FlutterSecureStorage());
  bool _configured = false;
  @override
  Future<bool> get isConfigured async => _configured;
  @override
  Future<void> createPin(String pin) async {
    _configured = true;
  }

  @override
  Future<bool> get isBiometricEnabled async => false;
  @override
  Future<bool> get isBiometricAvailable async => false;
  @override
  Future<bool> get isAutoLockEnabled async => false;
}

void main() {
  testWidgets('onboarding finish enters app without restart', (tester) async {
    final repo = _StatefulRepo();
    final lock = _StatefulLock();
    final container = ProviderContainer.test(
      overrides: [
        ledgerRepositoryProvider.overrideWith((ref) async => repo),
        appLockServiceProvider.overrideWithValue(lock),
        appLockConfiguredProvider.overrideWith((ref) async => false),
        // Real onboardingCompletedProvider uses these two:
        walletExistsProvider.overrideWith((ref) async => repo.hasWallet()),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: AppGate(child: Text('HOME'))),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('DompetKu'), findsOneWidget); // onboarding welcome

    await tester.tap(find.text('Mulai'));
    await tester.pumpAndSettle();
    // profile step
    await tester.enterText(find.byType(TextField).last, '0');
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    // PIN step
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '123456');
    await tester.enterText(fields.at(1), '123456');
    await tester.tap(find.widgetWithText(FilledButton, 'Buat PIN'));
    await tester.pumpAndSettle();
    // finish step
    await tester.tap(find.text('Selesai'));
    await tester.pumpAndSettle();

    expect(find.text('HOME'), findsOneWidget);
    expect(find.text('DompetKu'), findsNothing);
  });
}
