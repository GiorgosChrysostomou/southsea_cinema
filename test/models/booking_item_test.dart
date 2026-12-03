import 'package:flutter_test/flutter_test.dart';
import 'package:southsea_cinema/models/booking_item.dart';

void main() {
  test('maps item fields and calculates its line total', () {
    final BookingItem item = BookingItem(
      id: 8,
      bookingId: 12,
      movieTitle: 'Dracula (1931)',
      quantity: 2,
      unitPrice: 7.5,
    );

    expect(item.toMap(), {
      'id': 8,
      'booking_id': 12,
      'movie_title': 'Dracula (1931)',
      'quantity': 2,
      'unit_price': 7.5,
    });
    expect(item.lineTotal, 15.0);
  });

  test('reads item fields from a database row', () {
    final BookingItem item = BookingItem.fromMap({
      'id': 8,
      'booking_id': 12,
      'movie_title': 'Dracula (1931)',
      'quantity': 2,
      'unit_price': 7,
    });

    expect(item.id, 8);
    expect(item.bookingId, 12);
    expect(item.movieTitle, 'Dracula (1931)');
    expect(item.quantity, 2);
    expect(item.unitPrice, 7.0);
  });
}
