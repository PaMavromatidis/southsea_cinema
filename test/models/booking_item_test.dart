import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/models/booking_item.dart';

void main() {
  const BookingItem bookingItem = BookingItem(
    bookingId: 12,
    movieId: 'movie-1',
    movieTitle: 'Interstellar',
    screeningTime: '18:30',
    unitPrice: 10.00,
    quantity: 2,
  );

  test('New booking items omit database ids when converted to maps', () {
    expect(bookingItem.id, isNull);

    expect(bookingItem.toMap(), <String, Object?>{
      'booking_id': 12,
      'movie_id': 'movie-1',
      'movie_title': 'Interstellar',
      'screening_time': '18:30',
      'unit_price': 10.00,
      'quantity': 2,
    });
  });

  test('Booking items include database ids when converted to maps', () {
    const BookingItem itemWithId = BookingItem(
      id: 21,
      bookingId: 12,
      movieId: 'movie-1',
      movieTitle: 'Interstellar',
      screeningTime: '18:30',
      unitPrice: 10.00,
      quantity: 2,
    );

    expect(itemWithId.toMap(), <String, Object?>{
      'id': 21,
      'booking_id': 12,
      'movie_id': 'movie-1',
      'movie_title': 'Interstellar',
      'screening_time': '18:30',
      'unit_price': 10.00,
      'quantity': 2,
    });
  });

  test('Booking items can be created from a database map', () {
    final Map<String, Object?> map = <String, Object?>{
      'id': 21,
      'booking_id': 12,
      'movie_id': 'movie-1',
      'movie_title': 'Interstellar',
      'screening_time': '18:30',
      'unit_price': 10.00,
      'quantity': 2,
    };

    final BookingItem restored = BookingItem.fromMap(map);

    expect(restored.id, 21);
    expect(restored.bookingId, 12);
    expect(restored.movieId, 'movie-1');
    expect(restored.movieTitle, 'Interstellar');
    expect(restored.screeningTime, '18:30');
    expect(restored.unitPrice, 10.00);
    expect(restored.quantity, 2);
  });

  test('Whole-number prices from database maps are converted to doubles', () {
    final BookingItem restored = BookingItem.fromMap(<String, Object?>{
      'booking_id': 12,
      'movie_id': 'movie-1',
      'movie_title': 'Interstellar',
      'screening_time': '18:30',
      'unit_price': 10,
      'quantity': 2,
    });

    expect(restored.unitPrice, 10.0);
    expect(restored.unitPrice, isA<double>());
  });

  test('Booking items round-trip through a database map', () {
    const BookingItem itemWithId = BookingItem(
      id: 21,
      bookingId: 12,
      movieId: 'movie-1',
      movieTitle: 'Interstellar',
      screeningTime: '18:30',
      unitPrice: 10.00,
      quantity: 2,
    );

    expect(BookingItem.fromMap(itemWithId.toMap()).toMap(), itemWithId.toMap());
  });

  test('Line total multiplies unit price by quantity', () {
    const BookingItem item = BookingItem(
      bookingId: 12,
      movieId: 'movie-1',
      movieTitle: 'Interstellar',
      screeningTime: '18:30',
      unitPrice: 9.50,
      quantity: 3,
    );

    expect(item.lineTotal, 28.50);
  });
}
