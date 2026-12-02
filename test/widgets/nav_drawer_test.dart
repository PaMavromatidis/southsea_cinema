import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/constants.dart';
import 'package:southsea_cinema/theme/southsea_cinema_theme.dart';
import 'package:southsea_cinema/widgets/nav_drawer.dart';

class DrawerTestScreen extends StatelessWidget {
  final String label;

  const DrawerTestScreen({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(label)),
      drawer: const NavDrawer(),
      body: Center(child: Text('$label destination')),
    );
  }
}

void main() {
  for (final MapEntry<String, ThemeMode> entry in [
    const MapEntry<String, ThemeMode>('dark', ThemeMode.dark),
    const MapEntry<String, ThemeMode>('light', ThemeMode.light),
  ]) {
    testWidgets('Drawer appearance and navigation in ${entry.key} mode',
        (WidgetTester tester) async {
      final ThemeData theme = entry.value == ThemeMode.dark
          ? SouthseaCinemaTheme.dark
          : SouthseaCinemaTheme.light;
      final Color closeIconColor = entry.value == ThemeMode.dark
          ? theme.colorScheme.primary
          : theme.colorScheme.onSurface;

      await tester.pumpWidget(
        MaterialApp(
          theme: SouthseaCinemaTheme.light,
          darkTheme: SouthseaCinemaTheme.dark,
          themeMode: entry.value,
          initialRoute: '/start',
          routes: {
            '/start': (context) => const DrawerTestScreen(label: 'Start'),
            '/': (context) => const DrawerTestScreen(label: 'Home'),
            '/basket': (context) => const DrawerTestScreen(label: 'Basket'),
            '/settings': (context) => const DrawerTestScreen(label: 'Settings'),
          },
        ),
      );

      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();

      final Drawer drawer = tester.widget<Drawer>(find.byType(Drawer));
      expect(drawer.backgroundColor, theme.scaffoldBackgroundColor);

      final Finder headerContainerFinder = find.ancestor(
        of: find.text(appTitle),
        matching: find.byType(Container),
      );
      final Container headerContainer =
          tester.widget<Container>(headerContainerFinder.first);
      expect(headerContainer.color, theme.colorScheme.surface);

      final Text headerTitle = tester.widget<Text>(find.text(appTitle));
      expect(headerTitle.style?.color, theme.colorScheme.onSurface);

      final Text basketTitle = tester.widget<Text>(find.text('Basket'));
      expect(basketTitle.style?.color, theme.colorScheme.onSurface);

      final Icon closeIcon = tester.widget<Icon>(find.byIcon(Icons.close));
      expect(closeIcon.color, closeIconColor);

      final Divider divider = tester.widget<Divider>(find.byType(Divider));
      expect(divider.color, theme.colorScheme.outlineVariant);

      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      expect(find.text(appTitle), findsNothing);

      for (final (String destination, String expectedLabel) in [
        ('Home', 'Home destination'),
        ('Basket', 'Basket destination'),
        ('Settings', 'Settings destination'),
      ]) {
        await tester.tap(find.byTooltip('Open navigation menu'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(destination));
        await tester.pumpAndSettle();

        expect(find.text(expectedLabel), findsOneWidget);
        expect(find.text(appTitle), findsNothing);
      }
    });
  }
}
