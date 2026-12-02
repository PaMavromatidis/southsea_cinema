import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:southsea_cinema/models/theme_preference.dart';
import 'package:southsea_cinema/theme/southsea_cinema_theme.dart';
import 'package:southsea_cinema/views/settings_view.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

base class ThemeWriteFailurePreferences extends InMemorySharedPreferencesAsync {
  ThemeWriteFailurePreferences() : super.empty();

  @override
  Future<bool> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) async {
    if (key == ThemePreference.key) {
      throw StateError('Unable to write the theme preference.');
    }

    return super.setString(key, value, options);
  }
}

base class DelayedSavePreferences extends InMemorySharedPreferencesAsync {
  DelayedSavePreferences() : super.empty();

  final Completer<void> firstWriteStarted = Completer<void>();
  final Completer<void> allowFirstWrite = Completer<void>();
  final Completer<void> themeWriteCompleted = Completer<void>();

  @override
  Future<bool> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) async {
    if (key == 'customerAddress') {
      firstWriteStarted.complete();
      await allowFirstWrite.future;
    }

    final bool result = await super.setString(key, value, options);
    if (key == ThemePreference.key) {
      themeWriteCompleted.complete();
    }
    return result;
  }
}

base class ThemeReadFailurePreferences extends InMemorySharedPreferencesAsync {
  ThemeReadFailurePreferences()
      : super.withData(<String, Object>{
          'customerAddress': 'Saved address',
          'customerEmail': 'saved@example.com',
          'patronNumber': '12345',
          'emailNews': true,
          ThemePreference.key: 'light',
        });

  bool failThemeReads = false;

  @override
  Future<String?> getString(
    String key,
    SharedPreferencesOptions options,
  ) async {
    if (failThemeReads && key == ThemePreference.key) {
      throw StateError('Unable to read the theme preference.');
    }

    return super.getString(key, options);
  }
}

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  testWidgets('SettingsView displays correctly', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: SettingsView()));
    await tester.pumpAndSettle();

    // Verify that the SettingsView is displayed
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Address'), findsOneWidget);
    expect(find.text('Email Address'), findsOneWidget);
    expect(find.text('Patron Number'), findsOneWidget);
    expect(find.text('Receive news by email'), findsOneWidget);
    expect(find.text('Customer Profile'), findsOneWidget);
    expect(find.text('SAVE SETTINGS'), findsOneWidget);
    expect(find.text('CANCEL'), findsOneWidget);
    expect(find.text('Dark mode'), findsOneWidget);
    expect(
      tester.widget<Switch>(find.byKey(const Key('dark_mode_switch'))).value,
      isTrue,
    );
  });

  testWidgets('Dark mode switch loads a saved light preference',
      (WidgetTester tester) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData(<String, Object>{
      ThemePreference.key: 'light',
    });

    await tester.pumpWidget(const MaterialApp(home: SettingsView()));
    await tester.pumpAndSettle();

    expect(
      tester.widget<Switch>(find.byKey(const Key('dark_mode_switch'))).value,
      isFalse,
    );
  });

  testWidgets('Dark mode switch loads a saved dark preference',
      (WidgetTester tester) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData(<String, Object>{
      ThemePreference.key: 'dark',
    });

    await tester.pumpWidget(const MaterialApp(home: SettingsView()));
    await tester.pumpAndSettle();

    expect(
      tester.widget<Switch>(find.byKey(const Key('dark_mode_switch'))).value,
      isTrue,
    );
  });

  testWidgets('Invalid theme preference defaults the switch to dark',
      (WidgetTester tester) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData(<String, Object>{
      ThemePreference.key: 'invalid',
    });

    await tester.pumpWidget(const MaterialApp(home: SettingsView()));
    await tester.pumpAndSettle();

    expect(
      tester.widget<Switch>(find.byKey(const Key('dark_mode_switch'))).value,
      isTrue,
    );
  });

  testWidgets('Toggling dark mode is local and does not apply or save it',
      (WidgetTester tester) async {
    ThemeMode? callbackMode;

    await tester.pumpWidget(
      MaterialApp(
        theme: SouthseaCinemaTheme.light,
        darkTheme: SouthseaCinemaTheme.dark,
        themeMode: ThemeMode.dark,
        home: SettingsView(
          onThemeModeChanged: (ThemeMode mode) {
            callbackMode = mode;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('dark_mode_switch')));
    await tester.pump();

    expect(
      tester.widget<Switch>(find.byKey(const Key('dark_mode_switch'))).value,
      isFalse,
    );
    expect(callbackMode, isNull);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    expect(
      await SharedPreferencesAsync().getString(ThemePreference.key),
      isNull,
    );
  });

  testWidgets('Saving light mode persists it and invokes the callback',
      (WidgetTester tester) async {
    ThemeMode? callbackMode;

    await tester.pumpWidget(
      MaterialApp(
        home: SettingsView(
          onThemeModeChanged: (ThemeMode mode) {
            callbackMode = mode;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('dark_mode_switch')));
    await tester.pump();
    await tester.ensureVisible(find.text('SAVE SETTINGS'));
    await tester.tap(find.text('SAVE SETTINGS'));
    await tester.pumpAndSettle();

    expect(callbackMode, ThemeMode.light);
    expect(
      await SharedPreferencesAsync().getString(ThemePreference.key),
      'light',
    );
    expect(find.text('Settings saved successfully!'), findsOneWidget);
  });

  testWidgets('Saving dark mode persists it and invokes the callback',
      (WidgetTester tester) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData(<String, Object>{
      ThemePreference.key: 'light',
    });
    ThemeMode? callbackMode;

    await tester.pumpWidget(
      MaterialApp(
        home: SettingsView(
          onThemeModeChanged: (ThemeMode mode) {
            callbackMode = mode;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('dark_mode_switch')));
    await tester.pump();
    await tester.ensureVisible(find.text('SAVE SETTINGS'));
    await tester.tap(find.text('SAVE SETTINGS'));
    await tester.pumpAndSettle();

    expect(callbackMode, ThemeMode.dark);
    expect(
      await SharedPreferencesAsync().getString(ThemePreference.key),
      'dark',
    );
    expect(find.text('Settings saved successfully!'), findsOneWidget);
  });

  testWidgets('Failed theme save does not apply theme or report success',
      (WidgetTester tester) async {
    SharedPreferencesAsyncPlatform.instance = ThemeWriteFailurePreferences();
    ThemeMode? callbackMode;

    await tester.pumpWidget(
      MaterialApp(
        theme: SouthseaCinemaTheme.light,
        darkTheme: SouthseaCinemaTheme.dark,
        themeMode: ThemeMode.dark,
        home: SettingsView(
          onThemeModeChanged: (ThemeMode mode) {
            callbackMode = mode;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('dark_mode_switch')));
    await tester.pump();
    await tester.ensureVisible(find.text('SAVE SETTINGS'));
    await tester.tap(find.text('SAVE SETTINGS'));
    await tester.pumpAndSettle();

    expect(callbackMode, isNull);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    expect(
      find.text('Unable to save settings. Please try again.'),
      findsOneWidget,
    );
    expect(find.text('Settings saved successfully!'), findsNothing);
  });

  testWidgets('Cancel restores saved light mode without applying it',
      (WidgetTester tester) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData(<String, Object>{
      ThemePreference.key: 'light',
    });
    ThemeMode? callbackMode;

    await tester.pumpWidget(
      MaterialApp(
        theme: SouthseaCinemaTheme.light,
        darkTheme: SouthseaCinemaTheme.dark,
        themeMode: ThemeMode.dark,
        home: SettingsView(
          onThemeModeChanged: (ThemeMode mode) {
            callbackMode = mode;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('dark_mode_switch')));
    await tester.pump();
    expect(
      tester.widget<Switch>(find.byKey(const Key('dark_mode_switch'))).value,
      isTrue,
    );

    await tester.ensureVisible(find.text('CANCEL'));
    await tester.tap(find.text('CANCEL'));
    await tester.pumpAndSettle();

    expect(
      tester.widget<Switch>(find.byKey(const Key('dark_mode_switch'))).value,
      isFalse,
    );
    expect(callbackMode, isNull);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    expect(
      await SharedPreferencesAsync().getString(ThemePreference.key),
      'light',
    );
    expect(find.text('Changes canceled.'), findsOneWidget);
  });

  testWidgets('Cancel restores saved dark mode', (WidgetTester tester) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData(<String, Object>{
      ThemePreference.key: 'dark',
    });

    await tester.pumpWidget(const MaterialApp(home: SettingsView()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('dark_mode_switch')));
    await tester.pump();
    await tester.ensureVisible(find.text('CANCEL'));
    await tester.tap(find.text('CANCEL'));
    await tester.pumpAndSettle();

    expect(
      tester.widget<Switch>(find.byKey(const Key('dark_mode_switch'))).value,
      isTrue,
    );
    expect(
      await SharedPreferencesAsync().getString(ThemePreference.key),
      'dark',
    );
  });

  testWidgets('Cancel defaults to dark mode when no preference exists',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: SettingsView()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('dark_mode_switch')));
    await tester.pump();
    await tester.ensureVisible(find.text('CANCEL'));
    await tester.tap(find.text('CANCEL'));
    await tester.pumpAndSettle();

    expect(
      tester.widget<Switch>(find.byKey(const Key('dark_mode_switch'))).value,
      isTrue,
    );
    expect(
      await SharedPreferencesAsync().getString(ThemePreference.key),
      isNull,
    );
  });

  testWidgets('Cancel restores saved customer and email preferences',
      (WidgetTester tester) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData(<String, Object>{
      'customerAddress': '25 High Street',
      'customerEmail': 'saved@example.com',
      'patronNumber': '12345',
      'emailNews': true,
      ThemePreference.key: 'dark',
    });

    await tester.pumpWidget(const MaterialApp(home: SettingsView()));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextField).at(0),
      'Unsaved address',
    );
    await tester.enterText(
      find.byType(TextField).at(1),
      'unsaved@example.com',
    );
    await tester.enterText(
      find.byType(TextField).at(2),
      '99999',
    );
    await tester.tap(find.byType(Switch).first);
    await tester.tap(find.byKey(const Key('dark_mode_switch')));
    await tester.pump();

    await tester.ensureVisible(find.text('CANCEL'));
    await tester.tap(find.text('CANCEL'));
    await tester.pumpAndSettle();

    expect(
      tester.widget<TextField>(find.byType(TextField).at(0)).controller!.text,
      '25 High Street',
    );
    expect(
      tester.widget<TextField>(find.byType(TextField).at(1)).controller!.text,
      'saved@example.com',
    );
    expect(
      tester.widget<TextField>(find.byType(TextField).at(2)).controller!.text,
      '12345',
    );
    expect(tester.widget<Switch>(find.byType(Switch).first).value, isTrue);
    expect(
      tester.widget<Switch>(find.byKey(const Key('dark_mode_switch'))).value,
      isTrue,
    );
  });

  testWidgets('Cancel is ignored while settings are being saved',
      (WidgetTester tester) async {
    final preferences = DelayedSavePreferences();
    SharedPreferencesAsyncPlatform.instance = preferences;
    ThemeMode? callbackMode;

    await tester.pumpWidget(
      MaterialApp(
        home: SettingsView(
          onThemeModeChanged: (ThemeMode mode) {
            callbackMode = mode;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('dark_mode_switch')));
    await tester.pump();
    await tester.ensureVisible(find.text('SAVE SETTINGS'));
    await tester.tap(find.text('SAVE SETTINGS'));
    await tester.runAsync(() => preferences.firstWriteStarted.future);

    await tester.ensureVisible(find.text('CANCEL'));
    await tester.tap(find.text('CANCEL'));
    await tester.pump();

    expect(
      tester.widget<Switch>(find.byKey(const Key('dark_mode_switch'))).value,
      isFalse,
    );
    expect(callbackMode, isNull);
    expect(find.text('Changes canceled.'), findsNothing);

    preferences.allowFirstWrite.complete();
    await tester.runAsync(() => preferences.themeWriteCompleted.future);
    await tester.pumpAndSettle();

    expect(callbackMode, ThemeMode.light);
    expect(
      await SharedPreferencesAsync().getString(ThemePreference.key),
      'light',
    );
    expect(find.text('Settings saved successfully!'), findsOneWidget);
  });

  testWidgets('Cancel reports preference read failures without restoring',
      (WidgetTester tester) async {
    final preferences = ThemeReadFailurePreferences();
    SharedPreferencesAsyncPlatform.instance = preferences;
    ThemeMode? callbackMode;

    await tester.pumpWidget(
      MaterialApp(
        theme: SouthseaCinemaTheme.light,
        darkTheme: SouthseaCinemaTheme.dark,
        themeMode: ThemeMode.dark,
        home: SettingsView(
          onThemeModeChanged: (ThemeMode mode) {
            callbackMode = mode;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'Unsaved address');
    await tester.tap(find.byKey(const Key('dark_mode_switch')));
    await tester.pump();
    preferences.failThemeReads = true;

    await tester.ensureVisible(find.text('CANCEL'));
    await tester.tap(find.text('CANCEL'));
    await tester.pumpAndSettle();

    expect(
      tester.widget<TextField>(find.byType(TextField).first).controller!.text,
      'Unsaved address',
    );
    expect(
      tester.widget<Switch>(find.byKey(const Key('dark_mode_switch'))).value,
      isTrue,
    );
    expect(callbackMode, isNull);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    expect(find.text('Changes canceled.'), findsNothing);
    expect(
      find.text('Unable to load saved settings. Please try again.'),
      findsOneWidget,
    );
    preferences.failThemeReads = false;
    expect(
      await SharedPreferencesAsync().getString(ThemePreference.key),
      'light',
    );
  });
}
