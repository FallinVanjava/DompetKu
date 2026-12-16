import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../onboarding/presentation/onboarding_screen.dart';
import 'ledger_providers.dart';

class AppGate extends ConsumerWidget {
  const AppGate({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(onboardingCompletedProvider)
        .when(
          loading: () =>
              const Scaffold(body: Center(child: CircularProgressIndicator())),
          error: (error, _) => Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Database tidak dapat dibuka.\n$error'),
              ),
            ),
          ),
          data: (completed) => completed ? child : const OnboardingScreen(),
        );
  }
}
