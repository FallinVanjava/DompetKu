import 'package:device_preview/device_preview.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/router/app_router.dart';
import 'core/security/unlock_gate.dart';
import 'features/ledger/app_gate.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_mode_controller.dart';

/// Storage khusus debug: selalu mengembalikan `isFrameVisible: true` (frame
/// iPhone tampil) dan tidak menyimpan ke disk, sehingga DevicePreview tidak
/// menyimpan pilihan device/frame sebelumnya.
class _DebugDevicePreviewStorage extends DevicePreviewStorage {
  const _DebugDevicePreviewStorage();

  @override
  Future<DevicePreviewData?> load() async =>
      const DevicePreviewData(isFrameVisible: true);

  @override
  Future<void> save(DevicePreviewData data) async {}
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kReleaseMode) {
    // Sembunyikan status/nav bar Android saat debug agar hanya layar iPhone.
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }
  final themeMode = await loadStoredThemeMode();
  runApp(
    DevicePreview(
      enabled: !kReleaseMode,
      defaultDevice: Devices.ios.iPhone13,
      isToolbarVisible: false,
      backgroundColor: Colors.black,
      padding: EdgeInsets.zero,
      // device_preview 1.3.1 mengabaikan parameter `data`; konfigurasi dibaca
      // dari storage.load(), jadi kembalikan data langsung tanpa persistensi.
      storage: const _DebugDevicePreviewStorage(),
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
