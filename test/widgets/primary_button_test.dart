import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/constants.dart';
import 'package:southsea_cinema/theme/southsea_cinema_theme.dart';
import 'package:southsea_cinema/widgets/primary_button.dart';

void main() {
  testWidgets('PrimaryButton displays label', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PrimaryButton(
            label: 'Order',
            onPressed: () {},
          ),
        ),
      ),
    );
    expect(find.text('Order'), findsOneWidget);
  });

  testWidgets('PrimaryButton invokes onPressed when tapped',
      (WidgetTester tester) async {
    bool wasPressed = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PrimaryButton(
            label: 'Order',
            onPressed: () {
              wasPressed = true;
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Order'));
    await tester.pump();

    expect(wasPressed, isTrue);
  });

  for (final MapEntry<String, ThemeMode> entry in [
    const MapEntry<String, ThemeMode>('dark', ThemeMode.dark),
    const MapEntry<String, ThemeMode>('light', ThemeMode.light),
  ]) {
    testWidgets(
        'PrimaryButton preserves contrast and shape in ${entry.key} mode',
        (WidgetTester tester) async {
      final ThemeData theme = entry.value == ThemeMode.dark
          ? SouthseaCinemaTheme.dark
          : SouthseaCinemaTheme.light;
      final Color foregroundColor = entry.value == ThemeMode.dark
          ? Colors.white
          : theme.colorScheme.onPrimary;

      await tester.pumpWidget(
        MaterialApp(
          theme: SouthseaCinemaTheme.light,
          darkTheme: SouthseaCinemaTheme.dark,
          themeMode: entry.value,
          home: Scaffold(
            body: PrimaryButton(
              label: 'Order',
              onPressed: () {},
            ),
          ),
        ),
      );

      final ElevatedButton button =
          tester.widget<ElevatedButton>(find.byType(ElevatedButton));
      final ButtonStyle style = button.style!;

      expect(style.backgroundColor?.resolve({}), cinemaBrand);
      expect(style.foregroundColor?.resolve({}), foregroundColor);
      expect(
        style.shape?.resolve({}),
        const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      );
    });
  }
}
