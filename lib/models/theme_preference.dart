import 'package:material_ui/material_ui.dart';

class ThemePreference {
  static const String key = 'themeMode';

  static ThemeMode fromStorageValue(String? value) {
    return switch (value) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.dark,
    };
  }

  static String toStorageValue(ThemeMode themeMode) {
    return switch (themeMode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => throw ArgumentError.value(
          themeMode,
          'themeMode',
          'Only light and dark modes can be saved.',
        ),
    };
  }
}
