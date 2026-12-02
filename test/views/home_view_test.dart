import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/views/home_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Displays an error when the movie asset cannot be loaded',
      (WidgetTester tester) async {
    rootBundle.evict('assets/data/movies.json');
    tester.binding.defaultBinaryMessenger.setMockMessageHandler(
      'flutter/assets',
      (_) async => null,
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMessageHandler(
        'flutter/assets',
        null,
      );
      rootBundle.evict('assets/data/movies.json');
    });

    await tester.pumpWidget(
      const MaterialApp(home: HomeView()),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Error loading movies:'),
      findsOneWidget,
    );
    expect(
      find.textContaining('assets/data/movies.json'),
      findsOneWidget,
    );
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
