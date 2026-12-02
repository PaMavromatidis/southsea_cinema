import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:southsea_cinema/main.dart' as app;
import 'package:southsea_cinema/views/home_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  testWidgets(
    'Android is supported and main starts the cinema app',
    (WidgetTester tester) async {
      expect(app.isSupportedPlatform(), isTrue);

      app.main();
      await tester.pumpAndSettle();

      expect(find.byType(app.SouthseaCinemaApp), findsOneWidget);
      expect(find.byType(HomeView), findsOneWidget);
    },
    variant: TargetPlatformVariant({TargetPlatform.android}),
  );

  testWidgets(
    'iOS is unsupported and main displays the Android-only message',
    (WidgetTester tester) async {
      expect(app.isSupportedPlatform(), isFalse);

      app.main();
      await tester.pumpAndSettle();

      expect(find.byType(app.UnsupportedPlatformApp), findsOneWidget);
      expect(find.textContaining('Android only'), findsOneWidget);
    },
    variant: TargetPlatformVariant({TargetPlatform.iOS}),
  );
}
