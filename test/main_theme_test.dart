import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:southsea_cinema/main.dart';
import 'package:southsea_cinema/models/theme_preference.dart';
import 'package:southsea_cinema/views/settings_view.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(const SouthseaCinemaApp());
    await tester.pump();
    await tester.pump();
  }

  void expectThemeMode(WidgetTester tester, ThemeMode expectedMode) {
    final MaterialApp app = tester.widget<MaterialApp>(
      find.byType(MaterialApp),
    );

    expect(app.themeMode, expectedMode);
  }

  testWidgets('defaults to dark mode when no preference is saved',
      (WidgetTester tester) async {
    await pumpApp(tester);

    expectThemeMode(tester, ThemeMode.dark);
  });

  testWidgets('loads saved light mode', (WidgetTester tester) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData(<String, Object>{
      ThemePreference.key: 'light',
    });

    await pumpApp(tester);

    expectThemeMode(tester, ThemeMode.light);
  });

  testWidgets('loads saved dark mode', (WidgetTester tester) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData(<String, Object>{
      ThemePreference.key: 'dark',
    });

    await pumpApp(tester);

    expectThemeMode(tester, ThemeMode.dark);
  });

  testWidgets('Settings route callback updates the application theme',
      (WidgetTester tester) async {
    await pumpApp(tester);

    final NavigatorState navigator = tester.state<NavigatorState>(
      find.byType(Navigator).first,
    );
    navigator.pushNamed('/settings');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final SettingsView settings = tester.widget<SettingsView>(
      find.byType(SettingsView),
    );
    expect(settings.onThemeModeChanged, isNotNull);

    settings.onThemeModeChanged!(ThemeMode.light);
    await tester.pump();

    expectThemeMode(tester, ThemeMode.light);
  });

  testWidgets('Saving Settings applies the theme to MaterialApp',
      (WidgetTester tester) async {
    await pumpApp(tester);

    final NavigatorState navigator = tester.state<NavigatorState>(
      find.byType(Navigator).first,
    );
    navigator.pushNamed('/settings');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.byKey(const Key('dark_mode_switch')));
    await tester.pump();
    expectThemeMode(tester, ThemeMode.dark);

    await tester.ensureVisible(find.text('SAVE SETTINGS'));
    await tester.tap(find.text('SAVE SETTINGS'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expectThemeMode(tester, ThemeMode.light);
    expect(
      await SharedPreferencesAsync().getString(ThemePreference.key),
      'light',
    );
  });

  testWidgets('falls back to dark mode for an invalid preference',
      (WidgetTester tester) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData(<String, Object>{
      ThemePreference.key: 'invalid',
    });

    await pumpApp(tester);

    expectThemeMode(tester, ThemeMode.dark);
  });

  testWidgets('falls back to dark mode when the preference cannot be loaded',
      (WidgetTester tester) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData(<String, Object>{
      ThemePreference.key: true,
    });

    await pumpApp(tester);

    expectThemeMode(tester, ThemeMode.dark);
  });
}
