import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:southsea_cinema/database/cinema_db.dart';
import 'package:southsea_cinema/models/booking.dart';
import 'package:southsea_cinema/models/booking_item.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  Booking makeBooking(int bookingNumber) {
    return Booking(
      bookingNumber: bookingNumber,
      summary: '2 x Interstellar',
      total: 20.00,
      date: '27/11/2026 15:30',
    );
  }

  BookingItem makeBookingItem(
    int bookingId, {
    String movieId = 'movie-1',
    String movieTitle = 'Interstellar',
    String screeningTime = '18:30',
    double unitPrice = 10.00,
    int quantity = 2,
  }) {
    return BookingItem(
      bookingId: bookingId,
      movieId: movieId,
      movieTitle: movieTitle,
      screeningTime: screeningTime,
      unitPrice: unitPrice,
      quantity: quantity,
    );
  }

  Future<void> withTemporaryAppDatabase(
    Future<void> Function() testBody,
  ) async {
    await CinemaDatabase.instance.close();
    final String originalDirectory = Directory.current.path;
    final Directory temporaryDirectory =
        await Directory.systemTemp.createTemp('southsea-cinema-db-');

    databaseFactory = databaseFactoryFfiNoIsolate;
    Directory.current = temporaryDirectory.path;

    try {
      await testBody();
    } finally {
      await CinemaDatabase.instance.close();
      Directory.current = originalDirectory;
      await temporaryDirectory.delete(recursive: true);
    }
  }

  setUp(() async {
    sqfliteFfiInit();

    final Database database = await databaseFactoryFfiNoIsolate.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 2,
        onConfigure: CinemaDatabase.instance.configureDatabase,
        onCreate: CinemaDatabase.instance.createTables,
      ),
    );

    CinemaDatabase.instance.setDatabase(database);
  });

  tearDown(() async {
    await CinemaDatabase.instance.close();
  });

  test('Booking can be inserted and retrieved', () async {
    final Booking booking = makeBooking(1001);

    final int id = await CinemaDatabase.instance.insertBooking(booking);

    expect(id, greaterThan(0));

    final List<Booking> bookings =
        await CinemaDatabase.instance.getAllBookings();

    expect(bookings.length, 1);
    expect(bookings.first.id, id);
    expect(bookings.first.bookingNumber, 1001);
    expect(bookings.first.summary, booking.summary);
    expect(bookings.first.total, booking.total);
    expect(bookings.first.date, booking.date);
  });

  test('Next booking number starts at 1001 and increments', () async {
    expect(
      await CinemaDatabase.instance.getNextBookingNumber(),
      1001,
    );

    await CinemaDatabase.instance.insertBooking(makeBooking(1005));

    expect(
      await CinemaDatabase.instance.getNextBookingNumber(),
      1006,
    );
  });

  test('Bookings are returned in descending booking number order', () async {
    await CinemaDatabase.instance.insertBooking(makeBooking(1001));
    await CinemaDatabase.instance.insertBooking(makeBooking(1003));
    await CinemaDatabase.instance.insertBooking(makeBooking(1002));

    final List<Booking> bookings =
        await CinemaDatabase.instance.getAllBookings();

    expect(bookings.length, 3);
    expect(bookings[0].bookingNumber, 1003);
    expect(bookings[1].bookingNumber, 1002);
    expect(bookings[2].bookingNumber, 1001);
  });

  test('A new version 2 database contains both tables', () async {
    await withTemporaryAppDatabase(() async {
      final Database database = await CinemaDatabase.instance.database;

      expect(await database.getVersion(), 2);
      expect(
        (await database.rawQuery('PRAGMA foreign_keys')).single['foreign_keys'],
        1,
      );

      final List<Map<String, Object?>> tables = await database.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table'",
      );
      final List<Object?> tableNames =
          tables.map((Map<String, Object?> row) => row['name']).toList();

      expect(tableNames, containsAll(<String>['bookings', 'booking_items']));
      expect(await CinemaDatabase.instance.getAllBookings(), hasLength(3));
    });
  });

  test('Foreign keys reject booking items without a parent booking', () async {
    final Database database = await CinemaDatabase.instance.database;

    expect(
      () => database.insert('booking_items', <String, Object?>{
        'booking_id': 999,
        'movie_id': 'movie-1',
        'movie_title': 'Interstellar',
        'screening_time': '18:30',
        'unit_price': 10.00,
        'quantity': 2,
      }),
      throwsA(isA<Exception>()),
    );
  });

  test('Booking item price and quantity constraints are enforced', () async {
    final Database database = await CinemaDatabase.instance.database;
    final int bookingId = await CinemaDatabase.instance.insertBooking(
      makeBooking(1001),
    );

    Future<void> expectInvalidItem({
      required double unitPrice,
      required int quantity,
    }) async {
      await expectLater(
        database.insert('booking_items', <String, Object?>{
          'booking_id': bookingId,
          'movie_id': 'movie-1',
          'movie_title': 'Interstellar',
          'screening_time': '18:30',
          'unit_price': unitPrice,
          'quantity': quantity,
        }),
        throwsA(isA<Exception>()),
      );
    }

    await expectInvalidItem(unitPrice: -0.01, quantity: 1);
    await expectInvalidItem(unitPrice: 10.00, quantity: 0);
    await expectInvalidItem(unitPrice: 10.00, quantity: -1);
  });

  test('Booking and multiple items are saved with the generated row ID',
      () async {
    final Booking booking = makeBooking(1001);

    final int bookingId = await CinemaDatabase.instance.saveBookingWithItems(
      booking,
      (int parentId) => <BookingItem>[
        makeBookingItem(
          parentId,
          movieTitle: 'Interstellar',
          unitPrice: 10.00,
          quantity: 2,
        ),
        makeBookingItem(
          parentId,
          movieId: 'movie-2',
          movieTitle: 'Inception',
          screeningTime: '20:30',
          unitPrice: 12.50,
          quantity: 1,
        ),
      ],
    );

    final List<Booking> bookings =
        await CinemaDatabase.instance.getAllBookings();
    final List<BookingItem> bookingItems =
        await CinemaDatabase.instance.getBookingItems(bookingId);

    expect(bookingId, isNot(1001));
    expect(bookings, hasLength(1));
    expect(bookings.single.id, bookingId);
    expect(bookings.single.bookingNumber, 1001);
    expect(bookingItems, hasLength(2));
    expect(bookingItems[0].bookingId, bookingId);
    expect(bookingItems[0].movieId, 'movie-1');
    expect(bookingItems[0].movieTitle, 'Interstellar');
    expect(bookingItems[0].screeningTime, '18:30');
    expect(bookingItems[0].unitPrice, 10.00);
    expect(bookingItems[0].quantity, 2);
    expect(bookingItems[0].lineTotal, 20.00);
    expect(bookingItems[1].movieId, 'movie-2');
    expect(bookingItems[1].movieTitle, 'Inception');
    expect(bookingItems[1].screeningTime, '20:30');
    expect(bookingItems[1].unitPrice, 12.50);
    expect(bookingItems[1].quantity, 1);
    expect(bookingItems[1].lineTotal, 12.50);
  });

  test('Booking item lookup only returns rows for the requested booking',
      () async {
    final List<int> bookingIds = [];

    for (final int bookingNumber in [1001, 1002]) {
      final int bookingId = await CinemaDatabase.instance.saveBookingWithItems(
        makeBooking(bookingNumber),
        (int parentId) => <BookingItem>[
          makeBookingItem(parentId, movieTitle: 'Booking $bookingNumber'),
        ],
      );
      bookingIds.add(bookingId);
    }

    final List<BookingItem> firstBookingItems =
        await CinemaDatabase.instance.getBookingItems(bookingIds.first);

    expect(firstBookingItems, hasLength(1));
    expect(firstBookingItems.single.movieTitle, 'Booking 1001');
    expect(
      firstBookingItems.single.bookingId,
      bookingIds.first,
    );
  });

  test('A failed item insert rolls back the booking and previous items',
      () async {
    await expectLater(
      CinemaDatabase.instance.saveBookingWithItems(
        makeBooking(1001),
        (int bookingId) => <BookingItem>[
          makeBookingItem(bookingId, movieTitle: 'Valid item'),
          makeBookingItem(
            bookingId,
            movieId: 'movie-invalid',
            movieTitle: 'Invalid item',
            unitPrice: -1.00,
          ),
        ],
      ),
      throwsA(isA<Exception>()),
    );

    expect(await CinemaDatabase.instance.getAllBookings(), isEmpty);

    final Database database = await CinemaDatabase.instance.database;
    final List<Map<String, Object?>> rows =
        await database.query('booking_items');
    expect(rows, isEmpty);
  });

  test('Version 1 database migrates without changing existing bookings',
      () async {
    await withTemporaryAppDatabase(() async {
      final String databaseDirectory = await getDatabasesPath();
      await Directory(databaseDirectory).create(recursive: true);
      final String databasePath = join(databaseDirectory, 'cinema_data.db');
      final Database versionOneDatabase =
          await databaseFactoryFfiNoIsolate.openDatabase(
        databasePath,
        options: OpenDatabaseOptions(
          version: 1,
          onCreate: (Database db, int version) async {
            await db.execute('''
              CREATE TABLE bookings (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                booking_number INTEGER NOT NULL,
                summary TEXT NOT NULL,
                total REAL NOT NULL,
                date TEXT NOT NULL
              )
            ''');

            await db.insert('bookings', <String, Object?>{
              'id': 42,
              'booking_number': 1002,
              'summary': '1 x Inception',
              'total': 14.00,
              'date': '26/11/2026 19:30',
            });
            await db.insert('bookings', <String, Object?>{
              'id': 41,
              'booking_number': 1001,
              'summary': '2 x Interstellar',
              'total': 24.00,
              'date': '25/11/2026 18:30',
            });
          },
        ),
      );
      await versionOneDatabase.close();

      final Database migratedDatabase = await CinemaDatabase.instance.database;

      expect(await migratedDatabase.getVersion(), 2);

      final List<Map<String, Object?>> bookings =
          await migratedDatabase.query('bookings', orderBy: 'id ASC');
      expect(bookings, <Map<String, Object?>>[
        <String, Object?>{
          'id': 41,
          'booking_number': 1001,
          'summary': '2 x Interstellar',
          'total': 24.00,
          'date': '25/11/2026 18:30',
        },
        <String, Object?>{
          'id': 42,
          'booking_number': 1002,
          'summary': '1 x Inception',
          'total': 14.00,
          'date': '26/11/2026 19:30',
        },
      ]);

      final List<Map<String, Object?>> tables = await migratedDatabase.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table'",
      );
      final List<Object?> tableNames =
          tables.map((Map<String, Object?> row) => row['name']).toList();
      expect(tableNames, contains('booking_items'));
      expect(bookings, hasLength(2));
    });
  });
}
