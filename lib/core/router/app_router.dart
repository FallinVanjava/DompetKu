import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/home/presentation/home_screen.dart';
import '../../features/reports/presentation/reports_screen.dart';
import '../../features/savings/presentation/savings_detail_screen.dart';
import '../../features/savings/presentation/savings_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/transactions/presentation/add_transaction_screen.dart';
import '../../features/transactions/presentation/transactions_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/home',
    routes: [
      ShellRoute(
        builder: (context, state, child) => DompetKuShell(child: child),
        routes: [
          GoRoute(
            path: '/home',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: HomeScreen()),
          ),
          GoRoute(
            path: '/transactions',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: TransactionsScreen()),
          ),
          GoRoute(
            path: '/savings',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: SavingsScreen()),
          ),
          GoRoute(
            path: '/reports',
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: ReportsScreen()),
          ),
        ],
      ),
      GoRoute(
        path: '/transactions/new',
        pageBuilder: (context, state) => MaterialPage(
          child: AddTransactionScreen(
            initialType: state.uri.queryParameters['type'] == 'INCOME'
                ? 'INCOME'
                : 'EXPENSE',
          ),
        ),
      ),
      GoRoute(
        path: '/savings/goal/:id',
        pageBuilder: (context, state) => MaterialPage(
          child: SavingsDetailScreen(goalId: state.pathParameters['id']!),
        ),
      ),
      GoRoute(
        path: '/settings',
        pageBuilder: (context, state) =>
            const NoTransitionPage(child: SettingsScreen()),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

class DompetKuShell extends StatelessWidget {
  const DompetKuShell({required this.child, super.key});

  final Widget child;

  static const destinations = [
    (path: '/home', label: 'Beranda', icon: Icons.home_outlined),
    (
      path: '/transactions',
      label: 'Transaksi',
      icon: Icons.receipt_long_outlined,
    ),
    (path: '/savings', label: 'Tabungan', icon: Icons.savings_outlined),
    (path: '/reports', label: 'Laporan', icon: Icons.bar_chart_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    final selectedIndex = destinations.indexWhere(
      (item) => item.path == location,
    );
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex < 0 ? 0 : selectedIndex,
        onDestinationSelected: (index) => context.go(destinations[index].path),
        destinations: [
          for (final item in destinations)
            NavigationDestination(icon: Icon(item.icon), label: item.label),
        ],
      ),
    );
  }
}
