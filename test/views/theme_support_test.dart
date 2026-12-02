import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/models/movie.dart';
import 'package:southsea_cinema/theme/southsea_cinema_theme.dart';
import 'package:southsea_cinema/views/home_view.dart';
import 'package:southsea_cinema/views/movie_listing.dart';
import 'package:southsea_cinema/widgets/movie_card.dart';

void main() {
  for (final MapEntry<String, ThemeMode> entry in [
    const MapEntry<String, ThemeMode>('dark', ThemeMode.dark),
    const MapEntry<String, ThemeMode>('light', ThemeMode.light),
  ]) {
    final ThemeData theme = entry.value == ThemeMode.dark
        ? SouthseaCinemaTheme.dark
        : SouthseaCinemaTheme.light;

    testWidgets('HomeView inherits ${entry.key} theme styling',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: SouthseaCinemaTheme.light,
          darkTheme: SouthseaCinemaTheme.dark,
          themeMode: entry.value,
          home: const HomeView(),
        ),
      );

      final BuildContext homeContext = tester.element(find.byType(HomeView));
      expect(Theme.of(homeContext).brightness, theme.brightness);
      expect(
        tester.widget<AppBar>(find.byType(AppBar)).title,
        isA<Text>(),
      );
    });

    testWidgets('MovieCard text uses theme colors in ${entry.key} mode',
        (WidgetTester tester) async {
      final Movie movie = Movie(
        id: '1',
        title: 'Interstellar',
        synopsis: 'A science fiction movie.',
        ageRating: '12A',
        runtime: '169 minutes',
        screeningTime: '18:00',
        ticketPrice: 10,
        posterImage: 'assets/images/interstellar.jpg',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: SouthseaCinemaTheme.light,
          darkTheme: SouthseaCinemaTheme.dark,
          themeMode: entry.value,
          home: Scaffold(body: MovieCard(movie: movie)),
        ),
      );

      final Finder card = find.byType(MovieCard);
      expect(
        tester
            .widget<Text>(
              find.descendant(of: card, matching: find.text('Interstellar')),
            )
            .style
            ?.color,
        theme.colorScheme.onSurface,
      );
      expect(
        tester
            .widget<Text>(
              find.descendant(
                of: card,
                matching: find.text('Age Rating: 12A'),
              ),
            )
            .style
            ?.color,
        theme.colorScheme.onSurfaceVariant,
      );
    });

    testWidgets('Movie listing dropdown is readable in ${entry.key} mode',
        (WidgetTester tester) async {
      final Movie movie = Movie(
        id: '1',
        title: 'Interstellar',
        synopsis: 'A science fiction movie.',
        ageRating: '12A',
        runtime: '169 minutes',
        screeningTime: '18:00',
        ticketPrice: 10,
        posterImage: 'assets/images/interstellar.jpg',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: SouthseaCinemaTheme.light,
          darkTheme: SouthseaCinemaTheme.dark,
          themeMode: entry.value,
          home: MovieListing(movie: movie),
        ),
      );
      await tester.pumpAndSettle();

      final DropdownMenu<int> dropdown =
          tester.widget<DropdownMenu<int>>(find.byType(DropdownMenu<int>));
      expect(dropdown.textStyle?.color, theme.colorScheme.onSurface);
      expect(
        dropdown.menuStyle?.backgroundColor?.resolve({}),
        theme.colorScheme.surface,
      );
      expect(find.text('Interstellar (12A)'), findsOneWidget);
    });
  }
}
