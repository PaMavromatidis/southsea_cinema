import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/models/theme_preference.dart';

void main() {
  group('ThemePreference.fromStorageValue', () {
    test('deserializes light mode', () {
      expect(ThemePreference.fromStorageValue('light'), ThemeMode.light);
    });

    test('deserializes dark mode', () {
      expect(ThemePreference.fromStorageValue('dark'), ThemeMode.dark);
    });

    test('defaults missing and invalid values to dark mode', () {
      expect(ThemePreference.fromStorageValue(null), ThemeMode.dark);
      expect(ThemePreference.fromStorageValue('unexpected'), ThemeMode.dark);
    });
  });

  group('ThemePreference.toStorageValue', () {
    test('serializes light and dark modes', () {
      expect(ThemePreference.toStorageValue(ThemeMode.light), 'light');
      expect(ThemePreference.toStorageValue(ThemeMode.dark), 'dark');
    });

    test('does not serialize system mode', () {
      expect(
        () => ThemePreference.toStorageValue(ThemeMode.system),
        throwsArgumentError,
      );
    });
  });

  test('uses the expected preference key', () {
    expect(ThemePreference.key, 'themeMode');
  });
}
