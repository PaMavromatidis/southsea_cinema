import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:southsea_cinema/database/cinema_db.dart';
import 'package:southsea_cinema/models/booking.dart';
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
