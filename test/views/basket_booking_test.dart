import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:southsea_cinema/database/cinema_db.dart';
import 'package:southsea_cinema/models/booking.dart';
import 'package:southsea_cinema/models/booking_item.dart';
import 'package:southsea_cinema/repositories/basket_repository.dart';
import 'package:southsea_cinema/views/basket_view.dart';
import 'package:southsea_cinema/models/movie.dart';
import 'package:southsea_cinema/models/basket_item.dart';
import 'package:southsea_cinema/theme/southsea_cinema_theme.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    BasketRepository().clearBasket();

    final Database db = await databaseFactoryFfiNoIsolate.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 2,
        onConfigure: CinemaDatabase.instance.configureDatabase,
        onCreate: CinemaDatabase.instance.createTables,
      ),
    );

    CinemaDatabase.instance.setDatabase(db);
  });

  tearDown(() async {
    await CinemaDatabase.instance.close();
    BasketRepository().clearBasket();
  });

  Movie createMovie(String id, String title) {
    return Movie(
      id: id,
      title: title,
      synopsis: 'Test movie synopsis.',
      ageRating: '12A',
      runtime: '120 minutes',
      screeningTime: '18:30',
      ticketPrice: 10.00,
      posterImage: '',
    );
  }

  testWidgets('Displays message when no bookings exist', (tester) async {
    await tester.runAsync(() async {
      await tester.pumpWidget(
        const MaterialApp(
          home: BasketView(),
        ),
      );

      await tester.pumpAndSettle();
    });

    await tester.pumpAndSettle();

    expect(find.text('Booking History'), findsOneWidget);
    expect(find.text('No previous bookings.'), findsOneWidget);
  });

  testWidgets('Displays bookings in descending order', (tester) async {
    await CinemaDatabase.instance.insertBooking(
      const Booking(
        bookingNumber: 1001,
        summary: '2 x Interstellar',
        total: 20.00,
        date: '25/11/2026 18:30',
      ),
    );

    await CinemaDatabase.instance.insertBooking(
      const Booking(
        bookingNumber: 1003,
        summary: '1 x Inception',
        total: 10.00,
        date: '27/11/2026 19:30',
      ),
    );

    await CinemaDatabase.instance.insertBooking(
      const Booking(
        bookingNumber: 1002,
        summary: '3 x Interstellar',
        total: 30.00,
        date: '26/11/2026 20:30',
      ),
    );

    await tester.runAsync(() async {
      await tester.pumpWidget(
        const MaterialApp(
          home: BasketView(),
        ),
      );

      await tester.pumpAndSettle();
    });

    await tester.pumpAndSettle();

    expect(find.text('Booking #1003'), findsOneWidget);
    expect(find.text('Booking #1002'), findsOneWidget);
    expect(find.text('Booking #1001'), findsOneWidget);
    expect(find.text('1 x Inception'), findsOneWidget);
    expect(find.text('Quantity: 1'), findsNothing);

    expect(
      tester.getTopLeft(find.text('Booking #1003')).dy,
      lessThan(tester.getTopLeft(find.text('Booking #1002')).dy),
    );

    expect(
      tester.getTopLeft(find.text('Booking #1002')).dy,
      lessThan(tester.getTopLeft(find.text('Booking #1001')).dy),
    );
  });

  testWidgets('UPDATE ORDER applies a selected ticket quantity',
      (tester) async {
    tester.view.physicalSize = const Size(1000, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final Movie movie = createMovie('1', 'Interstellar');
    final BasketRepository repository = BasketRepository();
    repository.addToBasket(BasketItem(movie: movie, quantity: 2));

    await tester.runAsync(() async {
      await tester.pumpWidget(
        const MaterialApp(home: BasketView()),
      );
      await CinemaDatabase.instance.getAllBookings();
    });
    await tester.pumpAndSettle();

    expect(repository.basketItems.single.quantity, 2);
    expect(find.text('Ticket Subtotal: £20.00'), findsOneWidget);
    expect(find.text('Service Charge: £4.00'), findsOneWidget);
    expect(find.text('Total Due: £24.00'), findsOneWidget);

    final Finder quantityDropdown = find.byType(DropdownButton<int>);
    await tester.ensureVisible(quantityDropdown);
    await tester.tap(quantityDropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('4').last);
    await tester.pumpAndSettle();

    expect(repository.basketItems.single.quantity, 2);
    expect(find.text('Ticket Subtotal: £20.00'), findsOneWidget);
    expect(find.text('Total Due: £24.00'), findsOneWidget);

    await tester.ensureVisible(find.text('UPDATE ORDER'));
    await tester.tap(find.text('UPDATE ORDER'));
    await tester.pumpAndSettle();

    expect(repository.basketItems.single.quantity, 4);
    expect(find.text('Ticket Subtotal: £40.00'), findsOneWidget);
    expect(find.text('Service Charge: £4.00'), findsOneWidget);
    expect(find.text('Total Due: £44.00'), findsOneWidget);
    expect(
      tester.widget<DropdownButton<int>>(quantityDropdown).value,
      4,
    );
  });

  testWidgets('Successful checkout saves booking and clears basket',
      (tester) async {
    final Movie movie = Movie(
      id: '1',
      title: 'Interstellar',
      synopsis: 'A science fiction movie.',
      ageRating: '12A',
      runtime: '169 minutes',
      screeningTime: '18:30',
      ticketPrice: 10.00,
      posterImage: '',
    );

    BasketRepository().addToBasket(
      BasketItem(
        movie: movie,
        quantity: 2,
      ),
    );

    await tester.runAsync(() async {
      await tester.pumpWidget(
        const MaterialApp(
          home: BasketView(),
        ),
      );

      await tester.pumpAndSettle();

      await tester.tap(find.text('BUY TICKETS'));
      await tester.pumpAndSettle();

      final List<Booking> bookings =
          await CinemaDatabase.instance.getAllBookings();
      final List<BookingItem> bookingItems =
          await CinemaDatabase.instance.getBookingItems(bookings.first.id!);

      expect(bookings.length, 1);
      expect(bookings.first.bookingNumber, 1001);
      expect(bookings.first.summary, '2 x Interstellar');
      expect(bookings.first.total, 24.00);
      expect(bookingItems, hasLength(1));
      expect(bookingItems.single.bookingId, bookings.first.id);
      expect(bookingItems.single.movieId, '1');
      expect(bookingItems.single.movieTitle, 'Interstellar');
      expect(bookingItems.single.screeningTime, '18:30');
      expect(bookingItems.single.unitPrice, 10.00);
      expect(bookingItems.single.quantity, 2);
    });

    await tester.pumpAndSettle();

    expect(BasketRepository().basketItems, isEmpty);
    expect(find.text('Your basket is empty'), findsOneWidget);
    expect(find.textContaining('Booking number: 1001'), findsOneWidget);
    expect(find.text('Booking #1001'), findsOneWidget);
  });

  testWidgets(
      'Checkout saves multiple item snapshots and displays long titles without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(360, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final Movie firstMovie = Movie(
      id: '1',
      title: 'Interstellar',
      synopsis: 'A science fiction movie.',
      ageRating: '12A',
      runtime: '169 minutes',
      screeningTime: '18:30',
      ticketPrice: 10.00,
      posterImage: '',
    );
    const String longTitle =
        'A Very Long Movie Title Intended to Wrap Across the Booking History '
        'Card Without Overflow';
    final Movie secondMovie = Movie(
      id: '2',
      title: longTitle,
      synopsis: 'A second test movie.',
      ageRating: 'PG',
      runtime: '120 minutes',
      screeningTime: '20:45',
      ticketPrice: 12.50,
      posterImage: '',
    );

    BasketRepository()
      ..addToBasket(BasketItem(movie: firstMovie, quantity: 2))
      ..addToBasket(BasketItem(movie: secondMovie, quantity: 1));

    await tester.runAsync(() async {
      await tester.pumpWidget(
        MaterialApp(
          theme: SouthseaCinemaTheme.light,
          darkTheme: SouthseaCinemaTheme.dark,
          themeMode: ThemeMode.light,
          home: const BasketView(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('BUY TICKETS'));
      await tester.tap(find.text('BUY TICKETS'));
      await tester.pumpAndSettle();

      final List<Booking> bookings =
          await CinemaDatabase.instance.getAllBookings();
      expect(bookings, hasLength(1));
      expect(bookings.single.bookingNumber, 1001);
      expect(
        bookings.single.summary,
        '2 x Interstellar, 1 x $longTitle',
      );
      expect(bookings.single.total, 36.50);

      final List<BookingItem> bookingItems =
          await CinemaDatabase.instance.getBookingItems(bookings.single.id!);
      expect(bookingItems, hasLength(2));
      expect(bookingItems[0].movieId, '1');
      expect(bookingItems[0].movieTitle, 'Interstellar');
      expect(bookingItems[0].screeningTime, '18:30');
      expect(bookingItems[0].unitPrice, 10.00);
      expect(bookingItems[0].quantity, 2);
      expect(bookingItems[1].movieId, '2');
      expect(bookingItems[1].movieTitle, longTitle);
      expect(bookingItems[1].screeningTime, '20:45');
      expect(bookingItems[1].unitPrice, 12.50);
      expect(bookingItems[1].quantity, 1);
    });

    await tester.pumpAndSettle();

    expect(BasketRepository().basketItems, isEmpty);
    expect(find.text(longTitle), findsOneWidget);
    expect(find.text('Screening time: 20:45'), findsOneWidget);
    expect(find.text('Quantity: 1'), findsOneWidget);
    expect(find.text('Unit price: £12.50'), findsOneWidget);
    expect(find.text('Line total: £12.50'), findsOneWidget);
    expect(find.text('£36.50'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Failed checkout preserves basket', (tester) async {
    final Movie movie = Movie(
      id: '1',
      title: 'Interstellar',
      synopsis: 'A science fiction movie.',
      ageRating: '12A',
      runtime: '169 minutes',
      screeningTime: '18:30',
      ticketPrice: 10.00,
      posterImage: '',
    );

    BasketRepository().addToBasket(
      BasketItem(
        movie: movie,
        quantity: 2,
      ),
    );

    await tester.runAsync(() async {
      await tester.pumpWidget(
        const MaterialApp(
          home: BasketView(),
        ),
      );

      await tester.pumpAndSettle();

      final Database db = await CinemaDatabase.instance.database;

      await db.execute('''
        CREATE TRIGGER fail_booking_items
        BEFORE INSERT ON booking_items
        BEGIN
          SELECT RAISE(ABORT, 'Forced booking item insert failure');
        END
      ''');

      await tester.tap(find.text('BUY TICKETS'));
      await tester.pumpAndSettle();
    });

    await tester.pump();

    expect(BasketRepository().basketItems.length, 1);
    expect(BasketRepository().basketItems.first.quantity, 2);
    expect(BasketRepository().totalDue, 24.00);

    expect(find.text('Interstellar'), findsOneWidget);

    expect(
      find.text('Unable to save booking. Please try again.'),
      findsOneWidget,
    );

    expect(find.text('Your basket is empty'), findsNothing);
    await tester.runAsync(() async {
      expect(await CinemaDatabase.instance.getAllBookings(), isEmpty);
      final Database database = await CinemaDatabase.instance.database;
      expect(await database.query('booking_items'), isEmpty);
    });
  });

  testWidgets('Deleting the middle basket item preserves other items',
      (tester) async {
    tester.view.physicalSize = const Size(1000, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final Movie firstMovie = createMovie('1', 'Interstellar');
    final Movie secondMovie = createMovie('2', 'Inception');
    final Movie thirdMovie = createMovie('3', 'Halloween');

    final BasketRepository repository = BasketRepository();

    repository.addToBasket(
      BasketItem(movie: firstMovie, quantity: 1),
    );

    repository.addToBasket(
      BasketItem(movie: secondMovie, quantity: 1),
    );

    repository.addToBasket(
      BasketItem(movie: thirdMovie, quantity: 1),
    );
    await tester.runAsync(() async {
      await tester.pumpWidget(
        const MaterialApp(
          home: BasketView(),
        ),
      );
      await CinemaDatabase.instance.getAllBookings();
    });
    await tester.pumpAndSettle();

    expect(find.text('Interstellar'), findsOneWidget);
    expect(find.text('Inception', skipOffstage: false), findsOneWidget);
    expect(find.text('Halloween', skipOffstage: false), findsOneWidget);

    expect(repository.basketItems.length, 3);

    final Finder deleteMiddleItem =
        find.byKey(const Key('delete_2'), skipOffstage: false);
    expect(deleteMiddleItem, findsOneWidget);

    await tester.tap(deleteMiddleItem);
    await tester.pumpAndSettle();

    expect(find.text('Interstellar'), findsOneWidget);
    expect(find.text('Inception', skipOffstage: false), findsNothing);
    expect(find.text('Halloween', skipOffstage: false), findsOneWidget);

    expect(repository.basketItems.length, 2);

    expect(repository.basketItems[0].movie.id, '1');
    expect(repository.basketItems[1].movie.id, '3');

    expect(repository.totalDue, 24.00);
  });

  for (final MapEntry<String, ThemeMode> entry in [
    const MapEntry<String, ThemeMode>('dark', ThemeMode.dark),
    const MapEntry<String, ThemeMode>('light', ThemeMode.light),
  ]) {
    testWidgets('Basket controls use theme colors in ${entry.key} mode',
        (tester) async {
      final ThemeData theme = entry.value == ThemeMode.dark
          ? SouthseaCinemaTheme.dark
          : SouthseaCinemaTheme.light;
      final Color dropdownColor = entry.value == ThemeMode.dark
          ? Colors.grey[850]!
          : theme.colorScheme.surface;
      final Color deleteIconColor = entry.value == ThemeMode.dark
          ? Colors.redAccent
          : theme.colorScheme.error;
      final Movie movie = createMovie('1', 'Interstellar');

      BasketRepository().addToBasket(
        BasketItem(movie: movie, quantity: 2),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: SouthseaCinemaTheme.light,
          darkTheme: SouthseaCinemaTheme.dark,
          themeMode: entry.value,
          home: const BasketView(),
        ),
      );
      await tester.pumpAndSettle();

      final Text movieTitle = tester.widget<Text>(find.text('Interstellar'));
      expect(movieTitle.style?.color, theme.colorScheme.onSurface);

      final DropdownButton<int> quantityDropdown =
          tester.widget<DropdownButton<int>>(find.byType(DropdownButton<int>));
      expect(quantityDropdown.dropdownColor, dropdownColor);
      expect(quantityDropdown.style?.color, theme.colorScheme.onSurface);

      final IconButton deleteButton =
          tester.widget<IconButton>(find.byKey(const Key('delete_1')));
      expect(deleteButton.color, deleteIconColor);

      final Divider divider = tester.widget<Divider>(find.byType(Divider));
      expect(divider.color, theme.colorScheme.outlineVariant);
    });
  }

  for (final MapEntry<String, ThemeMode> entry in [
    const MapEntry<String, ThemeMode>('dark', ThemeMode.dark),
    const MapEntry<String, ThemeMode>('light', ThemeMode.light),
  ]) {
    testWidgets('Itemised booking history uses ${entry.key} theme colors',
        (tester) async {
      final ThemeData theme = entry.value == ThemeMode.dark
          ? SouthseaCinemaTheme.dark
          : SouthseaCinemaTheme.light;

      await CinemaDatabase.instance.saveBookingWithItems(
        const Booking(
          bookingNumber: 1001,
          summary: '1 x Snapshot Film',
          total: 14.00,
          date: '27/11/2026 15:30',
        ),
        (int bookingId) => <BookingItem>[
          BookingItem(
            bookingId: bookingId,
            movieId: 'snapshot-film',
            movieTitle: 'Snapshot Film',
            screeningTime: '18:30',
            unitPrice: 10.00,
            quantity: 1,
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: SouthseaCinemaTheme.light,
          darkTheme: SouthseaCinemaTheme.dark,
          themeMode: entry.value,
          home: const BasketView(),
        ),
      );
      await tester.pumpAndSettle();

      final Text movieTitle = tester.widget<Text>(find.text('Snapshot Film'));
      expect(movieTitle.style?.color, theme.colorScheme.onSurface);
      expect(find.text('Screening time: 18:30'), findsOneWidget);
      expect(find.text('Unit price: £10.00'), findsOneWidget);
    });
  }
}
