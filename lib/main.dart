import 'package:device_preview/device_preview.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/router/app_router.dart';
import 'core/security/unlock_gate.dart';
import 'features/ledger/app_gate.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_mode_controller.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final themeMode = await loadStoredThemeMode();
  runApp(
    DevicePreview(
      enabled: !kReleaseMode,
      defaultDevice: Devices.ios.iPhone13,
      // Nonaktifkan penyimpanan preferensi device agar selalu pakai iPhone 13.
      storage: DevicePreviewStorage.none(),
      data: DevicePreviewData(isFrameVisible: false),
      builder: (context) => ProviderScope(
        overrides: [
          themeModeProvider.overrideWith(() => ThemeModeController(themeMode)),
        ],
        child: const DompetKuApp(),
      ),
    ),
  );
}

class DompetKuApp extends ConsumerWidget {
  const DompetKuApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    return MaterialApp.router(
      title: 'DompetKu',
      debugShowCheckedModeBanner: true,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      routerConfig: ref.watch(appRouterProvider),
      builder: (context, child) => DevicePreview.appBuilder(
        context,
        UnlockGate(child: AppGate(child: child!)),
      ),
    );
  }
}
