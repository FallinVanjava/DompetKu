import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dompetku/core/security/app_lock_controller.dart';
import 'package:dompetku/features/home/presentation/home_providers.dart';
import 'package:dompetku/features/ledger/ledger_providers.dart';
import 'package:dompetku/main.dart';

import 'fakes/fake_ledger_repository.dart';

void main() {
  testWidgets('App shell renders dashboard', (tester) async {
    final repo = FakeLedgerRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          onboardingCompletedProvider.overrideWith((ref) async => true),
          appLockConfiguredProvider.overrideWith((ref) async => false),
          ledgerRepositoryProvider.overrideWith((ref) async => repo),
          homeSummaryProvider.overrideWith(
            (ref) => Stream.value(
              const HomeSummary(
                walletName: 'Dompet Utama',
                balance: 0,
                incomeThisMonth: 0,
                expenseThisMonth: 0,
                recent: [],
                categoryNames: {},
              ),
            ),
          ),
        ],
        child: const DompetKuApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Saldo Tersedia'), findsOneWidget);
  });
}
