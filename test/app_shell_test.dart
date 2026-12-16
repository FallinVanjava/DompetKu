import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:dompetku/core/security/app_lock_controller.dart';
import 'package:dompetku/core/theme/theme_mode_controller.dart';
import 'package:dompetku/features/home/presentation/home_providers.dart';
import 'package:dompetku/features/ledger/ledger_providers.dart';
import 'package:dompetku/features/savings/savings_providers.dart';
import 'package:dompetku/main.dart';

import 'fakes/fake_ledger_repository.dart';
import 'fakes/fake_savings_repository.dart';

void main() {
  late FakeLedgerRepository fakeRepo;
  late FakeSavingsRepository fakeSavings;

  setUp(() {
    fakeRepo = FakeLedgerRepository();
    fakeSavings = FakeSavingsRepository();
  });

  Future<ProviderContainer> pumpApp(WidgetTester tester) async {
    final container = ProviderContainer.test(
      overrides: [
        onboardingCompletedProvider.overrideWith((ref) async => true),
        appLockConfiguredProvider.overrideWith((ref) async => false),
        ledgerRepositoryProvider.overrideWith((ref) async => fakeRepo),
        savingsRepositoryProvider.overrideWith((ref) async => fakeSavings),
        homeSummaryProvider.overrideWith(
          (ref) => Stream.value(
            const HomeSummary(
              walletName: 'Dompet Utama',
              balance: 0,
              incomeThisMonth: 0,
              expenseThisMonth: 0,
              recent: [],
              categoryNames: {
                'cat_expense_food': 'Makanan',
                'cat_expense_transport': 'Transportasi',
                'cat_income_salary': 'Gaji',
              },
            ),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const DompetKuApp(),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets('bottom navigation moves between main screens', (tester) async {
    await pumpApp(tester);

    expect(find.text('Saldo Tersedia'), findsOneWidget);
    expect(find.text('Pengeluaran 7 Hari'), findsOneWidget);

    await tester.tap(find.text('Transaksi'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada transaksi'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Tabungan'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Mulai target tabungan'), findsOneWidget);

    await tester.tap(find.text('Laporan'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada pengeluaran bulan ini.'), findsOneWidget);

    await tester.tap(find.text('Beranda'));
    await tester.pumpAndSettle();
    expect(find.text('Saldo Tersedia'), findsOneWidget);
  });

  testWidgets('add transaction screen opens from home action sheet', (
    tester,
  ) async {
    await pumpApp(tester);

    await tester.tap(find.byTooltip('Catat transaksi'));
    await tester.pumpAndSettle();
    expect(find.text('Pengeluaran'), findsOneWidget);
    expect(find.text('Pemasukan'), findsOneWidget);

    await tester.tap(find.text('Pengeluaran'));
    await tester.pumpAndSettle();

    expect(find.text('Tambah Transaksi'), findsOneWidget);
    expect(find.text('Simpan Pengeluaran'), findsOneWidget);
  });

  testWidgets('simpan with empty nominal shows validation', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byTooltip('Catat transaksi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pengeluaran'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Simpan Pengeluaran'));
    await tester.pump();

    expect(find.text('Nominal harus lebih dari 0.'), findsOneWidget);
  });

  testWidgets('settings screen opens from header', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byTooltip('Pengaturan'));
    await tester.pumpAndSettle();
    expect(find.text('Pengaturan'), findsOneWidget);
    expect(find.text('Tampilan'), findsOneWidget);
  });

  testWidgets('theme mode can be switched to dark', (tester) async {
    final container = await pumpApp(tester);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.system,
    );

    await tester.tap(find.byTooltip('Pengaturan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gelap'));
    await tester.pumpAndSettle();

    expect(container.read(themeModeProvider), ThemeMode.dark);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
  });

  testWidgets('savings overview and deposit flow', (tester) async {
    await pumpApp(tester);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Tabungan'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Mulai target tabungan'), findsOneWidget);

    await tester.tap(find.text('Buat target'));
    await tester.pumpAndSettle();
    expect(find.text('Target Baru'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'Dana Darurat');
    await tester.enterText(find.byType(TextField).last, '500000');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Dana Darurat'), findsOneWidget);

    await tester.tap(find.text('Dana Darurat'));
    await tester.pumpAndSettle();
    expect(find.text('Detail Tabungan'), findsOneWidget);

    await tester.tap(find.text('Setor'));
    await tester.pumpAndSettle();
    expect(find.text('Setor Tabungan'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '200000');
    await tester.tap(find.widgetWithText(FilledButton, 'Setor').last);
    await tester.pumpAndSettle();
    expect(find.text('Setoran'), findsOneWidget);
    expect(find.text('+Rp200.000'), findsOneWidget);
  });

  testWidgets('screens reflow at 360dp width', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await pumpApp(tester);
    expect(find.text('Saldo Tersedia'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('screens reflow at 393dp width', (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await pumpApp(tester);
    await tester.tap(find.text('Transaksi'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
