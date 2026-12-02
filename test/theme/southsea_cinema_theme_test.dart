import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/constants.dart';
import 'package:southsea_cinema/theme/southsea_cinema_theme.dart';
import 'package:southsea_cinema/widgets/primary_button.dart';

void main() {
  group('SouthseaCinemaTheme.dark', () {
    test('preserves the existing dark palette and cinema blue', () {
      final ThemeData theme = SouthseaCinemaTheme.dark;

      expect(theme.brightness, Brightness.dark);
      expect(theme.scaffoldBackgroundColor, cinemaBackground);
      expect(theme.colorScheme.primary, cinemaBrand);
      expect(theme.colorScheme.surface, cinemaSurface);
    });
  });

  group('SouthseaCinemaTheme.light', () {
    test('uses light backgrounds, surfaces, and contrasting text', () {
      final ThemeData theme = SouthseaCinemaTheme.light;

      expect(theme.brightness, Brightness.light);
      expect(
          theme.scaffoldBackgroundColor.computeLuminance(), greaterThan(0.5));
      expect(theme.colorScheme.surface.computeLuminance(), greaterThan(0.5));
      expect(
        theme.colorScheme.onSurface.computeLuminance(),
        lessThan(theme.colorScheme.surface.computeLuminance()),
      );
      expect(theme.colorScheme.primary, cinemaBrand);
    });
  });

  test('uses consistent cinema AppBar styling in both themes', () {
    final AppBarThemeData darkAppBar = SouthseaCinemaTheme.dark.appBarTheme;
    final AppBarThemeData lightAppBar = SouthseaCinemaTheme.light.appBarTheme;

    for (final AppBarThemeData appBar in [darkAppBar, lightAppBar]) {
      expect(appBar.centerTitle, isTrue);
      expect(appBar.elevation, 0);
      expect(appBar.scrolledUnderElevation, 0);
      expect(appBar.surfaceTintColor, Colors.transparent);
    }

    expect(darkAppBar.backgroundColor, cinemaSurface);
    expect(darkAppBar.iconTheme?.color, cinemaBrand);
    expect(darkAppBar.titleTextStyle?.color, cinemaFontWhite);
    expect(lightAppBar.backgroundColor, Colors.white);
    expect(lightAppBar.titleTextStyle?.color, isNot(cinemaFontWhite));
  });

  for (final MapEntry<String, ThemeData> entry in [
    MapEntry<String, ThemeData>('dark', SouthseaCinemaTheme.dark),
    MapEntry<String, ThemeData>('light', SouthseaCinemaTheme.light),
  ]) {
    testWidgets('keeps primary buttons branded and square in ${entry.key} mode',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: entry.value,
          home: Scaffold(
            body: PrimaryButton(
              label: 'Continue',
              onPressed: () {},
            ),
          ),
        ),
      );

      final ElevatedButton button =
          tester.widget<ElevatedButton>(find.byType(ElevatedButton));
      final ButtonStyle style = button.style!;

      expect(
        style.backgroundColor?.resolve({}),
        cinemaBrand,
      );
      expect(
        style.shape?.resolve({}),
        const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      );
    });
  }
}
