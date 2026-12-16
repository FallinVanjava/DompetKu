import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:material_ui/material_ui.dart';

const themeModeStorageKey = 'dompetku.theme.mode';

final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);

class ThemeModeController extends Notifier<ThemeMode> {
  ThemeModeController([ThemeMode initial = ThemeMode.system])
    : _initial = initial;

  final ThemeMode _initial;

  @override
  ThemeMode build() => _initial;

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    await const FlutterSecureStorage().write(
      key: themeModeStorageKey,
      value: mode.name,
    );
  }
}

Future<ThemeMode> loadStoredThemeMode() async {
  final stored = await const FlutterSecureStorage().read(
    key: themeModeStorageKey,
  );
  return ThemeMode.values.firstWhere(
    (mode) => mode.name == stored,
    orElse: () => ThemeMode.system,
  );
}
