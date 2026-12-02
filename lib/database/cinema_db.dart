import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:southsea_cinema/models/booking.dart';
import 'package:southsea_cinema/models/booking_item.dart';

class CinemaDatabase {
  CinemaDatabase._internal();

  static final CinemaDatabase instance = CinemaDatabase._internal();

  static Database? _database;

  void setDatabase(Database? db) {
    _database = db;
  }

  Future<Database> get database async {
    final Database? cachedDatabase = _database;

    if (cachedDatabase != null) {
      return cachedDatabase;
    }

    final Database db = await _initDB('cinema_data.db');
    _database = db;

    return db;
  }

  Future<Database> _initDB(String fileName) async {
    final String dbPath = await getDatabasesPath();
    final String path = join(dbPath, fileName);

    return await openDatabase(
      path,
      version: 2,
      onConfigure: configureDatabase,
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> configureDatabase(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> createTables(Database db, int version) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS bookings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        booking_number INTEGER NOT NULL,
        summary TEXT NOT NULL,
        total REAL NOT NULL,
        date TEXT NOT NULL
      )
    ''');

    await _createBookingItemsTable(db);
  }

  Future<void> _createBookingItemsTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS booking_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        booking_id INTEGER NOT NULL REFERENCES bookings(id),
        movie_id TEXT NOT NULL,
        movie_title TEXT NOT NULL,
        screening_time TEXT NOT NULL,
        unit_price REAL NOT NULL CHECK (unit_price >= 0),
        quantity INTEGER NOT NULL CHECK (quantity > 0)
      )
    ''');
  }

  Future<void> _onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await _createBookingItemsTable(db);
    }
  }

  Future<void> _createDB(Database db, int version) async {
    await createTables(db, version);

    await db.insert('bookings', <String, Object?>{
      'booking_number': 1003,
      'summary': '2 x Interstellar',
      'total': 20.00,
      'date': '25/11/2026 18:30',
    });

    await db.insert('bookings', <String, Object?>{
      'booking_number': 1002,
      'summary': '1 x Inception',
      'total': 10.00,
      'date': '24/11/2026 17:15',
    });

    await db.insert('bookings', <String, Object?>{
      'booking_number': 1001,
      'summary': '3 x Interstellar',
      'total': 30.00,
      'date': '23/11/2026 20:00',
    });
  }

  Future<int> insertBooking(Booking booking) async {
    final Database db = await database;

    return await db.insert('bookings', booking.toMap());
  }

  Future<int> saveBookingWithItems(
    Booking booking,
    Iterable<BookingItem> Function(int bookingId) createItems,
  ) async {
    final Database db = await database;

    return db.transaction((Transaction txn) async {
      final int bookingId = await txn.insert('bookings', booking.toMap());

      for (final BookingItem item in createItems(bookingId)) {
        final Map<String, Object?> itemData = item.toMap()
          ..remove('id')
          ..['booking_id'] = bookingId;
        await txn.insert('booking_items', itemData);
      }

      return bookingId;
    });
  }

  Future<List<Booking>> getAllBookings() async {
    final Database db = await database;

    final List<Map<String, Object?>> rows = await db.query(
      'bookings',
      orderBy: 'booking_number DESC',
    );

    final List<Booking> bookings = [];

    for (final Map<String, Object?> row in rows) {
      bookings.add(Booking.fromMap(row));
    }

    return bookings;
  }

  Future<List<BookingItem>> getBookingItems(int bookingId) async {
    final Database db = await database;
    final List<Map<String, Object?>> rows = await db.query(
      'booking_items',
      where: 'booking_id = ?',
      whereArgs: <Object?>[bookingId],
      orderBy: 'id ASC',
    );

    return rows.map(BookingItem.fromMap).toList();
  }

  Future<int> getNextBookingNumber() async {
    final Database db = await database;

    final List<Map<String, Object?>> result = await db.rawQuery(
      'SELECT MAX(booking_number) AS max_num FROM bookings',
    );

    final Object? maxNumber = result.first['max_num'];

    if (maxNumber == null) {
      return 1001;
    }

    return (maxNumber as int) + 1;
  }

  Future<void> close() async {
    final Database? db = _database;

    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}
